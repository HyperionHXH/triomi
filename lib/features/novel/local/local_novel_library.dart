import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart' show compute;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../../core/db/app_database.dart';
import '../../../core/db/database_provider.dart';
import '../../../core/models/chapter.dart';
import '../../../core/models/media_item.dart';
import '../../../core/models/media_type.dart';
import '../../../core/text/zh_converter.dart';
import '../../library/data/library_providers.dart';
import '../../library/data/library_repository.dart';
import '../reader/novel_search.dart';
import 'local_novel_format.dart';

const localNovelSourceId = 'local-novel';
final _bookId = RegExp(r'^[0-9a-f]{64}$');
final _bookOperations = <String, Future<void>>{};

// A Windows rename cannot proceed while a reader or illustration still has
// the file open. Queue by book directory, not by widget or book instance.
Future<T> _withBookFiles<T>(String directory, Future<T> Function() work) {
  final previous = _bookOperations[directory];
  final next = previous == null
      ? Future<T>.sync(work)
      : previous.then((_) => work());
  late final Future<void> tail;
  void complete() {
    if (identical(_bookOperations[directory], tail)) {
      unawaited(_bookOperations.remove(directory));
    }
  }

  tail = next.then<void>(
    (_) => complete(),
    onError: (Object _, StackTrace _) => complete(),
  );
  _bookOperations[directory] = tail;
  return next;
}

Future<LocalNovelMetadata> _inspectBook(
  (String, String, LocalNovelFormat, String?) args,
) => LocalNovelParser.inspect(
  File(args.$1),
  displayName: args.$2,
  format: args.$3,
  textEncoding: args.$4,
);

Future<ChapterContent> _readChapter(
  (String, LocalNovelFormat, LocalNovelMetadata, LocalNovelSection) args,
) => LocalNovelParser.read(File(args.$1), args.$2, args.$3, args.$4);

Future<Uint8List> _readImage((String, String) args) =>
    LocalNovelParser.readEpubImage(File(args.$1), args.$2);

final localNovelLibraryProvider = Provider<LocalNovelLibrary>(
  (ref) => LocalNovelLibrary(
    ref.watch(databaseProvider),
    ref.watch(libraryRepositoryProvider),
  ),
);

final localNovelFilesProvider = FutureProvider.autoDispose
    .family<LocalNovelBook?, MediaItem>(
      (ref, item) => ref.watch(localNovelLibraryProvider).open(item),
    );

class LocalNovelBook {
  const LocalNovelBook(this.id, this.file, this.format, this.metadata);

  final String id;
  final File file;
  final LocalNovelFormat format;
  final LocalNovelMetadata metadata;

  String? get cover => metadata.cover;

  List<Chapter> get chapters {
    final sections = metadata.sections;
    return [
      for (final (index, section) in sections.indexed)
        Chapter(
          sourceId: localNovelSourceId,
          remoteId: '$id:${section.id}',
          title: section.title,
          sortIndex: index,
          number: (index + 1).toDouble(),
          volumeTitle: section.volume,
        ),
    ];
  }

  /// 在整本书的离线正文里搜索；只读本地文件，不联网。
  Future<List<NovelSearchResult>> search(
    String query, {
    ZhConverter? converter,
    ZhConversionMode mode = ZhConversionMode.off,
    bool Function()? isCancelled,
  }) => _withBookFiles(
    file.parent.path,
    () => LocalNovelParser.search(
      file,
      format,
      metadata,
      query,
      converter: converter,
      mode: mode,
      isCancelled: isCancelled,
    ),
  );

  Future<ChapterContent> readChapter(Chapter chapter) {
    final section = metadata.sections[chapter.sortIndex];
    if (chapter.sourceId != localNovelSourceId ||
        chapter.remoteId != '$id:${section.id}') {
      throw const FormatException('本地章节归属不一致');
    }
    return _withBookFiles(
      file.parent.path,
      () => compute(_readChapter, (file.path, format, metadata, section)),
    );
  }

  Future<Uint8List> readImage(String entry) => _withBookFiles(
    file.parent.path,
    () => compute(_readImage, (file.path, entry)),
  );
}

class LocalNovelLibrary {
  LocalNovelLibrary(
    this._database,
    this.library, {
    Future<Directory> Function()? documents,
  }) : _documents = documents ?? getApplicationDocumentsDirectory;

  static const maxBookBytes = 256 * 1024 * 1024;
  static const _maxIndexBytes = 4 * 1024 * 1024;
  final AppDatabase _database;
  final LibraryRepository library;
  final Future<Directory> Function() _documents;
  Future<void> _pending = Future.value();

  Future<T> _mutate<T>(Future<T> Function() work) {
    final next = _pending.then((_) => work());
    _pending = next.then<void>((_) {}, onError: (Object _, StackTrace _) {});
    return next;
  }

  Future<Directory> _root() async =>
      Directory(p.join((await _documents()).path, 'local-novels'));

  static LocalNovelFormat? formatOf(MediaItem item) {
    if (item.sourceId != localNovelSourceId ||
        !_bookId.hasMatch(item.remoteId)) {
      return null;
    }
    return LocalNovelFormat.values
        .where((format) => item.url == 'triomi-local-book:${format.name}')
        .firstOrNull;
  }

  Future<LocalNovelBook?> open(MediaItem item) async {
    final format = formatOf(item);
    if (format == null) return null;
    final root = await _root();
    return _withBookFiles(
      p.join(root.path, item.remoteId),
      () => _openDirectory(root, item.remoteId, format),
    );
  }

  Future<LocalNovelBook?> _openDirectory(
    Directory root,
    String id,
    LocalNovelFormat format,
  ) async {
    final directory = p.join(root.path, id);
    if (await FileSystemEntity.type(directory, followLinks: false) !=
        FileSystemEntityType.directory) {
      return null;
    }
    final file = File(p.join(directory, 'book.${format.name}'));
    final sidecar = File(p.join(directory, 'book.json'));
    if (await FileSystemEntity.type(file.path, followLinks: false) !=
            FileSystemEntityType.file ||
        await FileSystemEntity.type(sidecar.path, followLinks: false) !=
            FileSystemEntityType.file) {
      return null;
    }
    if (await file.length() > maxBookBytes ||
        await sidecar.length() > _maxIndexBytes) {
      throw const FormatException('本地书籍超过大小限制');
    }
    final index = jsonDecode(await sidecar.readAsString());
    if (index is! Map ||
        index['version'] != 1 ||
        index['format'] != format.name) {
      throw const FormatException('本地书籍索引损坏');
    }
    final metadata = LocalNovelMetadata.fromJson(index['metadata']);
    return LocalNovelBook(id, file, format, metadata);
  }

  Future<({MediaItem item, bool duplicate})> importFile(
    File input,
    String displayName, {
    String? textEncoding,
    String? expectedId,
  }) => _mutate(() async {
    final format = LocalNovelFormat.values
        .where(
          (candidate) =>
              p.extension(displayName).toLowerCase() == '.${candidate.name}',
        )
        .firstOrNull;
    if (format == null) throw const FormatException('请选择 TXT 或 EPUB');
    final size = await input.length();
    if (size < 1 || size > maxBookBytes) {
      throw const FormatException('文件为空或超过 256 MiB');
    }
    final root = await (await _root()).create(recursive: true);
    final staging = await root.createTemp('.import-');
    Directory? published;
    try {
      final original = File(p.join(staging.path, 'book.${format.name}'));
      final id = await _copyAndHash(input, original);
      if (expectedId != null && id != expectedId) {
        throw const FormatException('所选文件与原书不一致');
      }
      final existing = await library.itemByKey(localNovelSourceId, id);
      LocalNovelBook? existingFiles;
      try {
        existingFiles = await _openDirectory(root, id, format);
      } on FormatException {
        // Explicit re-import may repair a corrupt sidecar for these same bytes.
      }
      if (existing != null && existingFiles != null && textEncoding == null) {
        await library.addToLibrary(existing);
        return (item: existing, duplicate: true);
      }
      final metadata = await compute(_inspectBook, (
        original.path,
        displayName,
        format,
        textEncoding,
      ));
      final title = existing?.title ?? metadata.title;
      final index = jsonEncode({
        'version': 1,
        'format': format.name,
        'title': title,
        'metadata': metadata.toJson(),
      });
      if (utf8.encode(index).length > _maxIndexBytes) {
        throw const FormatException('书籍目录过大');
      }
      await File(p.join(staging.path, 'book.json'))
          .writeAsString(index, flush: true);
      final destination = Directory(p.join(root.path, id));
      return await _withBookFiles(destination.path, () async {
        final destinationType = await FileSystemEntity.type(
          destination.path,
          followLinks: false,
        );
        if (destinationType != FileSystemEntityType.notFound &&
            destinationType != FileSystemEntityType.directory) {
          throw const FormatException('本地书籍目录异常');
        }
        final alternate = destinationType == FileSystemEntityType.directory
            ? await root.createTemp('.replaced-')
            : null;
        Directory? replaced;
        var preserveAlternate = false;
        try {
          if (alternate != null) {
            replaced = await destination.rename(p.join(alternate.path, 'book'));
          }
          published = await staging.rename(destination.path);
          final book = LocalNovelBook(
            id,
            File(p.join(destination.path, 'book.${format.name}')),
            format,
            metadata,
          );
          final item = MediaItem(
            sourceId: localNovelSourceId,
            remoteId: id,
            type: MediaType.novel,
            title: title,
            author: metadata.author,
            url: 'triomi-local-book:${format.name}',
          );
          await _database.transaction(() async {
            await library.addToLibrary(item);
            await library.saveChapters(
              itemSourceId: item.sourceId,
              itemRemoteId: item.remoteId,
              chapters: book.chapters,
            );
          });
          published = null;
          return (item: item, duplicate: false);
        } catch (_) {
          try {
            await published?.delete(recursive: true);
            await replaced?.rename(destination.path);
          } catch (_) {
            preserveAlternate = replaced != null;
            rethrow;
          }
          rethrow;
        } finally {
          if (!preserveAlternate) await alternate?.delete(recursive: true);
        }
      });
    } finally {
      if (await staging.exists()) await staging.delete(recursive: true);
    }
  });

  Future<void> remove(MediaItem item) => _mutate(() async {
    if (formatOf(item) == null) throw ArgumentError('不是本地小说');
    final root = await _root();
    final directory = Directory(p.join(root.path, item.remoteId));
    await _withBookFiles(directory.path, () async {
      final exists =
          await FileSystemEntity.type(directory.path, followLinks: false) ==
          FileSystemEntityType.directory;
      final trash = exists ? await root.createTemp('.removed-') : null;
      Directory? moved;
      var preserveTrash = false;
      try {
        if (trash != null) {
          moved = await directory.rename(p.join(trash.path, 'book'));
        }
        await library.removeFromLibrary(
          localNovelSourceId,
          item.remoteId,
          type: MediaType.novel,
        );
      } catch (_) {
        try {
          await moved?.rename(directory.path);
        } catch (_) {
          preserveTrash = true;
          rethrow;
        }
        rethrow;
      } finally {
        if (!preserveTrash) await trash?.delete(recursive: true);
      }
    });
  });

  Future<String> _copyAndHash(File source, File output) async {
    final sink = _DigestSink();
    final digest = sha256.startChunkedConversion(sink);
    final writer = output.openWrite();
    var total = 0;
    try {
      await for (final chunk in source.openRead()) {
        total += chunk.length;
        if (total > maxBookBytes) throw const FormatException('文件超过 256 MiB');
        digest.add(chunk);
        writer.add(chunk);
        await writer.flush();
      }
      if (total == 0) throw const FormatException('文件为空');
    } finally {
      digest.close();
      await writer.close();
    }
    return sink.value.toString();
  }
}

class _DigestSink implements Sink<Digest> {
  late Digest value;
  @override
  void add(Digest data) => value = data;
  @override
  void close() {}
}
