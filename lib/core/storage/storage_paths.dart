import 'dart:io';

import 'package:path/path.dart' as p;

/// Win32 extended-length paths preserve all 256-bit storage identities even
/// when the user profile/storage root plus chapter hierarchy exceeds MAX_PATH.
/// Only filesystem calls use this spelling; identity checks/URIs strip it.
String storageFilePath(String path) {
  if (!Platform.isWindows) return path;
  path = storagePathIdentity(path);
  final absolute = p.windows.normalize(p.windows.absolute(path));
  return absolute.startsWith(r'\\')
      ? '${r'\\?\UNC\'}${absolute.substring(2)}'
      : '${r'\\?\'}$absolute';
}

/// Canonical comparison and file-URI spelling, independent of Win32 API prefix.
String storagePathIdentity(String path) {
  if (Platform.isWindows) {
    path = path.replaceAll('/', r'\');
    if (path.startsWith(r'\\?\UNC\')) {
      path = '${r'\\'}${path.substring(8)}';
    } else if (path.startsWith(r'\\?\')) {
      path = path.substring(4);
    }
  }
  return p.normalize(p.absolute(path));
}

/// How a recorded media path currently resolves on disk.
enum StoredMediaState {
  /// A non-empty regular file.
  readable,

  /// A directory, as published by manga and local-comic downloads.
  directory,

  /// An iOS Documents path whose container moved; repair needs the live root.
  relocatable,

  /// Nothing usable is recorded at the path.
  missing,

  /// The filesystem could not answer (e.g. removable storage is offline).
  unreachable,
}

/// Located entity plus the state that produced it.
typedef StoredMediaLocation = ({StoredMediaState state, String? path});

/// iOS installs and updates move the application container, so an absolute
/// Documents path recorded earlier still names the same relative entity.
final RegExp _iosDocumentsPattern = RegExp(
  r'^/(?:private/)?var/mobile/Containers/Data/Application/[0-9a-fA-F-]{36}/Documents/(.+)$',
);

/// Relative Documents suffix of a recorded iOS media path, or null when the
/// path is not container-relative or the suffix could escape Documents.
String? iosDocumentsSuffix(String path) {
  final suffix = _iosDocumentsPattern.firstMatch(path)?.group(1);
  if (suffix == null || suffix.isEmpty || suffix.contains('\\')) return null;
  // `p.posix.normalize` keeps leading `/` and `..` intact, so reject them.
  if (suffix.split('/').any((segment) => segment.isEmpty || segment == '.' || segment == '..')) {
    return null;
  }
  return p.posix.normalize(suffix) == suffix ? suffix : null;
}

Future<FileSystemEntityType> _entityType(String path) =>
    FileSystemEntity.type(storageFilePath(path), followLinks: false);

Future<bool> _isNonEmptyFile(String path) async =>
    await _entityType(path) == FileSystemEntityType.file &&
    await File(storageFilePath(path)).length() > 0;

StoredMediaLocation _classify(FileSystemEntityType type, String path) =>
    switch (type) {
      FileSystemEntityType.file => (state: StoredMediaState.readable, path: path),
      FileSystemEntityType.directory => (state: StoredMediaState.directory, path: path),
      _ => (state: StoredMediaState.missing, path: null),
    };

/// Locates a recorded media path, repairing moved iOS containers against the
/// current Documents root. Repair only follows a strictly relative suffix that
/// stays inside that root, and returns the resolved absolute path.
///
/// [containerPrefix] narrows which Documents subtree may be repaired, so video
/// playback cannot adopt a manga directory that merely shares the suffix.
Future<StoredMediaLocation> locateStoredMedia(
  String saved, {
  Future<Directory> Function()? iosDocuments,
  String? containerPrefix,
}) async {
  final suffix = iosDocumentsSuffix(saved);
  try {
    if (suffix == null) {
      final type = await _entityType(saved);
      if (type != FileSystemEntityType.file) return _classify(type, saved);
      return await _isNonEmptyFile(saved)
          ? (state: StoredMediaState.readable, path: saved)
          : (state: StoredMediaState.missing, path: null);
    }
    if (containerPrefix != null &&
        suffix != containerPrefix &&
        !suffix.startsWith('$containerPrefix/')) {
      return (state: StoredMediaState.missing, path: null);
    }
    final documents = iosDocuments;
    if (documents == null) {
      return (state: StoredMediaState.relocatable, path: null);
    }
    final root = await (await documents()).resolveSymbolicLinks();
    final candidate = p.joinAll([root, ...suffix.split('/')]);
    // Containment is decided before touching the candidate itself.
    if (!p.isWithin(root, candidate)) {
      return (state: StoredMediaState.missing, path: null);
    }
    final type = await _entityType(candidate);
    if (type == FileSystemEntityType.file) {
      return await _isNonEmptyFile(candidate) &&
              p.equals(await File(candidate).resolveSymbolicLinks(), candidate)
          ? (state: StoredMediaState.readable, path: candidate)
          : (state: StoredMediaState.missing, path: null);
    }
    if (type == FileSystemEntityType.directory) {
      return p.equals(await Directory(candidate).resolveSymbolicLinks(), candidate)
          ? (state: StoredMediaState.directory, path: candidate)
          : (state: StoredMediaState.missing, path: null);
    }
    return (state: StoredMediaState.missing, path: null);
  } on FileSystemException {
    return (state: StoredMediaState.unreachable, path: null);
  }
}
