import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'local_novel_library.dart';

class LocalNovelImage extends ImageProvider<LocalNovelImage> {
  const LocalNovelImage(this.book, this.entry);

  final LocalNovelBook book;
  final String entry;

  static LocalNovelImage forUrl(LocalNovelBook book, String url) {
    final uri = Uri.parse(url);
    if (uri.scheme != 'triomi-novel-image' || uri.hasAuthority) {
      throw const FormatException('插图地址不属于此书');
    }
    return LocalNovelImage(book, uri.path);
  }

  @override
  Future<LocalNovelImage> obtainKey(ImageConfiguration configuration) =>
      SynchronousFuture(this);

  @override
  ImageStreamCompleter loadImage(
    LocalNovelImage key,
    ImageDecoderCallback decode,
  ) => MultiFrameImageStreamCompleter(codec: key._load(decode), scale: 1);

  Future<ui.Codec> _load(ImageDecoderCallback decode) async => decode(
    await ui.ImmutableBuffer.fromUint8List(await book.readImage(entry)),
  );

  @override
  bool operator ==(Object other) =>
      other is LocalNovelImage &&
      other.book.file.path == book.file.path &&
      other.entry == entry;

  @override
  int get hashCode => Object.hash(book.file.path, entry);

  Future<void> show(BuildContext context) =>
      Navigator.of(context, rootNavigator: true).push<void>(
        MaterialPageRoute<void>(
          builder: (context) => Scaffold(
            backgroundColor: Colors.black,
            appBar: AppBar(
              backgroundColor: Colors.black,
              foregroundColor: Colors.white,
            ),
            body: InteractiveViewer(
              maxScale: 5,
              child: Center(
                child: Image(
                  image: this,
                  fit: BoxFit.contain,
                  errorBuilder: (context, error, stack) => const Text(
                    '插图加载失败',
                    style: TextStyle(color: Colors.white),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
}
