import 'dart:io';
import 'dart:typed_data';

/// Read ISO BMFF video-track dimensions without loading media payloads.
Future<int?> readMp4VideoHeight(File file) async {
  final input = await file.open();
  try {
    final end = await input.length();
    var remaining = 4096;
    Future<({int start, int end, int type})?> box(int offset, int limit) async {
      if (limit - offset < 8 || remaining-- <= 0) return null;
      await input.setPosition(offset);
      final bytes = await input.read(8);
      if (bytes.length != 8) return null;
      final header = ByteData.sublistView(bytes);
      var size = header.getUint32(0);
      var start = offset + 8;
      if (size == 1) {
        if (limit - start < 8) return null;
        final extended = await input.read(8);
        if (extended.length != 8) return null;
        size = ByteData.sublistView(extended).getUint64(0);
        start += 8;
      } else if (size == 0) {
        size = limit - offset;
      }
      if (size < start - offset || size > limit - offset) return null;
      return (start: start, end: offset + size, type: header.getUint32(4));
    }

    Future<({int start, int end, int type})?> find(
      int start,
      int end,
      int type,
    ) async {
      while (start < end) {
        final child = await box(start, end);
        if (child == null || child.type == type) return child;
        start = child.end;
      }
      return null;
    }

    final movie = await find(0, end, 0x6d6f6f76); // moov
    if (movie == null) return null;
    var next = movie.start;
    while (next < movie.end) {
      final track = await find(next, movie.end, 0x7472616b); // trak
      if (track == null) return null;
      next = track.end;
      final media = await find(track.start, track.end, 0x6d646961); // mdia
      if (media == null) continue;
      final handler = await find(media.start, media.end, 0x68646c72); // hdlr
      if (handler == null || handler.end - handler.start < 12) continue;
      await input.setPosition(handler.start + 8);
      final type = await input.read(4);
      if (type.length != 4 ||
          ByteData.sublistView(type).getUint32(0) != 0x76696465) {
        continue; // vide
      }
      final header = await find(track.start, track.end, 0x746b6864); // tkhd
      if (header == null || header.end - header.start < 84) continue;
      await input.setPosition(header.start);
      final version = await input.readByte();
      final heightOffset = switch (version) {
        0 => 80,
        1 => 92,
        _ => -1,
      };
      if (heightOffset < 0 || header.end - header.start < heightOffset + 4) {
        continue;
      }
      await input.setPosition(header.start + heightOffset);
      final value = await input.read(4);
      if (value.length != 4) continue;
      final height = ByteData.sublistView(value).getUint32(0) >> 16;
      if (height > 0 && height <= 16384) return height;
    }
    return null;
  } finally {
    await input.close();
  }
}
