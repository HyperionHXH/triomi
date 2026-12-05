import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:path/path.dart' as p;

/// AVPlayer consumes HTTP HLS, not an ordinary file:// media playlist.
/// Serve only the downloaded playlist and its validated local siblings.
class OfflineHlsServer {
  OfflineHlsServer._(this._server, this._token, this._playlist, this._files);

  final HttpServer _server;
  final String _token;
  final List<int> _playlist;
  final Map<String, File> _files;
  bool _closed = false;

  Uri get url => Uri.parse('http://127.0.0.1:${_server.port}/$_token/video.m3u8');

  static final _part = RegExp(r'^part-[0-9a-f]{64}\.(ts|m4s|mp4|aac|m4v|mov|mkv|webm|flv)$');
  static final _map = RegExp(r'^#EXT-X-MAP:URI="([^"]+)"$');
  static final _range = RegExp(r'^bytes=(\d*)-(\d*)$');
  static const _tags = {
    '#EXTM3U', '#EXTINF', '#EXT-X-VERSION', '#EXT-X-TARGETDURATION',
    '#EXT-X-MEDIA-SEQUENCE', '#EXT-X-DISCONTINUITY-SEQUENCE',
    '#EXT-X-DISCONTINUITY', '#EXT-X-ENDLIST', '#EXT-X-PLAYLIST-TYPE',
    '#EXT-X-INDEPENDENT-SEGMENTS', '#EXT-X-PROGRAM-DATE-TIME', '#EXT-X-GAP',
  };

  static Future<OfflineHlsServer> start(String path) async {
    const invalid = FormatException('离线视频清单或分片不完整，请重新下载');
    final playlist = File(path);
    final root = await playlist.parent.resolveSymbolicLinks();
    if (await FileSystemEntity.type(path, followLinks: false) !=
            FileSystemEntityType.file ||
        await playlist.length() > 4 * 1024 * 1024) {
      throw invalid;
    }
    final lines = const LineSplitter().convert(await playlist.readAsString());
    if (lines.isEmpty || lines.first.trim() != '#EXTM3U') throw invalid;
    final files = <String, File>{};
    final local = StringBuffer();
    var segments = 0;
    var complete = false;
    Future<void> add(String name) async {
      if (!_part.hasMatch(name)) throw invalid;
      if (files.containsKey(name)) return;
      final file = File(p.join(root, name));
      if (await FileSystemEntity.type(file.path, followLinks: false) !=
              FileSystemEntityType.file || await file.length() == 0) {
        throw invalid;
      }
      files[name] = file;
    }
    for (final raw in lines) {
      final line = raw.trim();
      if (line.isEmpty) continue;
      if (line.startsWith('#EXT-X-MAP:')) {
        final name = _map.firstMatch(line)?.group(1);
        if (name == null) throw invalid;
        await add(name);
      } else if (!line.startsWith('#')) {
        await add(line);
        segments++;
      } else {
        final tag = line.split(':').first;
        if (!_tags.contains(tag)) {
          // The downloader flattens ranges and rejects encrypted/multivariant
          // packages. Do not let an old or altered local manifest fetch them.
          if (const {'#EXT-X-KEY', '#EXT-X-SESSION-KEY', '#EXT-X-STREAM-INF',
            '#EXT-X-MEDIA', '#EXT-X-BYTERANGE', '#EXT-X-I-FRAME-STREAM-INF'}.contains(tag)) {
            throw invalid;
          }
          continue;
        }
        if (tag == '#EXT-X-ENDLIST') complete = true;
      }
      local.writeln(line);
    }
    if (segments == 0 || !complete) throw invalid;
    final random = Random.secure();
    final token = base64UrlEncode(List.generate(24, (_) => random.nextInt(256)));
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    final session = OfflineHlsServer._(server, token, utf8.encode(local.toString()), files);
    server.listen((request) => unawaited(session._serve(request)));
    return session;
  }

  Future<void> close() async {
    _closed = true;
    await _server.close(force: true);
  }

  Future<void> _serve(HttpRequest request) async {
    final response = request.response;
    try {
      final parts = request.uri.pathSegments;
      if (_closed || (request.method != 'GET' && request.method != 'HEAD') ||
          request.uri.hasQuery || parts.length != 2 || parts.first != _token) {
        response.statusCode = HttpStatus.notFound;
        return;
      }
      final name = parts.last;
      final playlist = name == 'video.m3u8';
      final file = _files[name];
      if (!playlist && (file == null ||
          await FileSystemEntity.type(file.path, followLinks: false) != FileSystemEntityType.file)) {
        response.statusCode = HttpStatus.notFound;
        return;
      }
      final size = playlist ? _playlist.length : await file!.length();
      var start = 0;
      var end = size;
      final range = request.headers.value(HttpHeaders.rangeHeader);
      if (range != null) {
        final match = _range.firstMatch(range);
        final first = int.tryParse(match?[1] ?? '');
        final last = int.tryParse(match?[2] ?? '');
        if (first != null) {
          start = first;
          if (last != null && last < size) end = last + 1;
        } else if (last != null) {
          start = max(0, size - last);
        }
        if (match == null || (first == null && last == null) || start >= end) {
          response.statusCode = HttpStatus.requestedRangeNotSatisfiable;
          response.headers.set(HttpHeaders.contentRangeHeader, 'bytes */$size');
          return;
        }
        response.statusCode = HttpStatus.partialContent;
        response.headers.set(HttpHeaders.contentRangeHeader, 'bytes $start-${end - 1}/$size');
      }
      response.headers.set(HttpHeaders.acceptRangesHeader, 'bytes');
      response.headers.contentType = switch (p.extension(name)) {
        '.m3u8' => ContentType('application', 'vnd.apple.mpegurl'),
        '.ts' => ContentType('video', 'mp2t'),
        '.aac' => ContentType('audio', 'aac'),
        _ => ContentType('video', 'mp4'),
      };
      response.contentLength = end - start;
      if (request.method == 'GET') {
        if (playlist) {
          response.add(start == 0 && end == size ? _playlist : _playlist.sublist(start, end));
        } else {
          await response.addStream(file!.openRead(start, end));
        }
      }
    } on IOException {
      // AVPlayer can cancel an in-flight read during seek, switch, or dispose.
    } finally {
      try {
        await response.close();
      } on IOException {
        // Already disconnected.
      }
    }
  }
}
