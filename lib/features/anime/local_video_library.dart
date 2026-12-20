import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../core/models/chapter.dart';
import '../../core/models/media_item.dart';
import '../../core/models/media_type.dart';
import '../../core/storage/preferences.dart';
import '../../core/storage/storage_paths.dart';
import '../local/local_comic_importer.dart' show naturalCompare;

const localVideoSourceId = 'local-video';
const _directoryKey = 'localVideo.directory';
const _platform = MethodChannel('triomi/platform');
const _limit = 20000;

final localVideoLibraryProvider = Provider<LocalVideoLibrary>(
  (ref) => LocalVideoLibrary(ref.watch(preferencesProvider)),
);

String _id(String value) => sha256.convert(utf8.encode(value)).toString();

bool isLocalVideoUri(String value) {
  final uri = Uri.tryParse(value);
  return uri != null &&
      (Platform.isIOS && const {'ios-video', 'file'}.contains(uri.scheme) ||
          Platform.isAndroid && uri.scheme == 'content' && uri.hasAuthority ||
          !Platform.isIOS && !Platform.isAndroid && uri.isScheme('file'));
}

class LocalVideoWork {
  const LocalVideoWork(this.item, this.chapters);

  final MediaItem item;
  final List<Chapter> chapters;
}

typedef _Node = ({String uri, String name, bool directory});

class LocalVideoLibrary {
  LocalVideoLibrary(this._preferences);

  final Preferences _preferences;

  _Node? get _root {
    final stored = _preferences.get<Map<Object?, Object?>>(_directoryKey);
    return stored == null ? null : _node(stored, directory: true);
  }

  String? get directoryName => _root?.name;
  String? get visibleDirectoryName =>
      directoryName ?? (Platform.isIOS ? 'local-videos' : null);

  static _Node _node(Map<Object?, Object?> row, {bool? directory}) => (
    uri: row['uri'] as String,
    name: row['name'] as String,
    directory: directory ?? row['directory'] == true,
  );

  Future<List<LocalVideoWork>?> selectDirectory() async {
    final _Node selected;
    if (Platform.isAndroid || Platform.isIOS) {
      final row = await _platform.invokeMapMethod<Object?, Object?>(
        'pickLocalVideoDirectory',
      );
      if (row == null) return null;
      selected = _node(row, directory: true);
    } else {
      final path = await _platform.invokeMethod<String>('pickDirectory');
      if (path == null) return null;
      final root = await Directory(storageFilePath(path))
          .resolveSymbolicLinks();
      final canonical = storagePathIdentity(root);
      final name = p.basename(canonical);
      selected = (
        uri: canonical,
        name: name.isEmpty ? path : name,
        directory: true,
      );
    }
    final previous = _root;
    final List<LocalVideoWork> works;
    try {
      works = await _scan(selected);
      await _preferences.set(_directoryKey, {
        'uri': selected.uri,
        'name': selected.name,
      });
    } catch (_) {
      if (previous?.uri != selected.uri) await _release(selected.uri);
      rethrow;
    }
    if (previous != null && previous.uri != selected.uri) {
      await _release(previous.uri);
    }
    return works;
  }

  Future<void> removeDirectory() async {
    final previous = _root;
    if (previous == null) return;
    await _preferences.remove(_directoryKey);
    await _release(previous.uri);
  }

  Future<void> _release(String uri) async {
    if (Platform.isAndroid || Platform.isIOS) {
      await _platform.invokeMethod<void>('localVideoRelease', {'uri': uri});
    }
  }

  Future<_Node?> _activeRoot() async {
    final selected = _root;
    if (selected != null || !Platform.isIOS) return selected;
    final documents = await getApplicationDocumentsDirectory();
    final directory = Directory(p.join(documents.path, 'local-videos'));
    if (await FileSystemEntity.type(directory.path, followLinks: false) ==
        FileSystemEntityType.link) {
      throw const FormatException('本地视频目录不能是符号链接');
    }
    await directory.create();
    return (uri: directory.path, name: 'local-videos', directory: true);
  }

  Future<List<LocalVideoWork>> scan() async {
    final root = await _activeRoot();
    return root == null ? const [] : _scan(root);
  }

  Future<LocalVideoWork?> find(String id) async {
    final root = await _activeRoot();
    if (root == null) return null;
    final works = await _scan(root, only: id);
    return works.singleOrNull;
  }

  Future<List<LocalVideoWork>> _scan(_Node root, {String? only}) async {
    final works = <LocalVideoWork>[];
    final pending = [(root, root.name, 0)];
    var remaining = _limit;
    while (pending.isNotEmpty) {
      final (folder, title, depth) = pending.removeLast();
      final files = <_Node>[];
      await for (final node in _children(folder)) {
        if (--remaining < 0) throw const FormatException('目录条目过多');
        if (node.name.startsWith('.')) continue;
        if (node.directory) {
          if (depth < 4) {
            pending.add((
              node,
              depth == 0 ? node.name : '$title / ${node.name}',
              depth + 1,
            ));
          }
        } else if (_supports(node.name)) {
          files.add(node);
        }
      }
      if (files.isEmpty) continue;
      final id = _id(folder.uri);
      if (only != null && id != only) continue;
      files.sort((a, b) => naturalCompare(a.name, b.name));
      final item = MediaItem(
        sourceId: localVideoSourceId,
        remoteId: id,
        type: MediaType.anime,
        title: title,
      );
      works.add(
        LocalVideoWork(item, [
          for (var i = 0; i < files.length; i++)
            Chapter(
              sourceId: localVideoSourceId,
              remoteId: _id(files[i].uri),
              title: p.basenameWithoutExtension(files[i].name),
              number: _episode(p.basenameWithoutExtension(files[i].name)),
              sortIndex: i,
              content: ChapterContent(
                playSources: [
                  PlaySource(name: '本地', url: _playbackUri(files[i].uri)),
                ],
              ),
            ),
        ]),
      );
      if (only != null) break;
    }
    works.sort((a, b) => naturalCompare(a.item.title, b.item.title));
    return works;
  }

  Stream<_Node> _children(_Node folder) async* {
    if (!p.isAbsolute(folder.uri)) {
      final rows = await _platform.invokeListMethod<Map<Object?, Object?>>(
        'localVideoChildren',
        {'uri': folder.uri},
      );
      if (rows == null) throw const FormatException('无法读取视频目录');
      for (final row in rows) {
        yield _node(row);
      }
      return;
    }
    await for (final entry in Directory(
      storageFilePath(folder.uri),
    ).list(followLinks: false)) {
      if (entry is! File && entry is! Directory) continue;
      final path = storagePathIdentity(entry.path);
      yield (uri: path, name: p.basename(path), directory: entry is Directory);
    }
  }

  static bool _supports(String name) {
    final extension = p.extension(name).toLowerCase();
    return const {'.mp4', '.m4v', '.mov'}.contains(extension) ||
        (!Platform.isIOS &&
            const {'.mkv', '.webm', '.avi', '.ts'}.contains(extension));
  }

  static String _playbackUri(String uri) => p.isAbsolute(uri)
      ? Uri.file(uri, windows: Platform.isWindows).toString()
      : uri;

  static final _episodeLabel = RegExp(
    r'第\s*(\d+(?:\.\d+)?)\s*[集话話]|(?:^|[^a-z0-9]|s\d+)(?:ep?\.?\s*|episode\s+)(\d+(?:\.\d+)?)(?![a-z0-9])',
    caseSensitive: false,
  );

  static double? _episode(String title) {
    final match = _episodeLabel.firstMatch(title);
    final number = double.tryParse(match?.group(1) ?? match?.group(2) ?? title);
    return number != null && number.isFinite && number >= 0 ? number : null;
  }
}
