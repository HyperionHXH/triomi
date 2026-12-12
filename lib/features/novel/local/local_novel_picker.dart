import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';

/// A novel file chosen or dropped for local import.
///
/// [path] is a readable local filesystem path. On Android and iOS it points at
/// an app-private cache copy created by the picker; on Windows it is the
/// original Unicode path (never copied).
class PickedLocalNovel {
  const PickedLocalNovel(this.path, this.name, {this.error});

  final String path;
  final String name;
  final String? error;
}

const MethodChannel _platform = MethodChannel('triomi/platform');
const MethodChannel _drops = MethodChannel('triomi/local-novel-drops');

final StreamController<List<PickedLocalNovel>> _dropController =
    StreamController<List<PickedLocalNovel>>.broadcast();
bool _dropHandlerInstalled = false;

List<PickedLocalNovel> _parsePicked(Object? raw) {
  if (raw is! List) return const <PickedLocalNovel>[];
  final result = <PickedLocalNovel>[];
  for (final entry in raw) {
    if (entry is! Map) continue;
    final path = entry['path'];
    final name = entry['name'];
    final error = entry['error'];
    if (path is String &&
        name is String &&
        path.isNotEmpty &&
        name.isNotEmpty) {
      result.add(PickedLocalNovel(path, name));
    } else if (name is String && error is String && name.isNotEmpty) {
      result.add(PickedLocalNovel('', name, error: error));
    }
  }
  return result;
}

void _ensureDropHandler() {
  if (_dropHandlerInstalled) return;
  _dropHandlerInstalled = true;
  _drops.setMethodCallHandler((call) async {
    if (call.method != 'localNovelDropped') return;
    final novels = _parsePicked(call.arguments);
    if (novels.isNotEmpty) _dropController.add(novels);
  });
}

/// Native file-drop events while the active novel shelf has drops enabled.
/// Emits supported novels only; empty selections never reach this stream.
Stream<List<PickedLocalNovel>> get localNovelDrops {
  _ensureDropHandler();
  return _dropController.stream;
}

/// Opens the platform picker for TXT and EPUB files.
///
/// Returns an empty list when the user cancels or the platform has no picker.
Future<List<PickedLocalNovel>> pickLocalNovels() async {
  try {
    return _parsePicked(
      await _platform.invokeMethod<Object?>('pickLocalNovels'),
    );
  } on MissingPluginException {
    return const <PickedLocalNovel>[];
  }
}

/// Removes the app-private cache copies created by the Android or iOS picker.
///
/// A no-op off those platforms and for paths the picker did not create: the
/// native side deletes only files inside its `local-novel-input` cache root.
Future<void> deleteLocalNovelPickerCopies(List<PickedLocalNovel> novels) async {
  if (novels.isEmpty || (!Platform.isAndroid && !Platform.isIOS)) return;
  final paths = <String>[
    for (final novel in novels)
      if (novel.path.isNotEmpty) novel.path,
  ];
  if (paths.isEmpty) return;
  try {
    await _platform.invokeMethod<void>(
      'deleteLocalNovelPickerCopies',
      <String, Object?>{'paths': paths},
    );
  } on MissingPluginException {
    // No Android picker copies exist on this platform.
  } on PlatformException {
    // Cleanup of cache copies is best effort.
  }
}

/// Enables or disables native file drops for the active novel shelf.
///
/// Only Windows implements scoped drops; other platforms are unaffected.
Future<void> setLocalNovelDropEnabled(bool enabled) async {
  try {
    await _platform.invokeMethod<void>(
      'setLocalNovelDropEnabled',
      <String, Object?>{'enabled': enabled},
    );
  } on MissingPluginException {
    // Only Windows routes native file drops.
  } on PlatformException {
    // Drop support is optional; failure simply leaves drops disabled.
  }
}
