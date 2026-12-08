import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:triomi/core/backup/backup_service.dart';
import 'package:triomi/core/db/app_database.dart';
import 'package:triomi/core/db/database_provider.dart';
import 'package:triomi/core/models/media_item.dart';
import 'package:triomi/core/models/media_type.dart';
import 'package:triomi/core/models/source_exception.dart';
import 'package:triomi/core/source/bangumi_public_client.dart';
import 'package:triomi/core/source/bangumi_source.dart';
import 'package:triomi/core/source/http_client.dart';
import 'package:triomi/core/source/rule_schema.dart';
import 'package:triomi/core/source/source_providers.dart';
import 'package:triomi/core/source/source_registry.dart';
import 'package:triomi/core/storage/preferences.dart';
import 'package:triomi/core/storage/secure_store.dart';
import 'package:triomi/features/detail/anime_info_repository.dart';
import 'package:triomi/features/detail/detail_page.dart';
import 'package:triomi/features/discover/anime_recommendations.dart';
import 'package:triomi/features/discover/widgets/media_item_card.dart';
import 'package:triomi/features/library/data/library_repository.dart';
import 'package:triomi/features/search/search_page.dart';

import 'fixtures/fake_http_client.dart';
import 'fixtures/backup_bytes.dart';
import 'fixtures/fake_preferences.dart';
import 'fixtures/test_database.dart';

void main() {
  testWidgets('资料等待与失败不阻塞缓存首屏或播放来源选择', (tester) async {
    final db = openTestDatabase();
    final pending = Completer<SourceResponse>();
    addTearDown(() async {
      if (!pending.isCompleted) {
        pending.completeError(StateError('metadata request closed'));
      }
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 1));
      await tester.runAsync(db.close);
      await tester.pump(const Duration(milliseconds: 1));
    });
    const item = MediaItem(
      sourceId: 'bangumi-anime',
      remoteId: '400602',
      type: MediaType.anime,
      title: '缓存首屏作品',
      description: '本机公开资料，不需要非空分集目录',
    );
    await LibraryRepository(db).cacheItem(item);
    final http = FakeHttpClient((_) => pending.future);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          preferencesProvider.overrideWithValue(memoryPreferences()),
          secureStoreProvider.overrideWithValue(MemorySecureStore()),
          sourceHttpClientProvider.overrideWithValue(http),
        ],
        child: const MaterialApp(home: DetailPage(item: item)),
      ),
    );
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 25));
    }
    expect(find.text(item.title), findsWidgets);
    expect(find.text(item.description!), findsOneWidget);
    expect(find.text('开始观看'), findsOneWidget);
    expect(find.text('补全资料'), findsNothing);
    expect(http.requests, hasLength(1));
    pending.completeError(StateError('metadata unavailable'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text(item.description!),
      150,
      scrollable: find
          .descendant(
            of: find.byType(DetailPage),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    expect(find.text(item.description!), findsOneWidget);
    expect(find.text('开始观看'), findsOneWidget);
    expect(find.text('资料更新失败 · 下拉重试'), findsOneWidget);
    expect(find.text('重试资料'), findsNothing);
    await tester.fling(
      find.byType(CustomScrollView).first,
      const Offset(0, 500),
      1200,
    );
    await tester.pumpAndSettle();
    expect(
      http.requests.where(
        (request) => Uri.parse(request.url).path.startsWith('/p1/'),
      ),
      hasLength(2),
    );
    await tester.tap(find.byTooltip('更多'));
    await tester.pumpAndSettle();
    expect(find.text('下载到本地'), findsNothing);
    expect(find.text('导出 EPUB'), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 1));
  });

  testWidgets('番剧补全新资料不换首屏封面或移动简介', (tester) async {
    final db = openTestDatabase();
    final response = Completer<SourceResponse>();
    const item = MediaItem(
      sourceId: 'bangumi-anime',
      remoteId: '42',
      title: '作品名',
      type: MediaType.anime,
      coverUrl: 'https://lain.bgm.tv/pic/cover/l/initial.jpg',
      description: '首屏简介',
    );
    final http = FakeHttpClient((_) => response.future)
      ..bytesHandler = (_) => base64Decode(
        'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR4nGP4z8DwHwAFAAH/iZk9HQAAAABJRU5ErkJggg==',
      );
    addTearDown(() async {
      if (!response.isCompleted) {
        response.completeError(StateError('test closed'));
      }
      await tester.pumpWidget(const SizedBox());
      await tester.runAsync(db.close);
    });
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          preferencesProvider.overrideWithValue(memoryPreferences()),
          secureStoreProvider.overrideWithValue(MemorySecureStore()),
          sourceHttpClientProvider.overrideWithValue(http),
        ],
        child: const MaterialApp(home: DetailPage(item: item)),
      ),
    );
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 20));
    }
    final before = tester.getTopLeft(find.text('简介'));
    final cover = tester.element(find.byType(MediaCover).first);
    expect(find.text('补全资料'), findsNothing);
    response.complete(
      const SourceResponse(
        statusCode: 200,
        body: '{"id":42,"type":2,"name_cn":"作品名","summary":"在线简介","images":{"large":"https://lain.bgm.tv/pic/cover/l/enriched.jpg"}}',
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('在线简介'), findsOneWidget);
    expect(tester.getTopLeft(find.text('简介')), before);
    expect(tester.element(find.byType(MediaCover).first), same(cover));
    expect(
      tester.widgetList<MediaCover>(find.byType(MediaCover)).map((w) => w.url),
      everyElement(item.coverUrl),
    );
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 1));
  });

  test('fresh persisted metadata opens without a request and explicit refresh bypasses both caches', () async {
    final db = openTestDatabase();
    addTearDown(db.close);
    var title = '已保存的资料';
    final http = FakeHttpClient(
      (_) async => SourceResponse(
        statusCode: 200,
        body: jsonEncode({'id': 400602, 'type': 2, 'name_cn': title}),
      ),
    );
    final first = AnimeInfoRepository(BangumiPublicClient(http), db);
    await first.section('400602', 'info');
    final reopened = AnimeInfoRepository(BangumiPublicClient(http), db);
    final cached = await reopened.section('400602', 'info');
    expect(cached.rows.single['name_cn'], '已保存的资料');
    expect(cached.cached, isTrue);
    expect(cached.refreshError, isNull);
    expect(http.requests, hasLength(1));
    title = '真正刷新后的资料';
    final refreshed = await first.section('400602', 'info', refresh: true);
    expect(refreshed.rows.single['name_cn'], title);
    expect(refreshed.cached, isFalse);
    expect(http.requests, hasLength(2));
    final persisted = await reopened.section('400602', 'info');
    expect(persisted.rows.single['name_cn'], title);
    expect(http.requests, hasLength(2));
  });

  test('failed refresh preserves metadata and cancelled late refresh cannot overwrite cache', () async {
    final db = openTestDatabase();
    addTearDown(db.close);
    final pending = Completer<SourceResponse>();
    final started = Completer<void>();
    var calls = 0;
    final http = FakeHttpClient((_) async {
      switch (++calls) {
        case 1:
          return const SourceResponse(
            statusCode: 200,
            body: '{"id":400602,"type":2,"name_cn":"可用资料"}',
          );
        case 2:
          throw StateError('offline');
        default:
          started.complete();
          return pending.future;
      }
    });
    final repo = AnimeInfoRepository(BangumiPublicClient(http), db);
    await repo.section('400602', 'info');
    final failed = await repo.section('400602', 'info', refresh: true);
    expect(failed.rows.single['name_cn'], '可用资料');
    expect(failed.cached, isTrue);
    expect(failed.refreshError, isA<SourceException>());
    final owner = SourceRequestCancellation();
    final refreshing = owner.run(
      () => repo.section('400602', 'info', refresh: true),
    );
    await started.future;
    final rejected = expectLater(refreshing, throwsA(isA<SourceException>()));
    owner.cancel();
    pending.complete(
      const SourceResponse(
        statusCode: 200,
        body: '{"id":400602,"type":2,"name_cn":"取消后的旧资料"}',
      ),
    );
    await rejected;
    final cached = await repo.section('400602', 'info');
    expect(cached.rows.single['name_cn'], '可用资料');
    expect(cached.refreshError, isNull);
    expect(http.requests, hasLength(3));
  });

  test('cold fast overview returns Next before held v0 and merges canonical fields', () async {
    final db = openTestDatabase();
    addTearDown(db.close);
    final v0 = Completer<SourceResponse>();
    final http = FakeHttpClient((request) async {
      if (request.url.contains('/p1/subjects/400602')) {
        return SourceResponse(
          statusCode: 200,
          body: jsonEncode({
            'id': 400602,
            'type': 2,
            'name': 'Sousou no Frieren',
            'nameCN': '葬送的芙莉莲',
            'summary': 'Next 简介',
            'image': 'https://img.test/next.jpg',
            'rating': {'score': 8.5},
            'tags': [
              {'name': '治愈'},
            ],
            'info': 'Next 资料',
          }),
        );
      }
      if (request.url.contains('/v0/subjects/400602')) return v0.future;
      return const SourceResponse(statusCode: 404, body: '未登记');
    });
    final repo = AnimeInfoRepository(BangumiPublicClient(http), db);
    final page = await repo
        .section('400602', 'info', fastOverview: true)
        .timeout(const Duration(seconds: 1));
    expect(page.rows.single['name_cn'], '葬送的芙莉莲');
    expect(page.rows.single['info'], 'Next 资料');
    expect(page.canonical, isNotNull);
    expect(http.requests.first.url, contains('/p1/subjects/400602'));

    v0.complete(
      SourceResponse(
        statusCode: 200,
        body: jsonEncode({
          'id': 400602,
          'type': 2,
          'name': 'Sousou no Frieren',
          'name_cn': '完整中文名',
          'summary': '完整简介',
          'images': {'large': 'https://img.test/v0.jpg'},
          'rating': {'score': 8.7, 'rank': 10, 'total': 100},
          'tags': <Object>[],
          'eps': 28,
          'platform': 'TV',
          'infobox': [
            {'key': '话数', 'value': '28'},
          ],
        }),
      ),
    );
    final enriched = await page.canonical!.timeout(const Duration(seconds: 1));
    expect(enriched, isNotNull);
    final row = enriched!.rows.single;
    expect(row['name_cn'], '完整中文名');
    expect(row['eps'], 28);
    expect(row['info'], 'Next 资料');
    expect((row['tags'] as List).single['name'], '治愈');
    expect((row['images'] as Map)['common'], 'https://img.test/next.jpg');
    final stored = (await db.select(db.mediaItems).getSingle()).detailJson!;
    final cached = (jsonDecode(stored) as Map)['info:0'] as Map;
    expect(cached['canonical'], isTrue);
    final payload = (cached['payload'] as List).single as Map;
    expect(payload['eps'], 28);
    expect(payload['info'], 'Next 资料');
  });

  test(
    'v0 failure keeps Next overview and cached fields without erasing them',
    () async {
      final db = openTestDatabase();
      addTearDown(db.close);
      await LibraryRepository(db).cacheItem(
        const MediaItem(
          sourceId: 'bangumi-anime',
          remoteId: '400602',
          type: MediaType.anime,
          title: '旧缓存',
        ),
      );
      final stale = {
        'info:0': {
          'format': 'bangumi-public-v1',
          'updatedAt': DateTime.now()
              .subtract(const Duration(minutes: 30))
              .toUtc()
              .toIso8601String(),
          'canonical': true,
          'payload': [
            {
              'id': 400602,
              'type': 2,
              'name_cn': '旧完整资料',
              'eps': 28,
              'info': '旧资料',
              'infobox': [
                {'key': '话数', 'value': '28'},
              ],
            },
          ],
        },
      };
      await (db.update(db.mediaItems)..where(
            (t) =>
                t.sourceId.equals('bangumi-anime') &
                t.remoteId.equals('400602'),
          ))
          .write(MediaItemsCompanion(detailJson: Value(jsonEncode(stale))));
      final http = FakeHttpClient((request) async {
        if (request.url.contains('/p1/subjects/400602')) {
          return SourceResponse(
            statusCode: 200,
            body: jsonEncode({
              'id': 400602,
              'type': 2,
              'name_cn': '新快速资料',
              'summary': '新简介',
            }),
          );
        }
        if (request.url.contains('/v0/subjects/400602')) {
          throw const SourceException(
            sourceId: 'bangumi-anime',
            type: SourceErrorType.network,
            statusCode: 500,
          );
        }
        return const SourceResponse(statusCode: 404, body: '未登记');
      });
      final repo = AnimeInfoRepository(BangumiPublicClient(http), db);
      final page = await repo.section('400602', 'info', fastOverview: true);
      expect(page.rows.single['name_cn'], '新快速资料');
      expect(page.rows.single['eps'], 28);
      final canonical = await page.canonical!.timeout(
        const Duration(seconds: 1),
      );
      expect(canonical, isNull);
      final stored = (await db.select(db.mediaItems).getSingle()).detailJson!;
      final cached = (jsonDecode(stored) as Map)['info:0'] as Map;
      expect(cached['canonical'], isFalse);
      final payload = (cached['payload'] as List).single as Map;
      expect(payload['name_cn'], '新快速资料');
      expect(payload['eps'], 28);
    },
  );

  test('cancelled canonical does not replace persisted overview', () async {
    final db = openTestDatabase();
    addTearDown(db.close);
    final v0 = Completer<SourceResponse>();
    final http = FakeHttpClient((request) async {
      if (request.url.contains('/p1/subjects/400602')) {
        return SourceResponse(
          statusCode: 200,
          body: jsonEncode({
            'id': 400602,
            'type': 2,
            'name_cn': '快速概览',
            'summary': '快速简介',
          }),
        );
      }
      if (request.url.contains('/v0/subjects/400602')) return v0.future;
      return const SourceResponse(statusCode: 404, body: '未登记');
    });
    final repo = AnimeInfoRepository(BangumiPublicClient(http), db);
    final owner = SourceRequestCancellation();
    final page = await owner.run(
      () => repo.section('400602', 'info', fastOverview: true),
    );
    final canonical = page.canonical!;
    owner.cancel();
    v0.complete(
      SourceResponse(
        statusCode: 200,
        body: jsonEncode({
          'id': 400602,
          'type': 2,
          'name_cn': '取消后的完整资料',
          'eps': 28,
        }),
      ),
    );
    final enriched = await canonical.timeout(const Duration(seconds: 1));
    expect(enriched, isNull);
    final stored = (await db.select(db.mediaItems).getSingle()).detailJson!;
    final cached = (jsonDecode(stored) as Map)['info:0'] as Map;
    expect(cached['canonical'], isFalse);
    final payload = (cached['payload'] as List).single as Map;
    expect(payload['name_cn'], '快速概览');
    expect(payload['eps'], isNull);
  });

  test('Next failure falls back to the full v0 subject path', () async {
    final db = openTestDatabase();
    addTearDown(db.close);
    final http = FakeHttpClient((request) async {
      if (request.url.contains('/p1/subjects/400602')) {
        throw const SourceException(
          sourceId: 'bangumi-anime',
          type: SourceErrorType.auth,
          statusCode: 401,
        );
      }
      if (request.url.contains('/v0/subjects/400602')) {
        return SourceResponse(
          statusCode: 200,
          body: jsonEncode({
            'id': 400602,
            'type': 2,
            'name_cn': '完整回退资料',
            'eps': 28,
          }),
        );
      }
      return const SourceResponse(statusCode: 404, body: '未登记');
    });
    final repo = AnimeInfoRepository(BangumiPublicClient(http), db);
    final page = await repo.section('400602', 'info', fastOverview: true);
    expect(page.rows.single['name_cn'], '完整回退资料');
    expect(page.rows.single['eps'], 28);
    expect(page.canonical, isNull);
    expect(http.requests.first.url, contains('/p1/subjects/400602'));
    final stored = (await db.select(db.mediaItems).getSingle()).detailJson!;
    final cached = (jsonDecode(stored) as Map)['info:0'] as Map;
    expect(cached['canonical'], isTrue);
  });

  test(
    'fast overview reuses a fresh canonical cache and refresh bypasses it',
    () async {
      final db = openTestDatabase();
      addTearDown(db.close);
      var nextTitle = '快速一';
      var canonicalTitle = '完整一';
      final http = FakeHttpClient((request) async {
        if (request.url.contains('/p1/subjects/400602')) {
          return SourceResponse(
            statusCode: 200,
            body: jsonEncode({'id': 400602, 'type': 2, 'name_cn': nextTitle}),
          );
        }
        if (request.url.contains('/v0/subjects/400602')) {
          return SourceResponse(
            statusCode: 200,
            body: jsonEncode({
              'id': 400602,
              'type': 2,
              'name_cn': canonicalTitle,
              'eps': 28,
            }),
          );
        }
        return const SourceResponse(statusCode: 404, body: '未登记');
      });
      final repo = AnimeInfoRepository(BangumiPublicClient(http), db);
      final first = await repo.section('400602', 'info', fastOverview: true);
      expect(first.rows.single['name_cn'], '快速一');
      final enriched = await first.canonical!;
      expect(enriched!.rows.single['name_cn'], '完整一');
      final requests = http.requests.length;
      final cached = await repo.section('400602', 'info', fastOverview: true);
      expect(cached.cached, isTrue);
      expect(cached.rows.single['name_cn'], '完整一');
      expect(cached.canonical, isNull);
      expect(http.requests, hasLength(requests));
      nextTitle = '快速二';
      canonicalTitle = '完整二';
      final refreshed = await repo.section(
        '400602',
        'info',
        fastOverview: true,
        refresh: true,
      );
      expect(refreshed.rows.single['name_cn'], '快速二');
      final refreshedCanonical = await refreshed.canonical!;
      expect(refreshedCanonical!.rows.single['name_cn'], '完整二');
      expect(http.requests.length, greaterThan(requests));
    },
  );

  testWidgets('详情先显示 Next 概览，v0 到达后替换为完整资料', (tester) async {
    final db = openTestDatabase();
    final v0 = Completer<SourceResponse>();
    addTearDown(() async {
      if (!v0.isCompleted) {
        v0.completeError(StateError('metadata request closed'));
      }
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 1));
      await tester.runAsync(db.close);
      await tester.pump(const Duration(milliseconds: 1));
    });
    const item = MediaItem(
      sourceId: 'bangumi-anime',
      remoteId: '400602',
      type: MediaType.anime,
      title: '缓存首屏作品',
    );
    await LibraryRepository(db).cacheItem(item);
    final http = FakeHttpClient((request) async {
      if (request.url.contains('/p1/subjects/400602')) {
        return SourceResponse(
          statusCode: 200,
          body: jsonEncode({
            'id': 400602,
            'type': 2,
            'name_cn': '快速概览',
            'summary': '快速简介',
            'images': {'large': 'https://img.test/next.jpg'},
          }),
        );
      }
      if (request.url.contains('/v0/subjects/400602')) return v0.future;
      return const SourceResponse(statusCode: 404, body: '未登记');
    });
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          preferencesProvider.overrideWithValue(memoryPreferences()),
          secureStoreProvider.overrideWithValue(MemorySecureStore()),
          sourceHttpClientProvider.overrideWithValue(http),
        ],
        child: const MaterialApp(home: DetailPage(item: item)),
      ),
    );
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 25));
    }
    expect(find.text('快速概览'), findsWidgets);
    expect(http.requests.first.url, contains('/p1/subjects/400602'));
    v0.complete(
      SourceResponse(
        statusCode: 200,
        body: jsonEncode({
          'id': 400602,
          'type': 2,
          'name_cn': '完整资料',
          'summary': '完整简介',
          'eps': 28,
        }),
      ),
    );
    await tester.pump();
    await tester.pumpAndSettle();
    final complete = find.text('完整资料').evaluate().isNotEmpty;
    final stale = find.text('快速概览').evaluate().isNotEmpty;
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 1));
    expect(complete, isTrue);
    expect(stale, isFalse);
  });

  test('四季度筛选使用跨年上界；分页offset只按原始返回推进', () async {
    final http = FakeHttpClient((request) async {
      final body = jsonDecode(request.body!) as Map;
      expect((body['filter'] as Map)['air_date'], [
        '>=2017-10-01',
        '<2018-01-01',
      ]);
      expect((body['filter'] as Map)['tag'], ['日常', '科幻']);
      expect((body['filter'] as Map)['nsfw'], false);
      return const SourceResponse(
        statusCode: 200,
        body: '{"total":3,"data":[{"id":1,"type":2,"name_cn":"第一季"},{"id":2,"type":2,"nsfw":true}]}',
      );
    });
    final page = await AnimeRecommendationRepository(BangumiPublicClient(http))
        .load(
          0,
          filter: const AnimeFilter(year: 2017, quarter: 4, tags: ['日常', '科幻']),
        );
    expect(page.items.map((item) => item.remoteId), ['1']);
    expect(page.nextOffset, 2);
    expect(page.hasMore, true);
  });

  test('资料分区缓存隔离作品与分页，资料失败保留角色声优关联身份', () async {
    final db = openTestDatabase();
    addTearDown(db.close);
    final library = LibraryRepository(db);
    for (final id in ['season1', 'season2']) {
      await library.cacheItem(
        MediaItem(
          sourceId: 'bangumi-anime',
          remoteId: id,
          type: MediaType.anime,
          title: id,
        ),
      );
    }
    var online = true;
    final http = FakeHttpClient((request) async {
      if (!online) throw StateError('offline');
      final path = Uri.parse(request.url).path;
      if (path.endsWith('/characters')) {
        return const SourceResponse(
          statusCode: 200,
          body: '[{"id":11,"name":"角色","actors":[{"id":21,"name":"声优"}]}]',
        );
      }
      if (path.endsWith('/subjects')) {
        return const SourceResponse(
          statusCode: 200,
          body: '[{"id":2,"name_cn":"第二季","type":2,"relation":"续集"}]',
        );
      }
      expect(path, '/p1/subjects/season1/comments');
      return const SourceResponse(
        statusCode: 200,
        body: '{"total":40,"data":[{"id":31,"comment":"public"}]}',
      );
    });
    final repo = AnimeInfoRepository(BangumiPublicClient(http), db);
    await Future.wait([
      repo.section('season1', 'characters'),
      repo.section('season1', 'subjects'),
    ]);
    final comments = await repo.section('season1', 'comments');
    expect(comments.rows.single['comment'], 'public');
    expect(comments.nextOffset, 1);
    expect(comments.hasMore, isTrue);
    await library.cacheItem(
      const MediaItem(
        sourceId: 'bangumi-anime',
        remoteId: 'season1',
        type: MediaType.anime,
        title: 'refreshed',
      ),
    );
    online = false;
    final actors = await repo.section('season1', 'characters', refresh: true);
    expect(actors.cached, true);
    expect(
      actors.refreshError,
      isA<SourceException>(),
      reason: '缓存可展示，但不能把在线失败宣称为刷新成功',
    );
    expect((actors.rows.single['actors'] as List).single['name'], '声优');
    final relation = (await repo.section('season1', 'subjects')).rows.single;
    expect(bangumiItem(relation).remoteId, '2');
    expect(bangumiItem(relation).sourceId, 'bangumi-anime');
    await expectLater(
      repo.section('season2', 'characters'),
      throwsA(isA<SourceException>()),
    );
    await expectLater(
      repo.section('season1', 'comments', offset: 20),
      throwsA(isA<SourceException>()),
    );
    final restored = openTestDatabase();
    addTearDown(restored.close);
    final backup = BackupService(
      database: db,
      preferences: memoryPreferences(),
      http: http,
    );
    final bytes = (await backup.exportFixtureBytes(includeCovers: false)).bytes;
    await BackupService(
      database: restored,
      preferences: memoryPreferences(),
      http: http,
    ).importFromBytes(bytes);
    final restoredActors = await AnimeInfoRepository(
      BangumiPublicClient(http),
      restored,
    ).section('season1', 'characters');
    expect(restoredActors.cached, true);
    expect((restoredActors.rows.single['actors'] as List).single['name'], '声优');
  });

  testWidgets('换筛选时丢弃旧请求晚到页，不混入新标签结果', (tester) async {
    final db = openTestDatabase();
    final old = Completer<SourceResponse>();
    final http = FakeHttpClient((request) async {
      if (request.body == null) {
        return const SourceResponse(
          statusCode: 200,
          body: '{"total":0,"data":[]}',
        );
      }
      final body = jsonDecode(request.body!) as Map;
      if (((body['filter'] as Map)['tag'] as List).first == '日常') {
        return old.future;
      }
      return const SourceResponse(
        statusCode: 200,
        body: '{"total":1,"data":[{"id":2,"type":2,"name_cn":"新作品"}]}',
      );
    });
    final source = BangumiSource(
      rule: SourceRule.parseJson(
        File('assets/rules/bangumi-anime.json').readAsStringSync(),
      ),
      http: http,
    );
    final container = ProviderContainer(
      overrides: [
        sourceHttpClientProvider.overrideWithValue(http),
        databaseProvider.overrideWithValue(db),
        preferencesProvider.overrideWithValue(memoryPreferences()),
        sourcesProvider.overrideWith(() => _FilterSources(source)),
      ],
    );
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: SearchPage(type: MediaType.anime)),
      ),
    );
    await tester.pumpAndSettle();
    Future<void> select(String tag) async {
      await tester.tap(find.text('资料筛选'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      await tester.tap(find.text('重置'));
      await tester.pump();
      await tester.tap(find.widgetWithText(FilterChip, tag));
      await tester.pump();
      await tester.tap(find.text('应用'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
    }

    await select('日常');
    await select('科幻');
    await tester.pumpAndSettle();
    expect(find.text('新作品'), findsOneWidget);
    old.complete(
      const SourceResponse(
        statusCode: 200,
        body: '{"total":1,"data":[{"id":1,"type":2,"name_cn":"旧作品"}]}',
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('新作品'), findsOneWidget);
    expect(find.text('旧作品'), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.runAsync(() async {
      container.dispose();
      await db.close();
    });
  });
}

class _FilterSources extends SourceRegistryController {
  _FilterSources(this.source);
  final BangumiSource source;

  @override
  Future<SourceRegistrySnapshot> build() async => SourceRegistrySnapshot(
    entries: [
      SourceEntry(descriptor: source.descriptor, source: source, enabled: true),
    ],
    failures: const [],
  );
}
