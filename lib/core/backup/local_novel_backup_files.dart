import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as p;

import 'backup_file_support.dart';
import 'backup_progress.dart';

/// Portable local-novel originals and their sidecars.
///
/// On disk the app owns `documents/local-novels/<sha256>/book.<format>` plus a
/// `book.json` sidecar. Backups carry only that content identity and the two
/// bounded files; device paths never enter the archive or the payload.
class LocalNovelBackupFiles {
  LocalNovelBackupFiles({required this.root});

  final Directory root;

  static const sourceId = 'local-novel';
  static const archivePrefix = 'localNovels';
  static const maxBookBytes = 256 * 1024 * 1024;
  static const maxSidecarBytes = 4 * 1024 * 1024;
  static const formats = ['txt', 'epub'];
  static final _bookId = RegExp(r'^[0-9a-f]{64}$');
  static final _bookMember = RegExp(
    r'^localNovels/([0-9a-f]{64})/book\.(txt|epub)$',
  );
  static final _sidecarMember = RegExp(
    r'^localNovels/([0-9a-f]{64})/book\.json$',
  );
  static const _sidecarKeys = {
    'version',
    'format',
    'title',
    'metadata',
    'pages', // Older TXT/EPUB trial indexes may store this as null.
  };

  static String bookMember(String id, String format) =>
      '$archivePrefix/$id/book.$format';

  static String sidecarMember(String id) => '$archivePrefix/$id/book.json';

  /// The source id, digest identity and fixed URL prefix are the only portable
  /// identity. A path or extension outside this contract is never inferred.
  static String? formatOf(String? sourceId, String? remoteId, String? url) {
    if (sourceId != LocalNovelBackupFiles.sourceId ||
        remoteId == null ||
        !_bookId.hasMatch(remoteId)) {
      return null;
    }
    for (final format in formats) {
      if (url == 'triomi-local-book:$format') return format;
    }
    return null;
  }

  /// Validates the small sidecar envelope produced by the local library.
  /// Nested `metadata` remains opaque; the owning library re-validates it when
  /// the book is opened.
  static Map<String, Object?> validateSidecar(
    String text, {
    required String format,
  }) {
    if (utf8.encode(text).length > maxSidecarBytes) {
      throw const FormatException('本地书籍索引超过大小限制');
    }
    final decoded = jsonDecode(text);
    if (decoded is! Map) throw const FormatException('本地书籍索引损坏');
    final index = decoded.cast<String, Object?>();
    if (index.keys.any((key) => !_sidecarKeys.contains(key)) ||
        index['version'] != 1 ||
        index['format'] != format) {
      throw const FormatException('本地书籍索引版本或格式不一致');
    }
    final title = index['title'];
    if (title is! String || title.trim().isEmpty) {
      throw const FormatException('本地书籍标题无效');
    }
    final metadata = index['metadata'];
    if (metadata is! Map) throw const FormatException('本地书籍元数据缺失');
    if (index['pages'] != null) throw const FormatException('本地书籍索引格式无效');
    final sections = metadata['sections'];
    if (sections != null &&
        (sections is! List ||
            sections.any(
              (section) =>
                  section is! Map ||
                  section['id'] is! String ||
                  section['title'] is! String,
            ))) {
      throw const FormatException('本地书籍章节元数据无效');
    }
    return index;
  }

  /// Stages one book and sidecar for export. Corrupt, missing or digest-mismatched
  /// local files are skipped; the catalogue row is still exported by the caller.
  Future<({String format, int bytes})?> capture({
    required String? sourceId,
    required String? remoteId,
    required String? url,
    required Directory staging,
    required Map<String, String> archivePaths,
  }) async {
    final format = formatOf(sourceId, remoteId, url);
    if (format == null) return null;
    final id = remoteId!;
    final directory = Directory(p.join(root.path, id));
    Directory? stagedDirectory;
    var keep = false;
    try {
      if (await FileSystemEntity.type(directory.path, followLinks: false) !=
          FileSystemEntityType.directory) {
        return null;
      }
      final book = File(p.join(directory.path, 'book.$format'));
      final sidecar = File(p.join(directory.path, 'book.json'));
      if (await FileSystemEntity.type(book.path, followLinks: false) !=
              FileSystemEntityType.file ||
          await FileSystemEntity.type(sidecar.path, followLinks: false) !=
              FileSystemEntityType.file) {
        return null;
      }
      final bookSize = await book.length();
      final sidecarSize = await sidecar.length();
      if (bookSize < 1 ||
          bookSize > maxBookBytes ||
          sidecarSize < 1 ||
          sidecarSize > maxSidecarBytes) {
        return null;
      }
      validateSidecar(await sidecar.readAsString(), format: format);
      stagedDirectory = await Directory(p.join(staging.path, 'localNovel-$id'))
          .create();
      final stagedBook = File(p.join(stagedDirectory.path, 'book.$format'));
      final copied = await _copyAndHash(book, stagedBook, maxBookBytes);
      if (copied.size != bookSize || copied.sha256 != id) return null;
      final stagedSidecar = File(p.join(stagedDirectory.path, 'book.json'));
      final sidecarCopy = await _copyAndHash(
        sidecar,
        stagedSidecar,
        maxSidecarBytes,
      );
      if (sidecarCopy.size != sidecarSize) return null;
      validateSidecar(await stagedSidecar.readAsString(), format: format);
      archivePaths[bookMember(id, format)] = stagedBook.path;
      archivePaths[sidecarMember(id)] = stagedSidecar.path;
      keep = true;
      return (format: format, bytes: bookSize);
    } on FileSystemException {
      return null;
    } on FormatException {
      return null;
    } on TypeError {
      return null;
    } finally {
      if (!keep && stagedDirectory != null) {
        try {
          if (await stagedDirectory.exists()) {
            await stagedDirectory.delete(recursive: true);
          }
        } on FileSystemException {
          // The private staging root is deleted by the caller.
        }
      }
    }
  }

  /// Validates archived local-novel bytes against the backed-up media item and
  /// stages them under `local-novels` before any catalogue/file mutation.
  Future<LocalNovelRestoreTransaction?> prepare({
    required Iterable<Map<String, Object?>> mediaItems,
    required Map<String, File> files,
  }) async {
    final groups = <String, _PendingBook>{};
    for (final entry in files.entries) {
      final book = _bookMember.firstMatch(entry.key);
      if (book != null) {
        final id = book.group(1)!, format = book.group(2)!;
        final group = groups.putIfAbsent(id, () => _PendingBook(id));
        if (group.format != null) {
          throw const FormatException('本地书籍备份包含重复格式');
        }
        group.format = format;
        group.book = entry.value;
        continue;
      }
      final sidecar = _sidecarMember.firstMatch(entry.key);
      if (sidecar != null) {
        final id = sidecar.group(1)!;
        final group = groups.putIfAbsent(id, () => _PendingBook(id));
        if (group.sidecar != null) {
          throw const FormatException('本地书籍备份包含重复索引');
        }
        group.sidecar = entry.value;
        continue;
      }
      if (entry.key.startsWith('$archivePrefix/')) {
        throw const FormatException('本地书籍备份成员无效');
      }
    }
    if (groups.isEmpty) return null;

    final byId = <String, List<Map<String, Object?>>>{};
    for (final item in mediaItems) {
      if (item['sourceId'] != sourceId) continue;
      final id = item['remoteId'];
      if (id is String) byId.putIfAbsent(id, () => []).add(item);
    }

    Directory? staging;
    final prepared = <_PreparedBook>[];
    try {
      for (final group in groups.values) {
        final format = group.format;
        final bookFile = group.book;
        final sidecarFile = group.sidecar;
        if (format == null || bookFile == null || sidecarFile == null) {
          throw const FormatException('本地书籍备份文件不完整');
        }
        final matches = byId[group.id];
        if (matches == null || matches.length != 1) {
          throw const FormatException('本地书籍备份缺少唯一作品身份');
        }
        final item = matches.single;
        if (item['type'] != 'novel' ||
            item['url'] != 'triomi-local-book:$format') {
          throw const FormatException('本地书籍备份类型、格式或地址不一致');
        }
        final bookSize = await bookFile.length();
        final sidecarSize = await sidecarFile.length();
        if (bookSize < 1 ||
            bookSize > maxBookBytes ||
            sidecarSize < 1 ||
            sidecarSize > maxSidecarBytes) {
          throw const FormatException('本地书籍备份大小无效');
        }
        validateSidecar(await sidecarFile.readAsString(), format: format);

        final destination = Directory(p.join(root.path, group.id));
        final existing = await FileSystemEntity.type(
          destination.path,
          followLinks: false,
        );
        if (existing == FileSystemEntityType.link ||
            (existing != FileSystemEntityType.notFound &&
                existing != FileSystemEntityType.directory)) {
          throw const FormatException('本地书籍目标不是普通目录');
        }
        if (existing == FileSystemEntityType.directory &&
            await _isCorrect(destination, group.id, format, bookSize)) {
          // Existing content-addressed media wins; never rewrite a correct book.
          continue;
        }

        if (staging == null) {
          final rootType = await FileSystemEntity.type(
            root.path,
            followLinks: false,
          );
          if (rootType == FileSystemEntityType.link ||
              (rootType != FileSystemEntityType.notFound &&
                  rootType != FileSystemEntityType.directory)) {
            throw const FormatException('本地书籍目录不安全');
          }
          await root.create(recursive: true);
          staging = await root.createTemp('.restore-');
        }
        final staged = await Directory(p.join(staging.path, group.id)).create();
        final copied = await _copyAndHash(
          bookFile,
          File(p.join(staged.path, 'book.$format')),
          maxBookBytes,
        );
        if (copied.size != bookSize || copied.sha256 != group.id) {
          throw const FormatException('本地书籍备份内容摘要不一致');
        }
        final stagedSidecar = File(p.join(staged.path, 'book.json'));
        final sidecarCopy = await _copyAndHash(
          sidecarFile,
          stagedSidecar,
          maxSidecarBytes,
        );
        if (sidecarCopy.size != sidecarSize) {
          throw const FormatException('本地书籍备份索引大小不一致');
        }
        validateSidecar(await stagedSidecar.readAsString(), format: format);
        prepared.add(
          _PreparedBook(
            id: group.id,
            format: format,
            staged: staged,
            destination: destination,
          ),
        );
      }
      if (prepared.isEmpty) {
        if (staging != null) await staging.delete(recursive: true);
        return null;
      }
      return LocalNovelRestoreTransaction._(root, staging!, prepared);
    } catch (_) {
      if (staging != null && await staging.exists()) {
        await staging.delete(recursive: true);
      }
      rethrow;
    }
  }

  Future<bool> _isCorrect(
    Directory destination,
    String id,
    String format,
    int expectedSize,
  ) async {
    final book = File(p.join(destination.path, 'book.$format'));
    final sidecar = File(p.join(destination.path, 'book.json'));
    if (await FileSystemEntity.type(book.path, followLinks: false) !=
            FileSystemEntityType.file ||
        await FileSystemEntity.type(sidecar.path, followLinks: false) !=
            FileSystemEntityType.file) {
      return false;
    }
    final size = await book.length();
    final sidecarSize = await sidecar.length();
    if (size != expectedSize ||
        size < 1 ||
        size > maxBookBytes ||
        sidecarSize < 1 ||
        sidecarSize > maxSidecarBytes) {
      return false;
    }
    try {
      if (await hashBackupFile(book) != id) return false;
      validateSidecar(await sidecar.readAsString(), format: format);
      return true;
    } on FileSystemException {
      return false;
    } on FormatException {
      return false;
    }
  }
}

/// Publishes prepared books only after the caller's database work succeeds.
/// [publish] is reversible until [finalize]; a failed restore restores any
/// previous directory instead of deleting user media.
class LocalNovelRestoreTransaction {
  LocalNovelRestoreTransaction._(this._root, this._staging, this._entries);

  final Directory _root;
  final Directory _staging;
  final List<_PreparedBook> _entries;
  bool _closed = false;
  bool _published = false;

  int get count => _entries.length;

  Future<int> publish() async {
    if (_closed) return 0;
    if (_published) return _entries.length;
    for (final entry in _entries) {
      checkBackupCancellation();
      final type = await FileSystemEntity.type(
        entry.destination.path,
        followLinks: false,
      );
      if (type == FileSystemEntityType.link ||
          (type != FileSystemEntityType.notFound &&
              type != FileSystemEntityType.directory)) {
        throw const FormatException('本地书籍目标不是普通目录');
      }
      if (type == FileSystemEntityType.directory) {
        final alternate = await _root.createTemp('.replaced-');
        final replaced = Directory(p.join(alternate.path, 'book'));
        await entry.destination.rename(replaced.path);
        entry.replaced = replaced;
      }
      await entry.staged.rename(entry.destination.path);
      entry.published = true;
    }
    _published = true;
    return _entries.length;
  }

  Future<void> finalize() async {
    if (_closed) return;
    _closed = true;
    for (final entry in _entries) {
      final replaced = entry.replaced;
      if (replaced == null) continue;
      try {
        if (await replaced.parent.exists()) {
          await replaced.parent.delete(recursive: true);
        }
      } on FileSystemException {
        // Invalid old media stays in a private hidden directory.
      }
    }
    await _deleteStaging();
  }

  Future<void> rollback() async {
    if (_closed) return;
    _closed = true;
    for (final entry in _entries.reversed) {
      if (entry.published) {
        try {
          final type = await FileSystemEntity.type(
            entry.destination.path,
            followLinks: false,
          );
          if (type == FileSystemEntityType.directory) {
            await entry.destination.delete(recursive: true);
          }
        } on FileSystemException {
          // Never follow a changed destination while compensating.
        }
        entry.published = false;
      }
      final replaced = entry.replaced;
      if (replaced != null) {
        try {
          if (await FileSystemEntity.type(replaced.path, followLinks: false) ==
                  FileSystemEntityType.directory &&
              await FileSystemEntity.type(
                    entry.destination.path,
                    followLinks: false,
                  ) ==
                  FileSystemEntityType.notFound) {
            await replaced.rename(entry.destination.path);
          }
        } on FileSystemException {
          // Leave the previous directory hidden rather than delete it.
        }
        entry.replaced = null;
      }
    }
    await _deleteStaging();
  }

  Future<void> _deleteStaging() async {
    try {
      if (await _staging.exists()) await _staging.delete(recursive: true);
    } on FileSystemException {
      // A private staging directory is recoverable on the next import.
    }
  }
}

class _PendingBook {
  _PendingBook(this.id);

  final String id;
  String? format;
  File? book;
  File? sidecar;
}

class _PreparedBook {
  _PreparedBook({
    required this.id,
    required this.format,
    required this.staged,
    required this.destination,
  });

  final String id;
  final String format;
  final Directory staged;
  final Directory destination;
  Directory? replaced;
  bool published = false;
}

Future<({String sha256, int size})> _copyAndHash(
  File source,
  File destination,
  int limit,
) async {
  final digest = _DigestSink();
  final hash = sha256.startChunkedConversion(digest);
  final output = destination.openWrite();
  var size = 0;
  try {
    await for (final chunk in source.openRead()) {
      checkBackupCancellation();
      size += chunk.length;
      if (size > limit) {
        throw const FormatException('本地书籍文件超过大小限制');
      }
      hash.add(chunk);
      output.add(chunk);
      await output.flush();
    }
  } finally {
    hash.close();
    await output.close();
  }
  if (size < 1) throw const FormatException('本地书籍文件为空');
  return (sha256: digest.value!.toString(), size: size);
}

class _DigestSink implements Sink<Digest> {
  Digest? value;
  @override
  void add(Digest data) => value = data;
  @override
  void close() {}
}
