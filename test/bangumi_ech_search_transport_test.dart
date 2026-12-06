import 'dart:async';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:triomi/core/source/bangumi_ech_adapter.dart';
import 'package:triomi/core/source/bangumi_route_policy.dart';

class _Fallback implements HttpClientAdapter {
  _Fallback(this.onFetch);

  final Future<ResponseBody> Function(
    RequestOptions options,
    Stream<Uint8List>? body,
    Future<void>? cancellation,
  )
  onFetch;
  int requests = 0;
  bool closed = false;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? body,
    Future<void>? cancellation,
  ) {
    requests++;
    return onFetch(options, body, cancellation);
  }

  @override
  void close({bool force = false}) => closed = true;
}

RequestOptions _search({String host = 'api.bgm.tv'}) => RequestOptions(
  path: host == 'api.bgm.tv'
      ? 'https://api.bgm.tv/v0/search/subjects?limit=24&offset=0'
      : 'https://next.bgm.tv/p1/search/subjects?limit=24&offset=0',
  method: 'POST',
  headers: const {
    'content-type': 'application/json',
    'user-agent': 'Triomi/0.1.0 (https://github.com/HyperionHXH/triomi)',
  },
);

void main() {
  test('official search POST is the only write allowed through ECH', () {
    const routes = BangumiRoutePolicy();
    for (final host in ['api.bgm.tv', 'next.bgm.tv']) {
      expect(
        routes.permitsEch(_search(host: host).uri, 'POST', const []),
        isTrue,
      );
      expect(
        routes.permitsEch(_search(host: host).uri, 'post', const ['accept']),
        isTrue,
      );
    }
    for (final uri in [
      'https://api.bgm.tv/v0/search/subjects/42',
      'https://api.bgm.tv/v0/subjects/42',
      'https://next.bgm.tv/p1/search/subjects/42',
      'https://next.bgm.tv/p1/subjects/42',
      'https://api.bgmapi.com/v0/search/subjects',
      'https://api.kazumi.fyi/p1/search/subjects',
      'https://api.bgm.tv/v0/search/subjects?limit=1&offset=0&type=2&x=1',
    ]) {
      expect(
        routes.permitsEch(Uri.parse(uri), 'POST', const []),
        isFalse,
        reason: uri,
      );
    }
    for (final header in [
      'Authorization',
      'Cookie',
      'Cookie2',
      'Proxy-Authorization',
      'X-AppId',
      'X-Signature',
    ]) {
      expect(
        routes.permitsEch(_search().uri, 'POST', [header]),
        isFalse,
        reason: header,
      );
    }
    expect(
      const BangumiRoutePolicy(mirrorEnabled: false)
          .permitsEch(_search().uri, 'POST', const []),
      isFalse,
    );
  });

  test('existing Next GET allowlist keeps its exact paths', () {
    const routes = BangumiRoutePolicy();
    for (final path in [
      '/p1/calendar',
      '/p1/trending/subjects',
      '/p1/subjects/42',
      '/p1/characters/42',
      '/p1/episodes/42',
      '/p1/episodes/42/comments',
    ]) {
      expect(
        routes.permitsEch(Uri.https('next.bgm.tv', path), 'GET', const []),
        isTrue,
        reason: path,
      );
    }
    for (final path in ['/p1/search/subjects', '/p1/users/me', '/p1']) {
      expect(
        routes.permitsEch(Uri.https('next.bgm.tv', path), 'GET', const []),
        isFalse,
        reason: path,
      );
    }
  });

  test(
    'a non-DIRECT proxy keeps the normal transport and untouched body',
    () async {
      final body = Uint8List.fromList([1, 2, 3, 4]);
      final fallback = _Fallback((options, requestStream, cancellation) async {
        expect(options.method, 'POST');
        expect(await requestStream!.expand((chunk) => chunk).toList(), body);
        expect(cancellation, isNull);
        return ResponseBody.fromString('{"data":[],"total":0}', 200);
      });
      var resolves = 0;
      final adapter = BangumiEchAdapter(
        fallback: fallback,
        policy: const BangumiRoutePolicy(),
        resolveProxy: (_) async {
          resolves++;
          return 'PROXY 127.0.0.1:7890; DIRECT';
        },
      );
      final response = await adapter.fetch(
        _search(),
        Stream<Uint8List>.value(body),
        null,
      );
      await response.stream.drain<void>();
      expect(fallback.requests, 1);
      expect(resolves, 1);
      adapter.close(force: true);
      expect(fallback.closed, isTrue);
    },
  );

  test('an explicit app proxy bypasses search ECH and route probing', () async {
    final body = Uint8List.fromList([5, 6]);
    final fallback = _Fallback((options, requestStream, cancellation) async {
      expect(await requestStream!.expand((chunk) => chunk).toList(), body);
      return ResponseBody.fromString('{"data":[],"total":0}', 200);
    });
    var resolves = 0;
    final adapter = BangumiEchAdapter(
      fallback: fallback,
      policy: const BangumiRoutePolicy(),
      explicitProxy: 'http://127.0.0.1:7890',
      resolveProxy: (_) async {
        resolves++;
        return 'DIRECT';
      },
    );
    final response = await adapter.fetch(
      _search(host: 'next.bgm.tv'),
      Stream<Uint8List>.value(body),
      null,
    );
    await response.stream.drain<void>();
    expect(fallback.requests, 1);
    expect(resolves, 0);
    adapter.close(force: true);
  });

  test(
    'search bodies are buffered only within a bounded direct upload',
    () async {
      final fallback = _Fallback(
        (_, _, _) async => ResponseBody.fromString('{"data":[]}', 200),
      );
      final adapter = BangumiEchAdapter(
        fallback: fallback,
        policy: const BangumiRoutePolicy(),
        resolveProxy: (_) async => 'DIRECT',
      );
      final oversized = Stream<Uint8List>.fromIterable([
        Uint8List(128 * 1024),
        Uint8List(128 * 1024),
        Uint8List(1),
      ]);
      await expectLater(
        adapter.fetch(_search(), oversized, null),
        throwsA(
          isA<DioException>().having(
            (error) => error.message,
            'message',
            contains('256 KiB'),
          ),
        ),
      );
      expect(fallback.requests, 0);
      adapter.close(force: true);
    },
  );

  test(
    'cancelling a direct search body read releases its stream promptly',
    () async {
      final source = StreamController<Uint8List>();
      final cancel = Completer<void>();
      var cancelled = false;
      source.onCancel = () {
        cancelled = true;
      };
      final fallback = _Fallback(
        (_, _, _) async => ResponseBody.fromString('{"data":[]}', 200),
      );
      final adapter = BangumiEchAdapter(
        fallback: fallback,
        policy: const BangumiRoutePolicy(),
        resolveProxy: (_) async => 'DIRECT',
      );
      final request = adapter.fetch(_search(), source.stream, cancel.future);
      while (!source.hasListener) {
        await Future<void>.delayed(Duration.zero);
      }
      source.add(Uint8List.fromList([1, 2, 3]));
      cancel.complete();
      await expectLater(
        request,
        throwsA(
          isA<DioException>().having(
            (error) => error.type,
            'type',
            DioExceptionType.cancel,
          ),
        ),
      );
      await source.close();
      expect(cancelled, isTrue);
      expect(fallback.requests, 0);
      adapter.close(force: true);
    },
  );
}
