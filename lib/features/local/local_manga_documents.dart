part of 'local_manga_source.dart';

const _comicChannel = MethodChannel('triomi/platform');
const _treeKey = 'localManga.tree';
const _filesKey = 'localManga.files';
const _referencePrefix = 'comic-ref:';

bool _isDocumentGrant(String path) =>
    path.startsWith('content://') || path.startsWith('ios-comic:');

// The platform owns the descriptor until the worker finishes. Opening a
// /proc/self/fd link instead would re-check Android's filesystem permissions.
@ffi.Native<
  ffi.IntPtr Function(ffi.Int32, ffi.Pointer<ffi.Uint8>, ffi.Size, ffi.Int64)
>(symbol: 'pread64', isLeaf: true)
external int _pread(int fd, ffi.Pointer<ffi.Uint8> data, int size, int offset);

@ffi.Native<
  ffi.IntPtr Function(ffi.Int32, ffi.Pointer<ffi.Uint8>, ffi.Size, ffi.Int64)
>(symbol: 'pread', isLeaf: true)
external int _preadDarwin(
  int fd,
  ffi.Pointer<ffi.Uint8> data,
  int size,
  int offset,
);

class _DocumentHandle extends zip.AbstractFileHandle {
  _DocumentHandle(this.fd, this.length);
  final int fd;
  @override
  final int length;
  @override
  int position = 0;
  @override
  bool isOpen = true;
  @override
  Future<void> close() async => closeSync();
  @override
  void closeSync() => isOpen = false;
  @override
  void writeFromSync(List<int> buffer, [int start = 0, int? end]) =>
      throw UnsupportedError('只读文件');
  @override
  int readInto(Uint8List buffer, [int? length]) {
    final wanted = length ?? buffer.length;
    if (!isOpen ||
        wanted < 0 ||
        wanted > buffer.length ||
        position < 0 ||
        position + wanted > this.length) {
      throw const FormatException('文件读取范围无效');
    }
    var offset = 0;
    final darwin = Platform.isIOS;
    while (offset < wanted) {
      final view = offset == 0 ? buffer : Uint8List.sublistView(buffer, offset);
      final count = darwin
          ? _preadDarwin(fd, view.address, wanted - offset, position)
          : _pread(fd, view.address, wanted - offset, position);
      if (count <= 0) throw const FormatException('无法继续读取，请重新选择本地文件');
      offset += count;
      position += count;
    }
    return offset;
  }
}

typedef _Input = ({int fd, int size});
Future<List<LocalArchiveEntry>> _listDocument(_Input use) =>
    LocalMangaArchive._list(
      zip.InputFileStream.withFileHandle(_DocumentHandle(use.fd, use.size)),
    );
Future<Uint8List> _documentPage((_Input, String?) request) async {
  final (use, entry) = request;
  final handle = _DocumentHandle(use.fd, use.size);
  if (entry == null) {
    final bytes = Uint8List(use.size);
    handle.readInto(bytes);
    return bytes;
  }
  return LocalMangaArchive._read(
    zip.InputFileStream.withFileHandle(handle),
    entry,
    LocalMangaArchive.maxImageBytes,
  );
}

String _id(String value) => sha256.convert(utf8.encode(value)).toString();

class _ComicFile {
  _ComicFile(this.path, this.name, this.modified, {this.directory = false});
  factory _ComicFile.document(Map<Object?, Object?> row) => _ComicFile(
    row['uri'] as String,
    row['name'] as String,
    row['modified'] as int? ?? 0,
    directory: row['directory'] == true,
  );
  final String path, name;
  final bool directory;
  final int modified;
  (int, int)? physical;
  late final String id =
      'file:${_id(Platform.isWindows ? path.toLowerCase() : path)}';
  bool get isDocument => _isDocumentGrant(path);
  bool get archive => LocalMangaArchive.isSupportedArchive(name);
  bool get image => LocalMangaArchive.isSupportedImage(name);
  String get title => directory ? name : p.basenameWithoutExtension(name);

  Future<T> _use<T>(int limit, Future<T> Function(_Input) action) async {
    final opened = (await _comicChannel.invokeMapMethod<String, int>(
      'localComicOpen',
      {'uri': path},
    ))!;
    final fd = opened['fd']!;
    try {
      final size = opened['size']!;
      if ((opened['ino'] ?? 0) > 0) physical = (opened['dev']!, opened['ino']!);
      if (size <= 0 || size > limit) throw const FormatException('本地文件为空或过大');
      return await action((fd: fd, size: size));
    } finally {
      await _comicChannel.invokeMethod<void>('localComicClose', {'fd': fd});
    }
  }

  Future<List<LocalArchiveEntry>> entries() async {
    if (!archive) throw const FormatException('请选择 ZIP 或 CBZ');
    return isDocument
        ? _use(
            LocalMangaArchive.maxArchiveBytes,
            (use) => compute(_listDocument, use),
          )
        : LocalMangaArchive.listImageEntries(File(path));
  }

  Future<Uint8List> read(String entry) async {
    if (archive) {
      if (!LocalMangaArchive.isSafeEntryName(entry) ||
          !LocalMangaArchive.isSupportedImage(entry)) {
        throw const FormatException('图片页无效');
      }
      return isDocument
          ? _use(
              LocalMangaArchive.maxArchiveBytes,
              (use) => compute(_documentPage, (use, entry)),
            )
          : LocalMangaArchive.readEntryBytes(File(path), entry);
    }
    if (!image || name != entry) throw const FormatException('图片引用无效');
    if (isDocument) {
      return _use(
        LocalMangaArchive.maxImageBytes,
        (use) => compute(_documentPage, (use, null)),
      );
    }
    final file = File(storageFilePath(path));
    if (await file.length() > LocalMangaArchive.maxImageBytes) {
      throw const FormatException('图片过大');
    }
    return file.readAsBytes();
  }
}

class _DocumentWork {
  _DocumentWork(this.item, this.chapters, this.modified);
  final MediaItem item;
  final List<Chapter> chapters;
  final int modified;
  _ScannedSeries get summary => _ScannedSeries(
    item: item,
    modifiedAt: DateTime.fromMillisecondsSinceEpoch(modified),
  );
}

/// Only opaque identifiers enter history and covers. File locations and grants
/// live on this device; restored book data cannot authorize an arbitrary path.
class _MangaDocuments {
  _MangaDocuments(this.source);
  final LocalMangaSource source;
  Preferences? get prefs => source.preferences;
  String? get tree => prefs?.get<String>(_treeKey);
  String get rootLabel =>
      prefs?.get<String>('localManga.treeLabel') ?? '所选漫画目录';
  Map<dynamic, dynamic> get _links =>
      prefs?.get<Map<dynamic, dynamic>>(_filesKey) ?? const {};
  Map<String, String> get titles => {
    for (final e in _links.entries) e.key as String: e.value['title'] as String,
  };
  bool handles(String value) =>
      value.startsWith('file:') || value.startsWith('tree:');
  final _known = <String, _ComicFile>{};
  final _series = <String, _ComicFile>{};
  final _chapters = <String, _ComicFile>{};

  Future<_ComicFile> localFile(String path, {String? root}) async {
    if (!p.isAbsolute(path)) throw const FormatException('请选择本地文件');
    final file = File(storageFilePath(path));
    if (await FileSystemEntity.type(file.path, followLinks: false) !=
        FileSystemEntityType.file) {
      throw const FormatException('文件已移动或无法访问');
    }
    final canonical = await LocalMangaSource._canonicalFile(file);
    if (root != null && !LocalMangaSource._isWithinCanonical(root, canonical)) {
      throw const FormatException('文件不在漫画目录中');
    }
    final stat = await file.stat();
    return _ComicFile(
      canonical,
      p.basename(canonical),
      stat.modified.millisecondsSinceEpoch,
    );
  }

  Future<_ComicFile> _stat(String path) async {
    if (!_isDocumentGrant(path)) return localFile(path);
    final row = (await _comicChannel.invokeMapMethod<String, Object?>(
      'localComicStat',
      {'uri': path},
    ))!;
    return _ComicFile.document(row);
  }

  Future<List<_ComicFile>> _children(String uri) async {
    final rows = await _comicChannel.invokeListMethod<Map<Object?, Object?>>(
      'localComicChildren',
      {'uri': uri},
    );
    if (rows == null || rows.length > source.maxFolderEntriesLimit) {
      throw const FormatException('无法读取漫画目录或条目过多');
    }
    return [
      for (final row in rows)
        if (LocalMangaSource._isSafeSegment(row['name'] as String) &&
            !(row['name'] as String).startsWith('.'))
          _ComicFile.document(row),
    ]..sort((a, b) => naturalCompare(a.name, b.name));
  }

  Future<void> _release(String path) async {
    if (_isDocumentGrant(path)) {
      await _comicChannel.invokeMethod<void>('localComicRelease', {
        'uri': path,
      });
    }
  }

  Future<void> setTree(String? uri) async {
    final old = tree;
    if (uri == null) {
      await prefs!.remove(_treeKey);
      await prefs!.remove('localManga.treeLabel');
    } else {
      try {
        final root = await _stat(uri);
        if (!root.directory) throw const FormatException('请选择漫画目录');
        await prefs!.set('localManga.treeLabel', root.name);
        await prefs!.set(_treeKey, uri);
      } catch (_) {
        if (uri != old) await _release(uri);
        rethrow;
      }
    }
    _series.clear();
    _chapters.clear();
    _known.clear();
    if (old != null && old != uri) await _release(old);
  }

  Future<List<MediaItem>> link(List<String> paths) async {
    final next = Map<String, dynamic>.from(_links);
    final result = <MediaItem>[];
    final selected = paths.toSet();
    final existing = next.values.map((v) => v['path']).toSet();
    try {
      for (final path in selected) {
        final file = await _stat(path);
        final work = await single(file);
        next[file.id] = {'path': file.path, 'title': file.title};
        result.add(work.item);
      }
      await prefs!.set(_filesKey, next);
      return result;
    } catch (_) {
      for (final path in selected.where((path) => !existing.contains(path))) {
        await _release(path);
      }
      rethrow;
    }
  }

  Future<void> unlink(String id) => unlinkMany([id]);

  Future<void> unlinkMany(Iterable<String> ids) async {
    final next = Map<String, dynamic>.from(_links);
    final released = <String>[];
    for (final id in ids) {
      final old = next.remove(id);
      if (old == null) continue;
      released.add(old['path'] as String);
      _known.remove(id);
      _chapters.remove('$id/$id');
    }
    if (released.isEmpty) return;
    await prefs!.set(_filesKey, next);
    for (final path in released) {
      await _release(path);
    }
  }

  String _page(_ComicFile file, String entry) {
    _known[file.id] = file;
    return LocalArchiveImageUri(
      archivePath: '$_referencePrefix${file.id}',
      entryName: entry,
      modifiedMs: file.modified,
    ).encode();
  }

  Future<String> _cover(_ComicFile file) async {
    if (file.image) return _page(file, file.name);
    final entries = await file.entries();
    if (entries.isEmpty) throw const FormatException('压缩包内没有图片');
    return _page(file, entries.first.rawName);
  }

  Chapter _chapter(String id, _ComicFile file) {
    final key = '$id/${file.id}';
    _chapters[key] = file;
    return Chapter(
      sourceId: localMangaSourceId,
      remoteId: key,
      url: 'local-chapter:$key',
      title: file.title,
      number: Chapter.parseNumber(file.title),
      releaseDate: DateTime.fromMillisecondsSinceEpoch(file.modified),
    );
  }

  Future<_DocumentWork> single(_ComicFile file) async {
    if (file.directory || !(file.archive || file.image)) {
      throw const FormatException('请选择 CBZ、ZIP 或图片');
    }
    final cover = await _cover(file);
    return _DocumentWork(
      MediaItem(
        sourceId: localMangaSourceId,
        remoteId: file.id,
        type: MediaType.manga,
        title: file.title,
        url: 'local-series:${file.id}',
        coverUrl: cover,
      ),
      [_chapter(file.id, file)],
      file.modified,
    );
  }

  Future<List<_ScannedSeries>> scanLinks() async {
    final results = <_ScannedSeries>[];
    for (final id in _links.keys.cast<String>()) {
      try {
        results.add((await resolve(id)).summary);
      } on Exception {
        // Links stay removable even when a removable drive or grant is gone.
        _known.remove(id);
      }
    }
    return results;
  }

  Future<List<_ComicFile>> _folderImages(_ComicFile folder) async {
    var visited = 0;
    final files = <_ComicFile>[];
    Future<void> collect(_ComicFile dir, int depth) async {
      if (depth > source.maxChapterDepthLimit) {
        throw const FormatException('图片目录层级过深');
      }
      for (final child in await _children(dir.path)) {
        if (++visited > source.maxFolderEntriesLimit) {
          throw const FormatException('图片目录条目过多');
        }
        if (child.directory) {
          await collect(child, depth + 1);
        } else if (child.image) {
          if (files.length >= source.maxPagesLimit) {
            throw const FormatException('图片页数过多');
          }
          files.add(child);
        }
      }
    }

    await collect(folder, 0);
    return files;
  }

  Future<_DocumentWork> _work(_ComicFile folder) async {
    final key = 'tree:${_id(folder.path)}';
    _series[key] = folder;
    final chapters = <Chapter>[];
    String? cover;
    var modified = folder.modified;
    final children = await _children(folder.path);
    for (final entry in children) {
      if (entry.modified > modified) modified = entry.modified;
      if (entry.image && entry.title.toLowerCase() == 'cover') {
        cover = _page(entry, entry.name);
      }
      if (entry.directory || entry.archive) chapters.add(_chapter(key, entry));
    }
    if (chapters.isEmpty && children.any((e) => e.image)) {
      chapters.add(_chapter(key, folder));
    }
    for (final chapter in chapters) {
      if (cover != null) break;
      final file = _chapters[chapter.remoteId]!;
      try {
        final first = file.directory
            ? (await _folderImages(file)).firstOrNull
            : file;
        if (first != null) cover = await _cover(first);
      } on Exception {
        continue;
      }
    }
    return _DocumentWork(
      MediaItem(
        sourceId: localMangaSourceId,
        remoteId: key,
        type: MediaType.manga,
        title: folder.name,
        url: 'local-series:$key',
        coverUrl: cover,
      ),
      chapters,
      modified,
    );
  }

  Future<List<_ScannedSeries>> scanTree() async {
    final root = tree!;
    final result = <_ScannedSeries>[];
    final entries = await _children(root);
    final linkedFiles = {for (final id in _links.keys) ?_known[id]?.physical};
    for (final file in entries) {
      if (root != tree) break;
      if (!file.directory && (!file.archive || _links.containsKey(file.id))) {
        continue;
      }
      try {
        final work = file.directory ? await _work(file) : await single(file);
        if (!linkedFiles.contains(file.physical)) result.add(work.summary);
      } on Exception {
        continue;
      }
    }
    if (entries.any((e) => e.image) &&
        !entries.any((e) => e.archive || e.directory)) {
      result.add((await _work(await _stat(root))).summary);
    }
    return result;
  }

  Future<_DocumentWork> resolve(String id) async {
    final linked = _links[id];
    if (linked != null) {
      final file = await _stat(linked['path'] as String);
      if (file.id != id) throw const FormatException('文件位置已改变，请重新选择');
      if (file.directory) throw const FormatException('请选择漫画文件');
      return single(file);
    }
    if (tree != null) {
      if (_series[id] case final folder?) return _work(folder);
      if (_known[id] case final file?) return single(file);
      await scanTree();
      if (_series[id] case final folder?) return _work(folder);
      if (_known[id] case final file?) return single(file);
    } else {
      final root = await source._openRoot();
      if (root != null) {
        final known = _known[id];
        if (known != null && !known.isDocument) {
          final current = await localFile(known.path, root: root.canonical);
          if (current.id == id) return single(current);
        }
        await for (final entry in root.directory.list(followLinks: false)) {
          if (entry is! File ||
              !LocalMangaArchive.isSupportedArchive(entry.path)) {
            continue;
          }
          final file = await localFile(entry.path, root: root.canonical);
          if (file.id == id) return single(file);
        }
      }
    }
    throw const FormatException('漫画文件已移动或未授权，请重新选择');
  }

  Future<ChapterContent> content(Chapter chapter) async {
    final id = chapter.remoteId.split('/').first;
    if (!_chapters.containsKey(chapter.remoteId)) {
      final work = await resolve(id);
      if (!work.chapters.any((c) => c.remoteId == chapter.remoteId)) {
        throw const FormatException('章节已移动，请刷新目录');
      }
    }
    final file = _chapters[chapter.remoteId]!;
    await _checkFile(file);
    if (file.directory) {
      return ChapterContent(
        images: [
          for (final image in await _folderImages(file))
            if (image.title.toLowerCase() != 'cover') _page(image, image.name),
        ],
      );
    }
    if (file.image) return ChapterContent(images: [_page(file, file.name)]);
    return ChapterContent(
      images: [
        for (final entry in await file.entries()) _page(file, entry.rawName),
      ],
    );
  }

  Future<Uint8List> readPage(LocalArchiveImageUri uri) async {
    final id = uri.archivePath.substring(_referencePrefix.length);
    if (!_known.containsKey(id)) {
      if (_links.containsKey(id) || tree == null) {
        await resolve(id);
      } else {
        await scanTree();
      }
    }
    final file = _known[id];
    if (file == null) throw const FormatException('漫画文件不可用，请重新选择');
    await _checkFile(file);
    return file.read(uri.entryName);
  }

  Future<void> _checkFile(_ComicFile file) async {
    final id = file.id;
    if (!file.isDocument) {
      final root = _links.containsKey(id) ? null : await source._openRoot();
      if (root == null && !_links.containsKey(id)) {
        throw const FormatException('漫画目录不可用');
      }
      final current = await localFile(file.path, root: root?.canonical);
      if (current.id != id) throw const FormatException('文件已移动');
    }
  }
}
