import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:triomi/core/models/media_type.dart';
import 'package:triomi/core/models/source_exception.dart';
import 'package:triomi/core/source/bangumi_ech_adapter.dart';
import 'package:triomi/core/source/bangumi_public_client.dart';
import 'package:triomi/core/source/bangumi_route_policy.dart';
import 'package:triomi/core/source/bangumi_source.dart';
import 'package:triomi/core/source/http_client.dart';
import 'package:triomi/core/source/rule_schema.dart';
import 'package:triomi/core/source/source_providers.dart';
import 'package:triomi/core/storage/preferences.dart';
import 'package:triomi/features/discover/anime_recommendations.dart';
import 'package:triomi/features/schedule/data/bangumi_schedule_client.dart';
import 'package:triomi/features/schedule/data/schedule_providers.dart';

import 'fixtures/fake_http_client.dart';
import 'fixtures/fake_preferences.dart';

class _Adapter implements HttpClientAdapter {
  int requests = 0;
  bool closed = false;
  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? body,
    Future<void>? cancellation,
  ) async {
    requests++;
    return ResponseBody.fromString('[]', 200);
  }

  @override
  void close({bool force = false}) => closed = true;
}

void main() {
  test(
    'unavailable v0 mirror falls back for matching without retrying denials',
    () async {
      final http = FakeHttpClient((request) async {
        final uri = Uri.parse(request.url);
        if (uri.path.endsWith('/99')) {
          return const SourceResponse(statusCode: 429, body: '');
        }
        if (uri.host == 'api.bgmapi.com') {
          return const SourceResponse(statusCode: 502, body: '');
        }
        return SourceResponse(
          statusCode: 200,
          body: uri.path.endsWith('/episodes')
              ? '{"data":[{"id":321,"sort":1}]}'
              : '{"id":42,"date":"2024-01-07"}',
        );
      });
      final client = BangumiPublicClient(http);
      expect((await client.subject('42'))['id'], 42);
      expect((await client.episodes('42')).single['id'], 321);
      await expectLater(client.subject('99'), throwsA(isA<Exception>()));
      expect(http.requests.map((r) => Uri.parse(r.url).host), [
        'api.bgmapi.com',
        'api.bgm.tv',
        'api.bgmapi.com',
        'api.bgm.tv',
        'api.bgmapi.com',
      ]);
      expect(
        Uri.parse(http.requests[3].url).query,
        Uri.parse(http.requests[2].url).query,
      );
    },
  );

  test(
    'mirror timeout reaches official Next search and cached Next subject',
    () async {
      final http = FakeHttpClient((request) async {
        final uri = Uri.parse(request.url);
        if (uri.host == 'api.bgmapi.com') {
          throw const SourceException(
            sourceId: 'bangumi-anime',
            type: SourceErrorType.timeout,
            message: '公开资料请求超时',
          );
        }
        if (uri.host == 'next.bgm.tv' && uri.path == '/p1/search/subjects') {
          return SourceResponse(
            statusCode: 200,
            body: jsonEncode({
              'data': [
                {
                  'id': 302,
                  'nameCN': '龙猫',
                  'type': 2,
                  'nsfw': false,
                  'rating': {'score': 8.2},
                  'platform': {'typeCN': '剧场版'},
                },
              ],
              'total': 1,
            }),
          );
        }
        if (uri.host == 'api.kazumi.fyi' && uri.path == '/p1/subjects/302') {
          return SourceResponse(
            statusCode: 200,
            body: jsonEncode({'id': 302, 'type': 2, 'name_cn': '龙猫'}),
          );
        }
        return const SourceResponse(statusCode: 502, body: '');
      });
      final client = BangumiPublicClient(http);
      final page = await client.search(
        keyword: '龙猫',
        filter: const AnimePublicFilter(tags: ['日常'], minScore: 7),
      );
      expect(page.rows.single['name_cn'], '龙猫');
      expect(page.rows.single['platform'], '剧场版');
      expect(page.hasMore, isFalse);
      expect(http.requests.first.method, 'POST');
      expect(jsonDecode(http.requests.first.body!)['filter']['tag'], ['日常']);
      expect(
        http.requests[1].url,
        startsWith('https://next.bgm.tv/p1/search/subjects?'),
      );
      final nextBody = jsonDecode(http.requests[1].body!) as Map;
      expect(nextBody['keyword'], '龙猫');
      expect(nextBody['filter']['tags'], ['日常']);
      expect(nextBody['filter']['rating'], ['>=7']);
      expect(
        http.requests
            .expand((request) => request.headers.keys)
            .map((key) => key.toLowerCase()),
        isNot(
          anyOf(
            contains('authorization'),
            contains('cookie'),
            contains('x-appid'),
            contains('x-signature'),
          ),
        ),
      );

      final subject = await client.subject('302');
      expect(subject['id'], 302);
      expect(Uri.parse(http.requests.last.url).host, 'api.kazumi.fyi');
    },
  );

  test('mirror timeout falls back for anonymous v0 reads', () async {
    final http = FakeHttpClient((request) async {
      if (Uri.parse(request.url).host == 'api.bgmapi.com') {
        throw const SourceException(
          sourceId: 'bangumi-anime',
          type: SourceErrorType.timeout,
          message: '公开资料请求超时',
        );
      }
      return const SourceResponse(
        statusCode: 200,
        body: '{"data":[{"id":321,"sort":1}]}',
      );
    });
    final client = BangumiPublicClient(http);
    final rows = await client.episodes('42');
    expect(rows.single['id'], 321);
    expect(http.requests.map((r) => Uri.parse(r.url).host), [
      'api.bgmapi.com',
      'api.bgm.tv',
    ]);
  });

  test(
    'denials, rate limits and cancellation never start another route',
    () async {
      for (final status in [403, 429]) {
        final http = FakeHttpClient((request) async {
          if (Uri.parse(request.url).host == 'api.bgmapi.com') {
            return SourceResponse(statusCode: status, body: '');
          }
          return const SourceResponse(
            statusCode: 200,
            body: '{"id":42,"type":2}',
          );
        });
        final client = BangumiPublicClient(http);
        await expectLater(
          client.subject('42'),
          throwsA(isA<SourceException>()),
        );
        expect(http.requests, hasLength(1));
        await expectLater(
          client.search(
            keyword: 'x',
            filter: const AnimePublicFilter(year: 2017),
          ),
          throwsA(isA<SourceException>()),
        );
        expect(http.requests, hasLength(2));
      }

      final http = FakeHttpClient(
        (_) async => const SourceResponse(statusCode: 200, body: '{"id":42}'),
      );
      final client = BangumiPublicClient(http);
      final owner = SourceRequestCancellation()..cancel();
      await expectLater(
        owner.run(() => client.subject('42')),
        throwsA(isA<SourceException>()),
      );
      expect(http.requests, isEmpty);
    },
  );

  test(
    'official v0 timeout still resolves anonymous search through Next',
    () async {
      final http = FakeHttpClient((request) async {
        if (request.url.startsWith('https://api.bgm.tv/v0/search/subjects')) {
          throw const SourceException(
            sourceId: 'bangumi-anime',
            type: SourceErrorType.timeout,
            message: '公开资料请求超时',
          );
        }
        return const SourceResponse(
          statusCode: 200,
          body: '{"data":[],"total":0}',
        );
      });
      final client = BangumiPublicClient(
        http,
        routes: const BangumiRoutePolicy(mirrorEnabled: false),
      );
      final page = await client.search(keyword: 'test');
      expect(page.rows, isEmpty);
      expect(Uri.parse(http.requests.last.url).host, 'next.bgm.tv');
    },
  );

  test('unsupported Next filters never return misleading results', () async {
    for (final filter in const [
      AnimePublicFilter(sort: 'date'),
      AnimePublicFilter(year: 2017, quarter: 1),
      AnimePublicFilter(minScore: 7.5),
      AnimePublicFilter(maxScore: 10),
    ]) {
      final http = FakeHttpClient((request) async {
        throw const SourceException(
          sourceId: 'bangumi-anime',
          type: SourceErrorType.timeout,
          message: '公开资料请求超时',
        );
      });
      final client = BangumiPublicClient(http);
      await expectLater(
        client.search(keyword: 'x', filter: filter),
        throwsA(isA<SourceException>()),
      );
      expect(http.requests.map((r) => Uri.parse(r.url).host), [
        'api.bgmapi.com',
        'api.bgm.tv',
      ]);
      expect(http.requests.last.body, http.requests.first.body);
    }
  });

  test('the next query prefers a recent successful anonymous route', () async {
    final http = FakeHttpClient((request) async {
      if (Uri.parse(request.url).host == 'next.bgm.tv') {
        return const SourceResponse(statusCode: 503, body: '');
      }
      return const SourceResponse(
        statusCode: 200,
        body: '{"data":[{"id":42,"type":2}],"total":1}',
      );
    });
    final client = BangumiPublicClient(http);
    final first = await client.search(keyword: '初次');
    expect(first.searchRoute, BangumiSearchRoute.mirrorV0);
    final second = await client.search(keyword: '下次');
    expect(second.rows.single['id'], 42);
    expect(second.searchRoute, BangumiSearchRoute.mirrorV0);
    expect(http.requests.map((r) => Uri.parse(r.url).host), [
      'next.bgm.tv',
      'api.bgmapi.com',
      'api.bgmapi.com',
    ]);
  });

  test('cancelled search stops without waiting for either route', () async {
    final ready = Completer<void>();
    final held = Completer<SourceResponse>();
    final http = FakeHttpClient((request) async {
      if (!ready.isCompleted) ready.complete();
      return held.future;
    });
    final client = BangumiPublicClient(http);
    final owner = SourceRequestCancellation();
    final rejected = expectLater(
      owner.run(() => client.search(keyword: '取消')),
      throwsA(isA<SourceException>()),
    );
    await ready.future;
    owner.cancel();
    await rejected.timeout(const Duration(milliseconds: 500));
    expect(http.requests.single.cancellation!.cancelled, isTrue);
  });

  test(
    'malformed search results cannot beat an equivalent valid response',
    () async {
      final http = FakeHttpClient(
        (request) async => SourceResponse(
          statusCode: 200,
          body: Uri.parse(request.url).host == 'next.bgm.tv'
              ? '{"data":[{"type":2}],"total":1}'
              : '{"data":[{"id":42,"type":2}],"total":1}',
        ),
      );
      final page = await BangumiPublicClient(http).search(keyword: '龙猫');
      expect(page.rows.single['id'], 42);
      expect(page.searchRoute, BangumiSearchRoute.mirrorV0);
    },
  );

  test(
    'cancelled mirror read discards its late response without fallback',
    () async {
      final pending = Completer<SourceResponse>();
      final http = FakeHttpClient((_) => pending.future);
      final client = BangumiPublicClient(http);
      final owner = SourceRequestCancellation();
      final future = owner.run(() => client.subject('42'));
      final rejected = expectLater(future, throwsA(isA<SourceException>()));
      owner.cancel();
      pending.complete(
        const SourceResponse(statusCode: 200, body: '{"id":42}'),
      );
      await rejected;
      expect(http.requests, hasLength(1));
      expect(http.requests.single.cancellation!.cancelled, isTrue);
    },
  );

  test('one persisted choice refreshes public consumers without replacing transport', () async {
    final preferences = memoryPreferences();
    final http = FakeHttpClient((_) async {
      return const SourceResponse(statusCode: 200, body: '{"id":42}');
    });
    final scope = ProviderContainer(
      overrides: [
        preferencesProvider.overrideWithValue(preferences),
        sourceHttpClientProvider.overrideWithValue(http),
      ],
    );
    addTearDown(scope.dispose);
    expect(scope.read(bangumiMirrorEnabledProvider), isTrue);
    final first = scope.read(bangumiPublicClientProvider);
    final schedule = scope.read(scheduleClientProvider);
    final recommendations = scope.read(animeRecommendationRepositoryProvider);
    expect(first.routes.mirrorEnabled, isTrue);
    expect(schedule.routes.mirrorEnabled, isTrue);
    expect(recommendations.usesMirror, isTrue);

    await scope.read(bangumiMirrorEnabledProvider.notifier).setEnabled(false);
    expect(preferences.get<bool>(BangumiMirrorController.key), isFalse);
    expect(
      scope.read(bangumiPublicClientProvider).routes.mirrorEnabled,
      isFalse,
    );
    expect(scope.read(scheduleClientProvider).routes.mirrorEnabled, isFalse);
    expect(
      scope.read(animeRecommendationRepositoryProvider).usesMirror,
      isFalse,
    );
    expect(first.routes.mirrorEnabled, isTrue);
    expect(schedule.routes.mirrorEnabled, isTrue);
    expect(recommendations.usesMirror, isTrue);

    final reopened = ProviderContainer(
      overrides: [preferencesProvider.overrideWithValue(preferences)],
    );
    addTearDown(reopened.dispose);
    expect(reopened.read(bangumiMirrorEnabledProvider), isFalse);
  });

  for (final mirror in [false, true]) {
    test(
      'all public consumers follow choice $mirror and never add session credentials',
      () async {
        final routes = BangumiRoutePolicy(mirrorEnabled: mirror);
        final http = FakeHttpClient((request) async {
          final uri = Uri.parse(request.url);
          final Object body;
          if (uri.path == '/p1/calendar') {
            body = {for (var day = 1; day <= 7; day++) '$day': <Object>[]};
          } else if (uri.path.endsWith('/comments')) {
            body = uri.path.contains('/episodes/')
                ? <Object>[]
                : {'data': <Object>[], 'total': 0};
          } else if (uri.path.endsWith('/characters') ||
              uri.path.endsWith('/subjects') &&
                  request.method == 'GET' &&
                  uri.path.contains('/v0/subjects/')) {
            body = <Object>[];
          } else if (uri.path.endsWith('/episodes') ||
              uri.path.endsWith('/search/subjects') ||
              uri.path.contains('/popular/') ||
              uri.path.contains('/trending/')) {
            body = {'data': <Object>[], 'total': 0};
          } else {
            body = {'id': 42, 'type': 2};
          }
          return SourceResponse(statusCode: 200, body: jsonEncode(body));
        });
        final client = BangumiPublicClient(http, routes: routes);
        await client.subject('42');
        await client.subjectP1('42');
        await client.character('42');
        await client.section('42', 'characters');
        await client.section('42', 'subjects');
        await client.section('42', 'comments');
        await client.episodes('42');
        await client.allEpisodes('42');
        await client.episodeComments('42');
        await client.search(keyword: 'test');
        final source = BangumiSource(
          rule: SourceRule.parseJson(
            File('assets/rules/bangumi-anime.json').readAsStringSync(),
          ),
          http: http,
          publicClient: client,
        );
        await source.search('same policy');
        await client.popular();
        await BangumiScheduleClient(http: http, routes: routes).fetchWeekly();
        for (final request in http.requests) {
          final uri = Uri.parse(request.url);
          final nextSearch = mirror && uri.path == '/p1/search/subjects';
          final comments = uri.path.endsWith('/comments');
          expect(
            uri.host,
            comments || nextSearch
                ? 'next.bgm.tv'
                : uri.path.startsWith('/v0/')
                ? (mirror ? 'api.bgmapi.com' : 'api.bgm.tv')
                : mirror
                ? 'api.kazumi.fyi'
                : 'next.bgm.tv',
          );
          expect(request.followRedirects, isFalse);
          expect(
            request.headers.keys.map((key) => key.toLowerCase()),
            isNot(
              anyOf(
                contains('authorization'),
                contains('cookie'),
                contains('x-appid'),
                contains('x-signature'),
              ),
            ),
          );
        }
        final popular = http.requests.firstWhere(
          (request) =>
              request.url.contains('popular') ||
              request.url.contains('trending'),
        );
        if (!mirror) {
          expect(Uri.parse(popular.url).queryParameters['type'], '2');
        }
      },
    );
  }

  test('cover mappings are explicit, switchable and preserve private or arbitrary URLs', () {
    const on = BangumiRoutePolicy();
    const off = BangumiRoutePolicy(mirrorEnabled: false);
    for (final url in [
      'https://lain.bgm.tv/pic/cover/l/a.jpg',
      'https://lain.bgm.tv/r/400/pic/crt/l/a.jpg',
      'https://api.bgm.tv/v0/subjects/42/image?type=small',
    ]) {
      expect(Uri.parse(on.coverRequestUrl(url)).host, 'wsrv.nl');
      expect(off.coverRequestUrl(url), url);
    }
    for (final url in [
      'https://lain.bgm.tv/pic/user/l/a.jpg',
      'https://lain.bgm.tv/pic/cover/l/a.jpg?token=secret',
      'https://other.example/pic/cover/l/a.jpg',
      'https://user:secret@api.bgm.tv/v0/subjects/42/image',
      'https://api.bgm.tv/v0/users/42/avatar',
    ]) {
      expect(on.coverRequestUrl(url), url);
    }
  });

  test('malformed error payloads never become empty successful metadata or discussions', () async {
    final http = FakeHttpClient(
      (_) async =>
          const SourceResponse(statusCode: 200, body: '{"error":"denied"}'),
    );
    final client = BangumiPublicClient(http);
    await expectLater(client.subject('42'), throwsA(isA<FormatException>()));
    await expectLater(client.episodes('42'), throwsA(isA<FormatException>()));
    await expectLater(
      client.section('42', 'comments'),
      throwsA(isA<FormatException>()),
    );
    await expectLater(
      client.episodeComments('42'),
      throwsA(isA<FormatException>()),
    );
    await expectLater(client.popular(), throwsA(isA<FormatException>()));
  });

  test(
    'ECH excludes credentials, writes, unrelated hosts and account paths',
    () {
      const routes = BangumiRoutePolicy();
      final comments = Uri.parse('https://next.bgm.tv/p1/episodes/42/comments');
      expect(routes.permitsEch(comments, 'GET', const []), isTrue);
      for (final header in [
        'Authorization',
        'Cookie',
        'X-AppId',
        'X-Signature',
      ]) {
        expect(routes.permitsEch(comments, 'GET', [header]), isFalse);
      }
      expect(routes.permitsEch(comments, 'POST', const []), isFalse);
      expect(
        routes.permitsEch(
          Uri.parse('https://next.bgm.tv/p1/users/me'),
          'GET',
          const [],
        ),
        isFalse,
      );
      expect(
        routes.permitsEch(
          Uri.parse('https://other.example/p1/episodes/42/comments'),
          'GET',
          const [],
        ),
        isFalse,
      );
      expect(
        const BangumiRoutePolicy(mirrorEnabled: false)
            .permitsEch(comments, 'GET', const []),
        isFalse,
      );
    },
  );

  test('explicit and OS proxy routes retain the existing transport', () async {
    for (final explicit in ['', 'http://127.0.0.1:7890']) {
      final fallback = _Adapter();
      var resolves = 0;
      final adapter = BangumiEchAdapter(
        fallback: fallback,
        policy: const BangumiRoutePolicy(),
        explicitProxy: explicit,
        resolveProxy: (_) async {
          resolves++;
          return 'PROXY 127.0.0.1:7890; DIRECT';
        },
      );
      final response = await adapter.fetch(
        RequestOptions(path: 'https://next.bgm.tv/p1/episodes/42/comments'),
        null,
        null,
      );
      await response.stream.drain<void>();
      expect(fallback.requests, 1);
      expect(resolves, explicit.isEmpty ? 1 : 0);
      adapter.close(force: true);
      expect(fallback.closed, isTrue);
    }
  });

  test('closing ECH transport cancels pending route resolution without opening a socket', () async {
    final fallback = _Adapter();
    final unresolved = Completer<String>();
    final adapter = BangumiEchAdapter(
      fallback: fallback,
      policy: const BangumiRoutePolicy(),
      resolveProxy: (_) => unresolved.future,
    );
    final request = adapter.fetch(
      RequestOptions(path: 'https://next.bgm.tv/p1/episodes/42/comments'),
      null,
      null,
    );
    final rejected = expectLater(
      request,
      throwsA(
        isA<DioException>().having(
          (error) => error.type,
          'type',
          DioExceptionType.cancel,
        ),
      ),
    );
    adapter.close(force: true);
    await rejected;
    expect(fallback.requests, 0);
    unresolved.complete('DIRECT');
  });
}
