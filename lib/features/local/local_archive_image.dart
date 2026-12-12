import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';

import '../../core/storage/storage_paths.dart';
import 'local_manga_source.dart';

/// Local file image provider whose cache key includes file modification time
/// and byte length so replacing `cover.jpg` updates immediately after refresh.
class LocalFileImage extends ImageProvider<LocalFileImageKey> {
  const LocalFileImage(
    this.filePath, {
    this.scale = 1.0,
    this.maxBytes = LocalMangaArchive.maxImageBytes,
  });

  final String filePath;
  final double scale;
  final int maxBytes;

  @override
  Future<LocalFileImageKey> obtainKey(ImageConfiguration configuration) async {
    final identity = storagePathIdentity(filePath);
    final file = File(storageFilePath(identity));
    final stat = await file.stat();
    return LocalFileImageKey(
      path: identity,
      modifiedMs: stat.modified.millisecondsSinceEpoch,
      size: stat.size,
      scale: scale,
    );
  }

  @override
  ImageStreamCompleter loadImage(
    LocalFileImageKey key,
    ImageDecoderCallback decode,
  ) => MultiFrameImageStreamCompleter(codec: _load(key, decode), scale: scale);

  Future<ui.Codec> _load(
    LocalFileImageKey key,
    ImageDecoderCallback decode,
  ) async {
    try {
      final path = storageFilePath(key.path);
      final type = await FileSystemEntity.type(path, followLinks: false);
      if (type != FileSystemEntityType.file) {
        throw const FileSystemException('本地图片不存在或为符号链接');
      }
      final file = File(path);
      final length = await file.length();
      if (length <= 0 || length > maxBytes) {
        throw const FormatException('本地图片为空或超过大小限制');
      }
      final buffer = await ui.ImmutableBuffer.fromFilePath(path);
      return await decode(buffer);
    } catch (_) {
      PaintingBinding.instance.imageCache.evict(key);
      rethrow;
    }
  }
}

class LocalFileImageKey {
  const LocalFileImageKey({
    required this.path,
    required this.modifiedMs,
    required this.size,
    required this.scale,
  });

  final String path;
  final int modifiedMs;
  final int size;
  final double scale;

  @override
  bool operator ==(Object other) =>
      other is LocalFileImageKey &&
      other.path == path &&
      other.modifiedMs == modifiedMs &&
      other.size == size &&
      other.scale == scale;

  @override
  int get hashCode => Object.hash(path, modifiedMs, size, scale);
}

/// Streams a single image page from a verified local ZIP/CBZ archive on demand.
class LocalArchiveImage extends ImageProvider<LocalArchiveImage> {
  const LocalArchiveImage(
    this.uri, {
    required this.source,
    this.scale = 1.0,
  });

  final LocalArchiveImageUri uri;
  final LocalMangaSource source;
  final double scale;

  @override
  Future<LocalArchiveImage> obtainKey(ImageConfiguration configuration) =>
      SynchronousFuture<LocalArchiveImage>(this);

  @override
  ImageStreamCompleter loadImage(
    LocalArchiveImage key,
    ImageDecoderCallback decode,
  ) => MultiFrameImageStreamCompleter(codec: _load(decode), scale: scale);

  Future<ui.Codec> _load(ImageDecoderCallback decode) async {
    try {
      final bytes = await source.readArchiveImage(uri);
      final buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
      return await decode(buffer);
    } catch (_) {
      PaintingBinding.instance.imageCache.evict(this);
      rethrow;
    }
  }

  @override
  bool operator ==(Object other) =>
      other is LocalArchiveImage &&
      other.uri == uri &&
      identical(other.source, source) &&
      other.scale == scale;

  @override
  int get hashCode => Object.hash(uri, identityHashCode(source), scale);
}
