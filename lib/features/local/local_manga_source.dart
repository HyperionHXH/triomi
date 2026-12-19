import 'dart:async';
import 'dart:convert';
import 'dart:ffi' as ffi;
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive_io.dart' as zip;
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart'
    show TargetPlatform, compute, debugPrint, defaultTargetPlatform;
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:xml/xml.dart';

import '../../core/models/chapter.dart';
import '../../core/models/manga_chapter_number.dart';
import '../../core/models/media_item.dart';
import '../../core/models/media_type.dart';
import '../../core/models/source_descriptor.dart';
import '../../core/models/source_exception.dart';
import '../../core/source/source_api.dart';
import '../../core/storage/preferences.dart';
import '../../core/storage/storage_paths.dart';
import '../downloads/data/download_service.dart';
import 'local_comic_importer.dart';

part 'local_manga_documents.dart';

const localMangaSourceId = 'local-manga';
const localMangaRootPathKey = 'localManga.rootPath';
const _hiddenLocalMangaKey = 'localManga.hidden';

/// The default iOS folder remains visible in Files and keeps existing libraries.
const String localMangaIosFilesHint =
    '在「文件」App →「我的 iPhone」→「Triomi」→「downloads/local」中放入 CBZ、ZIP 或作品文件夹。';

bool isLocalMangaSourceId(String sourceId) =>
    sourceId == localComicSourceId || sourceId == localMangaSourceId;

/// Keep the existing iOS Documents location and other nonempty old libraries.
Future<Directory> resolveLocalMangaRoot(
  Preferences preferences, {
  Future<Directory> Function()? documentsDirectory,
  Future<Directory?> Function()? externalStorageDirectory,
  bool? isAndroid,
}) async {
  final dedicated = preferences.get<String>(localMangaRootPathKey)?.trim();
  if (dedicated != null && dedicated.isNotEmpty) {
    if (dedicated.startsWith('content://') || !p.isAbsolute(dedicated)) {
      throw const SourceException(
        sourceId: localMangaSourceId,
        type: SourceErrorType.parse,
        message: '本地漫画目录路径无效',
      );
    }
    return Directory(storagePathIdentity(dedicated));
  }
  final custom = preferences
      .get<String>(DownloadService.storageRootKey)
      ?.trim();
  if (custom != null && custom.isNotEmpty) {
    if (custom.startsWith('content://') || !p.isAbsolute(custom)) {
      throw const SourceException(
        sourceId: localMangaSourceId,
        type: SourceErrorType.parse,
        message: '本地存储目录路径无效',
      );
    }
    return _preferredRoot(storagePathIdentity(custom));
  }
  Directory? baseDir;
  if (isAndroid ?? Platform.isAndroid) {
    try {
      baseDir =
          await (externalStorageDirectory ?? getExternalStorageDirectory)();
    } catch (_) {
      baseDir = null;
    }
  }
  baseDir ??= await (documentsDirectory ?? getApplicationDocumentsDirectory)();
  final base = storagePathIdentity(baseDir.path);
  if (defaultTargetPlatform == TargetPlatform.iOS && isAndroid != true) {
    return Directory(p.join(base, 'downloads', 'local'));
  }
  if (Platform.isAndroid && isAndroid == null) {
    final visible = await _comicChannel.invokeMethod<String>(
      'localComicDefaultRoot',
    );
    if (visible != null) return _preferredRoot(base, visible);
  }
  return _preferredRoot(base, p.join(base, 'Triomi', 'local'));
}

Future<Directory> _preferredRoot(String base, [String? visible]) async {
  final previous = Directory(p.join(base, 'downloads', 'local'));
  if (await previous.exists() &&
      await previous
          .list(followLinks: false)
          .any((entry) => !p.basename(entry.path).startsWith('.'))) {
    return previous;
  }
  return Directory(visible ?? p.join(base, 'local'));
}

Future<void> prepareLocalMangaFolder(Preferences prefs) async {
  if (prefs.get<String>(_treeKey) != null ||
      prefs.get<String>(localMangaRootPathKey) != null) {
    return;
  }
  try {
    await LocalMangaSource(resolveRoot: () => resolveLocalMangaRoot(prefs))
        ._openRoot(allowCreate: true);
  } on SourceException catch (error) {
    // Discovery will offer a retry or directory picker; never block launch.
    debugPrint('Local manga folder: ${error.userMessage}');
  }
}

/// Logical reference to a single image entry inside a local ZIP/CBZ archive.
/// No files are extracted to disk and no entire archive is decoded into RAM.
class LocalArchiveImageUri {
  const LocalArchiveImageUri({
    required this.archivePath,
    required this.entryName,
    this.modifiedMs = 0,
  });

  static const String scheme = 'triomi-local-zip';
  static const String host = 'entry';

  final String archivePath;
  final String entryName;
  final int modifiedMs;

  String encode() => Uri(
    scheme: scheme,
    host: host,
    queryParameters: <String, String>{
      'archive': archivePath.startsWith(_referencePrefix)
          ? archivePath
          : storagePathIdentity(archivePath),
      'name': entryName,
      if (modifiedMs > 0) 'v': '$modifiedMs',
    },
  ).toString();

  static LocalArchiveImageUri? tryParse(String raw) {
    final uri = Uri.tryParse(raw);
    if (uri == null ||
        uri.scheme != scheme ||
        uri.host != host ||
        uri.userInfo.isNotEmpty ||
        uri.hasPort ||
        uri.hasFragment ||
        uri.path.isNotEmpty) {
      return null;
    }
    final archive = uri.queryParameters['archive'];
    final entry = uri.queryParameters['name'];
    if (archive == null ||
        archive.isEmpty ||
        entry == null ||
        entry.isEmpty ||
        archive.contains('\u0000') ||
        (!p.isAbsolute(archive) && !archive.startsWith(_referencePrefix))) {
      return null;
    }
    if (!LocalMangaArchive.isSafeEntryName(entry)) return null;
    final modified = int.tryParse(uri.queryParameters['v'] ?? '') ?? 0;
    return LocalArchiveImageUri(
      archivePath: archive.startsWith(_referencePrefix)
          ? archive
          : storagePathIdentity(archive),
      entryName: entry,
      modifiedMs: modified < 0 ? 0 : modified,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is LocalArchiveImageUri &&
      other.archivePath == archivePath &&
      other.entryName == entryName &&
      other.modifiedMs == modifiedMs;

  @override
  int get hashCode => Object.hash(archivePath, entryName, modifiedMs);
}

class LocalArchiveEntry {
  const LocalArchiveEntry({
    required this.rawName,
    required this.normalizedPath,
    required this.uncompressedSize,
  });

  final String rawName;
  final String normalizedPath;
  final int uncompressedSize;
}

/// Bounded streaming ZIP/CBZ reader backed by `package:archive`.
///
/// Preflights EOCD and validates the central directory before any decompression.
/// Listing reads only central directory metadata; page loading streams only the
/// single requested entry in bounded chunks with size and CRC-32 checks.
abstract final class LocalMangaArchive {
  static const int maxArchiveBytes = 1024 * 1024 * 1024;
  static const int maxImageBytes = 64 * 1024 * 1024;
  static const int maxTotalBytes = 2 * 1024 * 1024 * 1024;
  static const int maxEntries = 20000;
  static const int maxPages = 5000;
  static const int maxCentralDirectoryBytes = 8 * 1024 * 1024;
  static const int _chunkSize = 65536;

  static final RegExp _archiveExt = RegExp(
    r'\.(zip|cbz)$',
    caseSensitive: false,
  );
  static final RegExp _imageExt = RegExp(
    r'\.(png|jpe?g|webp|gif|avif)$',
    caseSensitive: false,
  );

  static bool isSupportedArchive(String name) => _archiveExt.hasMatch(name);
  static bool isSupportedImage(String name) => _imageExt.hasMatch(name);

  /// Validates an archive entry name against traversal, absolute paths,
  /// drive prefixes, control chars and empty segments.
  ///
  /// Windows ZIP packers may emit `\` inside relative archive paths (e.g.
  /// `ch1\01.jpg`); those are normalized to POSIX `/` after validating every
  /// segment, while `..\`, `\abs`, `C:\` and `\\share` are strictly rejected.
  static bool isSafeEntryName(String raw, {bool allowDirectory = false}) {
    if (raw.isEmpty ||
        raw.length > 1024 ||
        raw.contains('\u0000') ||
        raw.contains(':') ||
        raw.startsWith('/') ||
        raw.startsWith('\\')) {
      return false;
    }
    var trimmed = raw;
    if (allowDirectory && (trimmed.endsWith('/') || trimmed.endsWith('\\'))) {
      trimmed = trimmed.substring(0, trimmed.length - 1);
      if (trimmed.isEmpty) return false;
    }
    if (trimmed.endsWith('/') || trimmed.endsWith('\\')) return false;
    final parts = trimmed.split(RegExp(r'[/\\]'));
    return !parts.any((s) => s.isEmpty || s == '.' || s == '..');
  }

  static String normalizeEntryPath(String raw) => raw.replaceAll('\\', '/');

  static bool _isIgnoredArchivePath(String normalized) {
    final parts = normalized.split('/');
    if (parts.any((segment) => segment == '__MACOSX')) return true;
    final base = parts.last;
    return base.startsWith('._') || base.startsWith('.');
  }

  static void _preflightEocd(zip.InputFileStream input) {
    final length = input.fileLength;
    if (length <= 0 || length > maxArchiveBytes) {
      throw const FormatException('压缩包为空或超过 1 GiB 限制');
    }
    final start = length > 65557 ? length - 65557 : 0;
    input.position = start;
    final bytes = input.readBytes(length - start).toUint8List();
    input.reset();
    if (bytes.length < 22) {
      throw const FormatException('压缩包格式损坏');
    }
    var offset = -1;
    final data = ByteData.sublistView(bytes);
    for (var i = bytes.length - 22; i >= 0; i--) {
      if (data.getUint32(i, Endian.little) == 0x06054b50 &&
          i + 22 + data.getUint16(i + 20, Endian.little) == bytes.length) {
        offset = i;
        break;
      }
    }
    if (offset < 0 ||
        data.getUint16(offset + 4, Endian.little) != 0 ||
        data.getUint16(offset + 6, Endian.little) != 0 ||
        data.getUint16(offset + 10, Endian.little) > maxEntries ||
        data.getUint16(offset + 10, Endian.little) !=
            data.getUint16(offset + 8, Endian.little) ||
        data.getUint32(offset + 12, Endian.little) > maxCentralDirectoryBytes ||
        data.getUint32(offset + 16, Endian.little) +
                data.getUint32(offset + 12, Endian.little) !=
            start + offset) {
      throw const FormatException('ZIP 目录无效、损坏或超过大小限制');
    }
  }

  static void _validateHeader(zip.ZipFileHeader header, {required bool isDir}) {
    if (!isSafeEntryName(header.filename, allowDirectory: isDir)) {
      throw const FormatException('压缩包包含不安全路径');
    }
    final mode = (header.externalFileAttributes >> 16) & 0xf000;
    if (mode != 0 && mode != 0x8000 && mode != 0x4000) {
      throw const FormatException('压缩包包含符号链接或特殊文件');
    }
    if ((header.generalPurposeBitFlag & 1) != 0) {
      throw const FormatException('不支持加密的 ZIP/CBZ 压缩包');
    }
    if (!const [0, 8].contains(header.compressionMethod)) {
      throw const FormatException('压缩包使用了不受支持的压缩算法');
    }
    if (header.file?.filename != header.filename ||
        header.file?.flags != header.generalPurposeBitFlag) {
      throw const FormatException('压缩包条目头与目录不一致');
    }
    if (header.uncompressedSize < 0 ||
        header.uncompressedSize > maxImageBytes ||
        header.uncompressedSize > (header.compressedSize + 1) * 200) {
      throw const FormatException('压缩包条目大小或压缩比超过安全限制');
    }
  }

  /// Reads ONLY the central directory and returns natural-sorted image entries.
  /// Directory entries and non-image files inside the archive are ignored.
  static Future<List<LocalArchiveEntry>> listImageEntries(File file) =>
      _list(zip.InputFileStream(storageFilePath(file.path)));

  static Future<List<LocalArchiveEntry>> _list(
    zip.InputFileStream input,
  ) async {
    try {
      _preflightEocd(input);
      final directory = zip.ZipDirectory()..read(input);
      if (directory.fileHeaders.length > maxEntries ||
          directory.fileHeaders.length !=
              directory.totalCentralDirectoryEntries) {
        throw const FormatException('ZIP 目录条目数无效');
      }
      final seenEntries = <String>{};
      final images = <LocalArchiveEntry>[];
      var totalUncompressed = 0;
      for (final header in directory.fileHeaders) {
        final rawName = header.filename;
        final isDir = rawName.endsWith('/') || rawName.endsWith('\\');
        _validateHeader(header, isDir: isDir);
        final normalized = normalizeEntryPath(
          isDir ? rawName.substring(0, rawName.length - 1) : rawName,
        );
        if (!seenEntries.add(normalized.toLowerCase())) {
          throw const FormatException('压缩包包含重复条目');
        }
        totalUncompressed += header.uncompressedSize;
        if (totalUncompressed > maxTotalBytes) {
          throw const FormatException('压缩包总解压大小超过 2 GiB 限制');
        }
        if (isDir || _isIgnoredArchivePath(normalized)) continue;
        if (!isSupportedImage(normalized)) continue;
        if (header.uncompressedSize == 0) continue;
        if (images.length >= maxPages) {
          throw const FormatException('单话压缩包图片数超过 5000 页限制');
        }
        images.add(
          LocalArchiveEntry(
            rawName: rawName,
            normalizedPath: normalized,
            uncompressedSize: header.uncompressedSize,
          ),
        );
      }
      images.sort((a, b) => naturalCompare(a.normalizedPath, b.normalizedPath));
      return images;
    } finally {
      await input.close();
    }
  }

  /// Streams and verifies ONLY the single requested image entry from [file].
  static Future<Uint8List> readEntryBytes(
    File file,
    String entryName, {
    int maxBytes = maxImageBytes,
  }) async {
    if (!isSafeEntryName(entryName)) {
      throw const FormatException('压缩包条目路径不安全');
    }
    return _read(
      zip.InputFileStream(storageFilePath(file.path)),
      entryName,
      maxBytes,
    );
  }

  static Future<Uint8List> _read(
    zip.InputFileStream input,
    String entryName,
    int maxBytes,
  ) async {
    try {
      _preflightEocd(input);
      final directory = zip.ZipDirectory()..read(input);
      if (directory.fileHeaders.length > maxEntries ||
          directory.fileHeaders.length !=
              directory.totalCentralDirectoryEntries) {
        throw const FormatException('ZIP 目录条目数无效');
      }
      zip.ZipFileHeader? matched;
      for (final header in directory.fileHeaders) {
        if (header.filename == entryName) {
          matched = header;
          break;
        }
      }
      if (matched == null ||
          matched.filename.endsWith('/') ||
          matched.filename.endsWith('\\')) {
        throw const FormatException('压缩包内未找到对应图片页');
      }
      _validateHeader(matched, isDir: false);
      final limit = maxBytes < maxImageBytes ? maxBytes : maxImageBytes;
      if (matched.uncompressedSize <= 0 || matched.uncompressedSize > limit) {
        throw const FormatException('图片页为空或超过单页大小限制');
      }
      final compressed = matched.file!.getStream(decompress: false);
      Stream<List<int>> chunks() async* {
        while (!compressed.isEOS) {
          final take = compressed.length < _chunkSize
              ? compressed.length
              : _chunkSize;
          yield compressed.readBytes(take).toUint8List();
          await Future<void>.delayed(Duration.zero);
        }
      }

      final decoded = matched.compressionMethod == 8
          ? ZLibDecoder(raw: true).bind(chunks())
          : chunks();
      final builder = BytesBuilder(copy: false);
      var count = 0;
      var crc = 0;
      await for (final chunk in decoded) {
        count += chunk.length;
        if (count > matched.uncompressedSize || count > limit) {
          throw const FormatException('压缩包图片实际解压大小超过限制');
        }
        crc = zip.getCrc32(chunk, crc);
        builder.add(chunk);
      }
      if (count != matched.uncompressedSize || crc != matched.crc32) {
        throw const FormatException('压缩包图片大小或 CRC 校验失败');
      }
      return builder.takeBytes();
    } finally {
      await input.close();
    }
  }
}

/// Komikku-compatible local folder manga source.
///
/// Scans the configured root, retaining existing downloads/local libraries:
/// - Each direct subdirectory is one manga series.
/// - Optional `cover.{jpg,jpeg,png,webp,gif,avif}` (or first page of first
///   valid chapter) is used as the series cover.
/// - Optional `ComicInfo.xml` or read-only `details.json` enriches metadata
///   without altering folder-based identity.
/// - Each image subdirectory or `.zip`/`.cbz` file inside a series directory
///   is one chapter, ordered naturally.
/// - Re-scans the filesystem on every refresh/load.
class LocalMangaSource
    implements
        DiscoverProvider,
        SearchProvider,
        DetailProvider,
        ContentProvider {
  LocalMangaSource({
    required this.resolveRoot,
    this.preferences,
    this.createRootIfMissing = true,
    this.maxFolderEntriesLimit = maxFolderEntries,
    this.maxPagesLimit = LocalMangaArchive.maxPages,
    this.maxChapterDepthLimit = maxChapterDepth,
  });

  static const String id = localMangaSourceId;
  static const String rootPathKey = localMangaRootPathKey;
  static const int maxChapterDepth = 4;
  static const int maxMetadataBytes = 256 * 1024;
  static const int maxFolderEntries = 20000;
  static const List<String> _coverExtensions = <String>[
    '.jpg',
    '.jpeg',
    '.png',
    '.webp',
    '.gif',
    '.avif',
  ];

  final Future<Directory> Function() resolveRoot;
  final Preferences? preferences;
  late final _MangaDocuments _documents = _MangaDocuments(this);
  bool get hasDocumentRoot => _documents.tree != null;
  Future<void> setDocumentRoot(String? treeUri) => _documents.setTree(treeUri);
  Map<String, String> get hiddenWorks => Map<String, String>.from(
    preferences?.get<Map<dynamic, dynamic>>(_hiddenLocalMangaKey) ?? const {},
  );

  Map<String, String> get linkedFiles {
    final hidden = hiddenWorks;
    return _documents.titles..removeWhere((id, _) => hidden.containsKey(id));
  }

  Future<List<MediaItem>> linkFiles(List<String> paths) async {
    final items = await _documents.link(paths);
    final hidden = hiddenWorks;
    var changed = false;
    for (final item in items) {
      if (hidden.remove(item.remoteId) != null) changed = true;
    }
    if (changed) await preferences!.set(_hiddenLocalMangaKey, hidden);
    return items;
  }

  Future<void> unlinkFile(String remoteId) => _documents.unlink(remoteId);

  /// Unlinks several files with one preferences write; originals stay on disk.
  Future<void> unlinkFiles(Iterable<String> remoteIds) =>
      _documents.unlinkMany(remoteIds);

  String _catalogKey(String remoteId, String? root) =>
      _documents.handles(remoteId) ? remoteId : _id('$root\u0000$remoteId');

  Future<void> hideFromCatalog(MediaItem item) => hideManyFromCatalog([item]);

  /// Hides several works from the catalog in a single write. A selection-wide
  /// action must not leave a half-hidden batch behind on an I/O error.
  Future<void> hideManyFromCatalog(Iterable<MediaItem> items) async {
    final hidden = hiddenWorks;
    String? root;
    var changed = false;
    for (final item in items) {
      String? rootPath;
      if (!_documents.handles(item.remoteId)) {
        root ??= storagePathIdentity((await resolveRoot()).path);
        rootPath = root;
      }
      final key = _catalogKey(item.remoteId, rootPath);
      if (hidden[key] == item.title) continue;
      hidden[key] = item.title;
      changed = true;
    }
    if (changed) await preferences!.set(_hiddenLocalMangaKey, hidden);
  }

  Future<void> restoreToCatalog(String key) => restoreManyToCatalog([key]);

  /// Restores hidden works and returns how many keys were actually listed.
  Future<int> restoreManyToCatalog(Iterable<String> keys) async {
    final hidden = hiddenWorks;
    var removed = 0;
    for (final key in keys) {
      if (hidden.remove(key) != null) removed++;
    }
    if (removed > 0) await preferences!.set(_hiddenLocalMangaKey, hidden);
    return removed;
  }

  final bool createRootIfMissing;
  final int maxFolderEntriesLimit;
  final int maxPagesLimit;
  final int maxChapterDepthLimit;
  String? _lastResolvedRootPath;

  String? get lastResolvedRootPath => _lastResolvedRootPath;

  @override
  SourceDescriptor get descriptor => const SourceDescriptor(
    id: id,
    name: '本地来源',
    type: MediaType.manga,
    kind: SourceKind.builtin,
    lang: 'local',
    capabilities: <SourceCapability>{
      SourceCapability.discover,
      SourceCapability.search,
      SourceCapability.detail,
      SourceCapability.content,
    },
  );

  @override
  bool get isReady => true;

  @override
  List<DiscoverFeed> get feeds => const <DiscoverFeed>[
    DiscoverFeed(id: 'popular', name: '全部'),
    DiscoverFeed(id: 'recent', name: '最近修改'),
  ];

  Future<String> localRootPath() async {
    if (hasDocumentRoot) return _documents.rootLabel;
    final root = await resolveRoot();
    final display = storagePathIdentity(root.path);
    _lastResolvedRootPath = display;
    return display;
  }

  static bool _isPermissionError(FileSystemException error) {
    final code = error.osError?.errorCode;
    if (Platform.isWindows) {
      if (code == 5 || code == 19) return true;
    } else {
      if (code == 1 || code == 13 || code == 30) return true;
    }
    final msg = '${error.message} ${error.osError?.message ?? ''}'
        .toLowerCase();
    return msg.contains('permission denied') ||
        msg.contains('access is denied') ||
        msg.contains('operation not permitted') ||
        msg.contains('read-only') ||
        msg.contains('拒绝访问');
  }

  static SourceException _wrapFsError(Object error, {required String action}) {
    if (error is SourceException) return error;
    if (error is FormatException) {
      return SourceException(
        sourceId: id,
        type: SourceErrorType.parse,
        message: error.message,
        cause: error,
      );
    }
    if (error is FileSystemException) {
      return SourceException(
        sourceId: id,
        type: _isPermissionError(error)
            ? SourceErrorType.permission
            : SourceErrorType.parse,
        message: action,
        cause: error,
      );
    }
    return SourceException(
      sourceId: id,
      type: SourceErrorType.parse,
      message: action,
      cause: error,
    );
  }

  /// Resolves and verifies the local manga root directory.
  /// Returns `null` only when missing and creation is disabled; throws
  /// [SourceException] on permission/IO failures or non-directory/symlink roots.
  Future<({Directory directory, String canonical})?> _openRoot({
    bool allowCreate = false,
  }) async {
    _lastResolvedRootPath = null;
    final Directory raw;
    try {
      raw = await resolveRoot();
    } on SourceException {
      rethrow;
    } catch (error) {
      throw _wrapFsError(error, action: '无法解析本地漫画目录');
    }
    final rawPath = raw.path.trim();
    if (rawPath.isEmpty ||
        rawPath.startsWith('content://') ||
        !p.isAbsolute(rawPath)) {
      throw const SourceException(
        sourceId: id,
        type: SourceErrorType.parse,
        message: '本地漫画目录路径无效',
      );
    }
    final identity = storagePathIdentity(rawPath);
    _lastResolvedRootPath = identity;
    final dir = Directory(storageFilePath(identity));
    FileSystemEntityType type;
    try {
      type = await FileSystemEntity.type(dir.path, followLinks: false);
    } catch (error) {
      throw _wrapFsError(error, action: '无法访问本地漫画目录');
    }
    if (type == FileSystemEntityType.notFound) {
      if (!allowCreate || !createRootIfMissing) return null;
      try {
        await _ensureSafeAncestorsForCreate(identity);
        await dir.create(recursive: true);
        type = await FileSystemEntity.type(dir.path, followLinks: false);
      } catch (error) {
        throw _wrapFsError(error, action: '无法创建本地漫画目录');
      }
    }
    if (type == FileSystemEntityType.link) {
      throw const SourceException(
        sourceId: id,
        type: SourceErrorType.parse,
        message: '本地漫画目录不能是符号链接',
      );
    }
    if (type != FileSystemEntityType.directory) {
      throw const SourceException(
        sourceId: id,
        type: SourceErrorType.parse,
        message: '本地漫画目录路径已被文件占用',
      );
    }
    try {
      final canonical = await _canonicalDirectory(dir);
      return (directory: dir, canonical: canonical);
    } catch (error) {
      throw _wrapFsError(error, action: '无法访问本地漫画目录');
    }
  }

  static Future<void> _ensureSafeAncestorsForCreate(String identity) async {
    var current = identity;
    while (true) {
      final type = await FileSystemEntity.type(
        storageFilePath(current),
        followLinks: false,
      );
      if (type == FileSystemEntityType.link) {
        if (!await _isAllowedAndroidAlias(current)) {
          throw const FormatException('本地漫画目录祖先包含不安全符号链接');
        }
      } else if (type != FileSystemEntityType.notFound) {
        if (type != FileSystemEntityType.directory) {
          throw const FormatException('本地漫画目录上级不是普通目录');
        }
        break;
      }
      final parent = p.dirname(current);
      if (parent == current) break;
      current = parent;
    }
  }

  static Future<bool> _isAllowedAndroidAlias(String part) async {
    if (!Platform.isAndroid) return false;
    final resolved = storagePathIdentity(
      await Directory(storageFilePath(part)).resolveSymbolicLinks(),
    );
    return (part == '/data/data' && resolved == '/data/user/0') ||
        (part == '/data/user/0' && resolved == '/data/data');
  }

  static Future<String> _canonicalDirectory(Directory dir) async =>
      storagePathIdentity(
        await Directory(storageFilePath(dir.path)).resolveSymbolicLinks(),
      );

  static Future<String> _canonicalFile(File file) async => storagePathIdentity(
    await File(storageFilePath(file.path)).resolveSymbolicLinks(),
  );

  static bool _isWithinCanonical(String rootCanonical, String targetCanonical) {
    if (Platform.isWindows) {
      return p.windows.isWithin(
        rootCanonical.toLowerCase(),
        targetCanonical.toLowerCase(),
      );
    }
    return p.isWithin(rootCanonical, targetCanonical);
  }

  static bool _isSafeSegment(String segment) {
    if (segment.isEmpty ||
        segment.length > 255 ||
        segment == '.' ||
        segment == '..' ||
        segment.contains('/') ||
        segment.contains('\\') ||
        segment.contains(':') ||
        segment.contains('\u0000')) {
      return false;
    }
    return true;
  }

  @override
  Future<List<MediaItem>> discover(DiscoverFeed feed, {int page = 1}) async {
    if (page > 1) return const <MediaItem>[];
    final entries = await _scanAllSeries();
    if (entries.isEmpty) return const <MediaItem>[];
    if (feed.id == 'recent' || feed.id == 'latest') {
      entries.sort((a, b) {
        final byTime = b.modifiedAt.compareTo(a.modifiedAt);
        return byTime != 0
            ? byTime
            : naturalCompare(a.item.title, b.item.title);
      });
    } else {
      entries.sort((a, b) {
        final byTitle = naturalCompare(a.item.title, b.item.title);
        return byTitle != 0
            ? byTitle
            : naturalCompare(a.item.remoteId, b.item.remoteId);
      });
    }
    return [for (final entry in entries) entry.item];
  }

  @override
  Future<List<MediaItem>> search(String keyword, {int page = 1}) async {
    if (page > 1) return const <MediaItem>[];
    final needle = keyword.trim().toLowerCase();
    final entries = await _scanAllSeries();
    if (entries.isEmpty) return const <MediaItem>[];
    entries.sort((a, b) {
      final byTitle = naturalCompare(a.item.title, b.item.title);
      return byTitle != 0
          ? byTitle
          : naturalCompare(a.item.remoteId, b.item.remoteId);
    });
    if (needle.isEmpty) return [for (final entry in entries) entry.item];
    return [
      for (final entry in entries)
        if (_matchesQuery(entry.item, needle)) entry.item,
    ];
  }

  static bool _matchesQuery(MediaItem item, String needle) {
    if (item.title.toLowerCase().contains(needle)) return true;
    if (item.remoteId.toLowerCase().contains(needle)) return true;
    if (item.author?.toLowerCase().contains(needle) == true) return true;
    if (item.description?.toLowerCase().contains(needle) == true) return true;
    return item.tags.any((tag) => tag.toLowerCase().contains(needle));
  }

  @override
  Future<MediaItem> detail(MediaItem item) async {
    if (_documents.handles(item.remoteId)) {
      return (await _documents.resolve(item.remoteId)).item;
    }
    final resolved = await _resolveSeriesDirectory(item.remoteId);
    final scanned = await _scanSeries(
      resolved.directory,
      seriesName: resolved.name,
      seriesCanonical: resolved.canonical,
    );
    return scanned.item;
  }

  @override
  Future<List<Chapter>> chapters(MediaItem item) async {
    if (_documents.handles(item.remoteId)) {
      return (await _documents.resolve(item.remoteId)).chapters;
    }
    final resolved = await _resolveSeriesDirectory(item.remoteId);
    final metadata = await _readMetadata(
      resolved.directory,
      resolved.canonical,
    );
    final seriesTitle = metadata.title ?? resolved.name;
    final candidates = await _scanChapterCandidates(
      resolved.directory,
      seriesName: resolved.name,
      seriesCanonical: resolved.canonical,
    );
    return [
      for (var index = 0; index < candidates.length; index++)
        Chapter(
          sourceId: id,
          remoteId: '${resolved.name}/${candidates[index].rawName}',
          title: candidates[index].title,
          url: _chapterUrl(resolved.name, candidates[index].rawName),
          sortIndex: index,
          number: recognizeMangaChapterNumber(
            mangaTitle: seriesTitle,
            chapterTitle: candidates[index].title,
          ),
          releaseDate: candidates[index].modifiedAt,
        ),
    ];
  }

  @override
  Future<ChapterContent> content(Chapter chapter) async {
    if (_documents.handles(chapter.remoteId)) {
      return _documents.content(chapter);
    }
    final parts = chapter.remoteId.split('/');
    if (parts.length != 2 ||
        !_isSafeSegment(parts[0]) ||
        (parts[1] != ':images' && !_isSafeSegment(parts[1]))) {
      throw SourceException(
        sourceId: id,
        type: SourceErrorType.parse,
        message: '本地章节路径格式无效',
      );
    }
    final series = await _resolveSeriesDirectory(parts[0]);
    final entryName = parts[1];
    if (entryName == ':images') {
      final images = await _collectFolderImages(
        series.directory,
        series.canonical,
      );
      return ChapterContent(
        images: [
          for (final image in images)
            if (!image.relativePath.contains('/') &&
                p.basenameWithoutExtension(image.relativePath).toLowerCase() !=
                    'cover')
              Uri.file(storagePathIdentity(image.file.path)).toString(),
        ],
      );
    }
    final targetPath = storageFilePath(
      p.join(storagePathIdentity(series.directory.path), entryName),
    );
    final type = await FileSystemEntity.type(targetPath, followLinks: false);
    if (type == FileSystemEntityType.notFound) {
      throw SourceException(
        sourceId: id,
        type: SourceErrorType.notFound,
        message: '本地章节不存在或已被移动，请刷新目录',
      );
    }
    if (type == FileSystemEntityType.link) {
      throw SourceException(
        sourceId: id,
        type: SourceErrorType.parse,
        message: '已拒绝读取符号链接章节',
      );
    }
    if (type == FileSystemEntityType.directory) {
      final dir = Directory(targetPath);
      final canonical = await _canonicalDirectory(dir);
      if (!_isWithinCanonical(series.canonical, canonical)) {
        throw SourceException(
          sourceId: id,
          type: SourceErrorType.parse,
          message: '章节目录超出本地来源范围',
        );
      }
      final images = await _collectFolderImages(dir, canonical);
      if (images.isEmpty) {
        throw SourceException(
          sourceId: id,
          type: SourceErrorType.notFound,
          message: '该章节目录没有可阅读的图片',
        );
      }
      return ChapterContent(
        images: [
          for (final image in images)
            Uri.file(storagePathIdentity(image.file.path)).toString(),
        ],
      );
    }
    if (type == FileSystemEntityType.file &&
        LocalMangaArchive.isSupportedArchive(entryName)) {
      final file = File(targetPath);
      final canonical = await _canonicalFile(file);
      if (!_isWithinCanonical(series.canonical, canonical)) {
        throw SourceException(
          sourceId: id,
          type: SourceErrorType.parse,
          message: '压缩包超出本地来源范围',
        );
      }
      try {
        final entries = await LocalMangaArchive.listImageEntries(file);
        if (entries.isEmpty) {
          throw SourceException(
            sourceId: id,
            type: SourceErrorType.notFound,
            message: '该压缩包内没有可阅读的图片',
          );
        }
        final mtime = (await file.stat()).modified.millisecondsSinceEpoch;
        final identity = storagePathIdentity(file.path);
        return ChapterContent(
          images: [
            for (final entry in entries)
              LocalArchiveImageUri(
                archivePath: identity,
                entryName: entry.rawName,
                modifiedMs: mtime,
              ).encode(),
          ],
        );
      } on FormatException catch (error) {
        throw SourceException(
          sourceId: id,
          type: SourceErrorType.parse,
          message: error.message,
          cause: error,
        );
      } on FileSystemException catch (error) {
        throw _wrapFsError(error, action: '无法读取本地压缩包');
      }
    }
    throw SourceException(
      sourceId: id,
      type: SourceErrorType.parse,
      message: '仅支持图片目录或 ZIP/CBZ 章节',
    );
  }

  /// Only the active root and explicitly selected files may supply pages.
  Future<Uint8List> readArchiveImage(LocalArchiveImageUri uri) async {
    if (uri.archivePath.startsWith(_referencePrefix)) {
      return _documents.readPage(uri);
    }
    final root = await _openRoot();
    if (root == null) {
      throw const FormatException('本地漫画目录不存在');
    }
    final targetPath = storageFilePath(uri.archivePath);
    final type = await FileSystemEntity.type(targetPath, followLinks: false);
    if (type != FileSystemEntityType.file ||
        !LocalMangaArchive.isSupportedArchive(uri.archivePath)) {
      throw const FormatException('本地压缩包不存在或类型不受支持');
    }
    final file = File(targetPath);
    final canonical = await _canonicalFile(file);
    if (!_isWithinCanonical(root.canonical, canonical)) {
      throw const FormatException('压缩包不在本地来源目录内');
    }
    return LocalMangaArchive.readEntryBytes(file, uri.entryName);
  }

  static String _chapterUrl(String seriesName, String entryName) =>
      'local-chapter:${Uri.encodeComponent(seriesName)}/${Uri.encodeComponent(entryName)}';

  Future<({Directory directory, String name, String canonical})>
  _resolveSeriesDirectory(String remoteId) async {
    if (!_isSafeSegment(remoteId)) {
      throw SourceException(
        sourceId: id,
        type: SourceErrorType.parse,
        message: '本地作品目录名无效',
      );
    }
    final root = await _openRoot();
    if (root == null) {
      throw SourceException(
        sourceId: id,
        type: SourceErrorType.notFound,
        message: '本地漫画目录不存在',
      );
    }
    final targetPath = storageFilePath(
      p.join(storagePathIdentity(root.directory.path), remoteId),
    );
    final type = await FileSystemEntity.type(targetPath, followLinks: false);
    if (type == FileSystemEntityType.notFound) {
      throw SourceException(
        sourceId: id,
        type: SourceErrorType.notFound,
        message: '本地作品目录不存在或已被移动',
      );
    }
    if (type != FileSystemEntityType.directory) {
      throw SourceException(
        sourceId: id,
        type: SourceErrorType.parse,
        message: '已拒绝读取符号链接或非目录作品',
      );
    }
    final dir = Directory(targetPath);
    final canonical = await _canonicalDirectory(dir);
    if (!_isWithinCanonical(root.canonical, canonical)) {
      throw SourceException(
        sourceId: id,
        type: SourceErrorType.parse,
        message: '作品目录超出本地来源范围',
      );
    }
    return (directory: dir, name: remoteId, canonical: canonical);
  }

  Future<List<_ScannedSeries>> _scanAllSeries() async {
    final hidden = hiddenWorks;
    final results = await _documents.scanLinks();
    results.removeWhere((entry) => hidden.containsKey(entry.item.remoteId));
    if (hasDocumentRoot) {
      _lastResolvedRootPath = _documents.rootLabel;
      results.addAll(
        (await _documents.scanTree()).where(
          (entry) => !hidden.containsKey(entry.item.remoteId),
        ),
      );
      return results;
    }
    final root = await _openRoot(allowCreate: true);
    if (root == null) return results;
    final rootPath = storagePathIdentity(root.directory.path);
    final linkedIds = results.map((e) => e.item.remoteId).toSet();
    var scanned = 0;
    try {
      await for (final entity in root.directory.list(followLinks: false)) {
        if (++scanned > maxFolderEntriesLimit) {
          throw SourceException(
            sourceId: id,
            type: SourceErrorType.parse,
            message: '本地漫画目录条目数超过 $maxFolderEntriesLimit 限制',
          );
        }
        final name = p.basename(storagePathIdentity(entity.path));
        if (name.startsWith('.') || !_isSafeSegment(name)) continue;
        final type = await FileSystemEntity.type(
          entity.path,
          followLinks: false,
        );
        if (type == FileSystemEntityType.file &&
            LocalMangaArchive.isSupportedArchive(name)) {
          try {
            final file = await _documents.localFile(
              entity.path,
              root: root.canonical,
            );
            if (!linkedIds.contains(file.id) && !hidden.containsKey(file.id)) {
              results.add((await _documents.single(file)).summary);
            }
          } on FormatException {
            continue;
          } on FileSystemException {
            continue;
          } on RangeError {
            continue;
          }
          continue;
        }
        if (type != FileSystemEntityType.directory ||
            hidden.containsKey(_catalogKey(name, rootPath))) {
          continue;
        }
        try {
          final dir = Directory(storageFilePath(entity.path));
          final canonical = await _canonicalDirectory(dir);
          if (!_isWithinCanonical(root.canonical, canonical)) continue;
          results.add(
            await _scanSeries(
              dir,
              seriesName: name,
              seriesCanonical: canonical,
            ),
          );
        } catch (_) {
          // One unreadable or escaped series folder must not block other works.
          continue;
        }
      }
    } on SourceException {
      rethrow;
    } catch (error) {
      throw _wrapFsError(error, action: '无法读取本地漫画目录');
    }
    return results;
  }

  Future<_ScannedSeries> _scanSeries(
    Directory dir, {
    required String seriesName,
    required String seriesCanonical,
  }) async {
    final stat = await dir.stat();
    var latestModified = stat.modified;
    final metadata = await _readMetadata(dir, seriesCanonical);
    var coverUrl = await _findExplicitCover(dir, seriesCanonical);
    List<_ChapterCandidate> chapters;
    try {
      chapters = await _scanChapterCandidates(
        dir,
        seriesName: seriesName,
        seriesCanonical: seriesCanonical,
      );
    } on SourceException {
      // Keep the series visible in browse/detail; chapters() reports the limit
      // or access error directly instead of silently hiding the work.
      chapters = const <_ChapterCandidate>[];
    }
    for (final chapter in chapters) {
      if (chapter.modifiedAt.isAfter(latestModified)) {
        latestModified = chapter.modifiedAt;
      }
    }
    coverUrl ??= await _findFallbackCover(chapters, seriesCanonical);
    final item = MediaItem(
      sourceId: id,
      remoteId: seriesName,
      type: MediaType.manga,
      title: metadata.title ?? seriesName,
      url: 'local-series:${Uri.encodeComponent(seriesName)}',
      coverUrl: coverUrl,
      author: metadata.author,
      description: metadata.description,
      tags: metadata.tags,
      status: metadata.status,
    );
    return _ScannedSeries(item: item, modifiedAt: latestModified);
  }

  Future<String?> _findExplicitCover(
    Directory seriesDir,
    String seriesCanonical,
  ) async {
    final matches = <int, File>{};
    await for (final entity in seriesDir.list(followLinks: false)) {
      final name = p.basename(storagePathIdentity(entity.path));
      final lower = name.toLowerCase();
      if (!lower.startsWith('cover.')) continue;
      final ext = p.extension(lower);
      final priority = _coverExtensions.indexOf(ext);
      if (priority < 0 || matches.containsKey(priority)) continue;
      final type = await FileSystemEntity.type(entity.path, followLinks: false);
      if (type != FileSystemEntityType.file) continue;
      final file = File(storageFilePath(entity.path));
      try {
        final canonical = await _canonicalFile(file);
        if (!_isWithinCanonical(seriesCanonical, canonical)) continue;
        final length = await file.length();
        if (length <= 0 || length > LocalMangaArchive.maxImageBytes) continue;
        matches[priority] = file;
      } catch (_) {
        continue;
      }
    }
    if (matches.isEmpty) return null;
    final bestPriority = matches.keys.reduce((a, b) => a < b ? a : b);
    final best = matches[bestPriority]!;
    return Uri.file(storagePathIdentity(best.path)).toString();
  }

  Future<String?> _findFallbackCover(
    List<_ChapterCandidate> chapters,
    String seriesCanonical,
  ) async {
    for (final chapter in chapters) {
      if (!chapter.isArchive) {
        final first = chapter.firstFolderImage;
        if (first != null) {
          return Uri.file(storagePathIdentity(first.path)).toString();
        }
        continue;
      }
      final file = File(storageFilePath(chapter.path));
      try {
        final canonical = await _canonicalFile(file);
        if (!_isWithinCanonical(seriesCanonical, canonical)) continue;
        final entries = await LocalMangaArchive.listImageEntries(file);
        if (entries.isEmpty) continue;
        return LocalArchiveImageUri(
          archivePath: storagePathIdentity(file.path),
          entryName: entries.first.rawName,
          modifiedMs: chapter.modifiedAt.millisecondsSinceEpoch,
        ).encode();
      } catch (_) {
        // Corrupt or oversized first archive must not block cover lookup or listing.
        continue;
      }
    }
    return null;
  }

  Future<List<_ChapterCandidate>> _scanChapterCandidates(
    Directory seriesDir, {
    required String seriesName,
    required String seriesCanonical,
  }) async {
    final results = <_ChapterCandidate>[];
    File? directPage;
    var scanned = 0;
    try {
      await for (final entity in seriesDir.list(followLinks: false)) {
        if (++scanned > maxFolderEntriesLimit) {
          throw SourceException(
            sourceId: id,
            type: SourceErrorType.parse,
            message: '作品目录条目数超过 $maxFolderEntriesLimit 限制',
          );
        }
        final rawName = p.basename(storagePathIdentity(entity.path));
        if (rawName.startsWith('.') || !_isSafeSegment(rawName)) continue;
        final type = await FileSystemEntity.type(
          entity.path,
          followLinks: false,
        );
        if (type == FileSystemEntityType.link) continue;
        if (type == FileSystemEntityType.directory) {
          final dir = Directory(storageFilePath(entity.path));
          String canonical;
          try {
            canonical = await _canonicalDirectory(dir);
          } catch (_) {
            continue;
          }
          if (!_isWithinCanonical(seriesCanonical, canonical)) continue;
          File? firstImage;
          try {
            final images = await _collectFolderImages(dir, canonical);
            if (images.isEmpty) continue;
            firstImage = images.first.file;
          } on SourceException {
            // Keep over-limit or unreadable chapter visible so opening it
            // reports the exact error instead of silently hiding or truncating.
            firstImage = null;
          } catch (_) {
            continue;
          }
          try {
            final stat = await dir.stat();
            results.add(
              _ChapterCandidate(
                rawName: rawName,
                title: rawName,
                path: dir.path,
                isArchive: false,
                modifiedAt: stat.modified,
                firstFolderImage: firstImage,
              ),
            );
          } catch (_) {
            continue;
          }
        } else if (type == FileSystemEntityType.file &&
            LocalMangaArchive.isSupportedImage(rawName) &&
            p.basenameWithoutExtension(rawName).toLowerCase() != 'cover' &&
            (directPage == null ||
                naturalCompare(rawName, p.basename(directPage.path)) < 0)) {
          directPage = File(storageFilePath(entity.path));
        } else if (type == FileSystemEntityType.file &&
            LocalMangaArchive.isSupportedArchive(rawName)) {
          final file = File(storageFilePath(entity.path));
          try {
            final canonical = await _canonicalFile(file);
            if (!_isWithinCanonical(seriesCanonical, canonical)) continue;
            final stat = await file.stat();
            final title = p.basenameWithoutExtension(rawName);
            results.add(
              _ChapterCandidate(
                rawName: rawName,
                title: title.isEmpty ? rawName : title,
                path: file.path,
                isArchive: true,
                modifiedAt: stat.modified,
              ),
            );
          } catch (_) {
            continue;
          }
        }
      }
    } on SourceException {
      rethrow;
    } catch (error) {
      throw _wrapFsError(error, action: '无法读取作品目录');
    }
    if (results.isEmpty &&
        directPage != null &&
        _isWithinCanonical(seriesCanonical, await _canonicalFile(directPage))) {
      results.add(
        _ChapterCandidate(
          rawName: ':images',
          title: seriesName,
          path: seriesDir.path,
          isArchive: false,
          modifiedAt: (await directPage.stat()).modified,
          firstFolderImage: directPage,
        ),
      );
    }
    results.sort((a, b) {
      final byTitle = naturalCompare(a.title, b.title);
      return byTitle != 0 ? byTitle : naturalCompare(a.rawName, b.rawName);
    });
    return results;
  }

  Future<List<({String relativePath, File file})>> _collectFolderImages(
    Directory chapterDir,
    String chapterCanonical,
  ) async {
    final images = <({String relativePath, File file})>[];
    final visited = <String>{
      Platform.isWindows ? chapterCanonical.toLowerCase() : chapterCanonical,
    };
    var scanned = 0;

    Future<void> walk(Directory current, int depth) async {
      if (depth > maxChapterDepthLimit) {
        throw SourceException(
          sourceId: id,
          type: SourceErrorType.parse,
          message: '章节目录嵌套超过 $maxChapterDepthLimit 层限制',
        );
      }
      try {
        await for (final entity in current.list(followLinks: false)) {
          if (++scanned > maxFolderEntriesLimit) {
            throw SourceException(
              sourceId: id,
              type: SourceErrorType.parse,
              message: '章节目录条目数超过 $maxFolderEntriesLimit 限制',
            );
          }
          final name = p.basename(storagePathIdentity(entity.path));
          if (name.startsWith('.') || !_isSafeSegment(name)) continue;
          final type = await FileSystemEntity.type(
            entity.path,
            followLinks: false,
          );
          if (type == FileSystemEntityType.link) continue;
          if (type == FileSystemEntityType.directory) {
            if (depth >= maxChapterDepthLimit) {
              throw SourceException(
                sourceId: id,
                type: SourceErrorType.parse,
                message: '章节目录嵌套超过 $maxChapterDepthLimit 层限制',
              );
            }
            final sub = Directory(storageFilePath(entity.path));
            String canonical;
            try {
              canonical = await _canonicalDirectory(sub);
            } catch (_) {
              continue;
            }
            if (!_isWithinCanonical(chapterCanonical, canonical)) continue;
            final visitKey = Platform.isWindows
                ? canonical.toLowerCase()
                : canonical;
            if (!visited.add(visitKey)) continue;
            await walk(sub, depth + 1);
          } else if (type == FileSystemEntityType.file &&
              LocalMangaArchive.isSupportedImage(name)) {
            final file = File(storageFilePath(entity.path));
            String canonical;
            int length;
            try {
              canonical = await _canonicalFile(file);
              if (!_isWithinCanonical(chapterCanonical, canonical)) continue;
              length = await file.length();
            } catch (_) {
              continue;
            }
            if (length <= 0 || length > LocalMangaArchive.maxImageBytes) {
              continue;
            }
            if (images.length >= maxPagesLimit) {
              throw SourceException(
                sourceId: id,
                type: SourceErrorType.parse,
                message: '单话图片数超过 $maxPagesLimit 页限制',
              );
            }
            final rel = p
                .relative(
                  storagePathIdentity(file.path),
                  from: storagePathIdentity(chapterDir.path),
                )
                .replaceAll('\\', '/');
            images.add((relativePath: rel, file: file));
          }
        }
      } on SourceException {
        rethrow;
      } catch (error) {
        throw _wrapFsError(error, action: '无法读取章节目录');
      }
    }

    await walk(chapterDir, 0);
    images.sort((a, b) => naturalCompare(a.relativePath, b.relativePath));
    return images;
  }

  Future<_LocalSeriesMetadata> _readMetadata(
    Directory seriesDir,
    String seriesCanonical,
  ) async {
    File? comicInfo;
    File? detailsJson;
    await for (final entity in seriesDir.list(followLinks: false)) {
      final lower = p.basename(storagePathIdentity(entity.path)).toLowerCase();
      if (lower != 'comicinfo.xml' && lower != 'details.json') continue;
      final type = await FileSystemEntity.type(entity.path, followLinks: false);
      if (type != FileSystemEntityType.file) continue;
      final file = File(storageFilePath(entity.path));
      try {
        final canonical = await _canonicalFile(file);
        if (!_isWithinCanonical(seriesCanonical, canonical)) continue;
        final length = await file.length();
        if (length <= 0 || length > maxMetadataBytes) continue;
        if (lower == 'comicinfo.xml') {
          comicInfo = file;
        } else {
          detailsJson = file;
        }
      } catch (_) {
        continue;
      }
    }
    if (comicInfo != null) {
      final parsed = await _parseComicInfo(comicInfo);
      if (parsed != null) return parsed;
    }
    if (detailsJson != null) {
      final parsed = await _parseDetailsJson(detailsJson);
      if (parsed != null) return parsed;
    }
    return const _LocalSeriesMetadata();
  }

  static Future<_LocalSeriesMetadata?> _parseComicInfo(File file) async {
    try {
      final text = utf8.decode(await file.readAsBytes(), allowMalformed: true);
      final document = XmlDocument.parse(text);
      final root = document.rootElement;
      String? field(String name) {
        for (final element in root.childElements) {
          if (element.name.local.toLowerCase() == name.toLowerCase()) {
            final value = element.innerText.trim();
            if (value.isNotEmpty) return value;
          }
        }
        return null;
      }

      final title = field('Series') ?? field('Title');
      final author = field('Writer') ?? field('Penciller');
      final description = field('Summary');
      final genreRaw = field('Genre');
      final tags = genreRaw == null
          ? const <String>[]
          : genreRaw
                .split(',')
                .map((part) => part.trim())
                .where((part) => part.isNotEmpty)
                .toList(growable: false);
      return _LocalSeriesMetadata(
        title: title,
        author: author,
        description: description,
        tags: tags,
      );
    } catch (_) {
      return null;
    }
  }

  static Future<_LocalSeriesMetadata?> _parseDetailsJson(File file) async {
    try {
      final text = utf8.decode(await file.readAsBytes(), allowMalformed: true);
      final decoded = jsonDecode(text);
      if (decoded is! Map) return null;
      String? stringOf(String key) {
        final value = decoded[key];
        if (value is String && value.trim().isNotEmpty) return value.trim();
        return null;
      }

      final rawGenres = decoded['genre'];
      final tags = <String>[
        if (rawGenres is List)
          for (final item in rawGenres)
            if (item is String && item.trim().isNotEmpty) item.trim(),
      ];
      final rawStatus = decoded['status'];
      final status = switch (rawStatus?.toString().trim()) {
        null || '' || '0' => null,
        '1' => '连载中',
        '2' => '已完结',
        '3' => '已获授权',
        '4' => '已出版完毕',
        '5' => '已取消',
        '6' => '暂停连载',
        final text => text,
      };
      return _LocalSeriesMetadata(
        title: stringOf('title'),
        author: stringOf('author') ?? stringOf('artist'),
        description: stringOf('description'),
        tags: tags,
        status: status,
      );
    } catch (_) {
      return null;
    }
  }
}

class _ScannedSeries {
  const _ScannedSeries({required this.item, required this.modifiedAt});
  final MediaItem item;
  final DateTime modifiedAt;
}

class _ChapterCandidate {
  const _ChapterCandidate({
    required this.rawName,
    required this.title,
    required this.path,
    required this.isArchive,
    required this.modifiedAt,
    this.firstFolderImage,
  });

  final String rawName;
  final String title;
  final String path;
  final bool isArchive;
  final DateTime modifiedAt;
  final File? firstFolderImage;
}

class _LocalSeriesMetadata {
  const _LocalSeriesMetadata({
    this.title,
    this.author,
    this.description,
    this.tags = const <String>[],
    this.status,
  });

  final String? title;
  final String? author;
  final String? description;
  final List<String> tags;
  final String? status;
}
