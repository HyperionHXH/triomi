import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:triomi/features/player/data/offline_hls_server.dart';

void main() {
  late Directory root;
  late File playlist;
  final segment = 'part-${'a' * 64}.ts';
  final init = 'part-${'b' * 64}.mp4';

  setUp(() async {
    root = await Directory.systemTemp.createTemp('triomi-offline-hls-');
    playlist = File('${root.path}/video.m3u8');
    await File('${root.path}/$segment').writeAsBytes([10, 20, 30, 40]);
    await File('${root.path}/$init').writeAsBytes([1, 2]);
  });
  tearDown(() => root.delete(recursive: true));

  String manifest(String uri) => '#EXTM3U\n#EXT-X-TARGETDURATION:4\n'
      '#EXT-X-MAP:URI="$init"\n#EXTINF:4,\n$uri\n#EXT-X-ENDLIST\n';

  test('only this local playlist and its segments are streamed with HTTP ranges', () async {
    await playlist.writeAsString(manifest(segment));
    final server = await OfflineHlsServer.start(playlist.path);
    addTearDown(server.close);
    final client = HttpClient();
    addTearDown(() => client.close(force: true));
    Future<HttpClientResponse> fetch(Uri uri, {String? range}) async {
      final request = await client.getUrl(uri);
      if (range != null) request.headers.set('Range', range);
      return request.close();
    }
    final index = await fetch(server.url);
    expect(index.headers.contentType?.mimeType, 'application/vnd.apple.mpegurl');
    expect(String.fromCharCodes(await index.expand((bytes) => bytes).toList()), manifest(segment));
    final part = await fetch(server.url.resolve(segment), range: 'bytes=1-2');
    expect(part.statusCode, 206);
    expect(part.headers.value('content-range'), 'bytes 1-2/4');
    expect(await part.expand((bytes) => bytes).toList(), [20, 30]);
    final suffix = await fetch(server.url.resolve(init), range: 'bytes=-1');
    expect(suffix.statusCode, 206);
    expect(await suffix.expand((bytes) => bytes).toList(), [2]);
    for (final (uri, range, status) in [
      (server.url.resolve(segment), 'bytes=4-', 416),
      (server.url.resolve('/wrong/$segment'), null, 404),
      (server.url.resolve('$segment.json'), null, 404),
    ]) {
      final response = await fetch(uri, range: range);
      expect(response.statusCode, status);
      await response.drain<void>();
    }
  });

  test('missing, traversing and remote references are rejected before playback', () async {
    for (final uri in ['https://example.invalid/$segment', '../$segment',
      'part-${'c' * 64}.ts']) {
      await playlist.writeAsString(manifest(uri));
      await expectLater(OfflineHlsServer.start(playlist.path), throwsFormatException);
    }
    await playlist.writeAsString(manifest(segment).replaceFirst('#EXTINF:4,',
      '#EXT-X-KEY:METHOD=AES-128,URI="https://example.invalid/key"\n#EXTINF:4,'));
    await expectLater(OfflineHlsServer.start(playlist.path), throwsFormatException);
  });
}
