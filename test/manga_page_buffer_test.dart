import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:triomi/core/models/source_exception.dart';
import 'package:triomi/core/source/http_client.dart';
import 'package:triomi/features/reader/manga_page_buffer.dart';

import 'fixtures/fake_http_client.dart';

void main() {
  const source = 'manga-source';
  const first = 'https://example.test/1.png';
  const second = 'https://example.test/2.png';
  const third = 'https://example.test/3.png';
  const ok = SourceResponse(statusCode: 200, body: '', bodyBytes: [1, 2]);

  test(
    'turning to a page already being prefetched shares its transfer',
    () async {
      final started = Completer<void>();
      final response = Completer<SourceResponse>();
      final http = FakeHttpClient((_) {
        started.complete();
        return response.future;
      });
      final buffer = MangaPageBuffer();
      final preload = buffer.preload(
        http,
        source,
        first,
        SourceRequestCancellation(),
      );
      await started.future;
      final visible = buffer.load(http, source, first);
      response.complete(ok);
      expect(await visible, [1, 2]);
      expect(await preload, isTrue);
      expect(http.requests.map((request) => request.url), [first]);
    },
  );

  test(
    'a prefetched image is reused only with its own request headers',
    () async {
      const original = {'Referer': 'https://example.test/first'};
      const changed = {'Referer': 'https://example.test/second'};
      final http = FakeHttpClient((_) async => ok)
        ..bytesHandler = (_) => [3, 4];
      final buffer = MangaPageBuffer();
      expect(
        await buffer.preload(
          http,
          source,
          first,
          SourceRequestCancellation(),
          headers: original,
        ),
        isTrue,
      );
      expect(await buffer.load(http, source, first, headers: changed), [3, 4]);
      expect(await buffer.load(http, source, first, headers: original), [1, 2]);
      expect(http.requests.map((request) => request.headers), [
        original,
        changed,
      ]);
    },
  );

  test(
    'a foreground read recovers after its shared prefetch is cancelled',
    () async {
      final started = Completer<void>();
      final owner = SourceRequestCancellation();
      final http = FakeHttpClient((_) async {
        started.complete();
        throw await owner.token.whenCancel;
      })..bytesHandler = (_) => [3, 4];
      final buffer = MangaPageBuffer();
      final prefetch = expectLater(
        buffer.preload(http, source, first, owner),
        throwsA(anything),
      );
      await started.future;
      final visible = buffer.load(http, source, first);
      owner.cancel();
      await prefetch;
      expect(await visible, [3, 4]);
      expect(http.requests.map((request) => request.url), [first, first]);
    },
  );

  test(
    '429 stops later speculative reads without blocking a buffered page',
    () async {
      final http = FakeHttpClient(
        (request) async => request.url == second
            ? const SourceResponse(
                statusCode: 429,
                body: '',
                headers: {'retry-after': '60'},
              )
            : ok,
      );
      final buffer = MangaPageBuffer();
      final owner = SourceRequestCancellation();
      expect(await buffer.preload(http, source, first, owner), isTrue);
      final limited = isA<SourceException>().having(
        (e) => e.statusCode,
        'status',
        429,
      );
      await expectLater(
        buffer.preload(http, source, second, owner),
        throwsA(limited),
      );
      expect(await buffer.load(http, source, first), [1, 2]);
      await expectLater(
        buffer.preload(http, source, third, owner),
        throwsA(limited),
      );
      await expectLater(buffer.load(http, source, third), throwsA(limited));
      expect(http.requests.map((request) => request.url), [first, second]);
    },
  );
}
