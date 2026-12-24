import 'dart:async';
import 'dart:convert';

import 'package:drift/native.dart';
import 'package:flutter/foundation.dart' show defaultTargetPlatform, kDebugMode;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:triomi/core/db/app_database.dart' hide MediaItemRow;
import 'package:triomi/core/db/database_provider.dart';
import 'package:triomi/core/models/media_item.dart';
import 'package:triomi/core/models/media_type.dart';
import 'package:triomi/core/models/source_descriptor.dart';
import 'package:triomi/core/models/source_exception.dart';
import 'package:triomi/core/source/bangumi_public_client.dart';
import 'package:triomi/core/source/bangumi_route_policy.dart';
import 'package:triomi/core/source/bangumi_source.dart';
import 'package:triomi/core/source/http_client.dart';
import 'package:triomi/core/source/kazumi_source.dart';
import 'package:triomi/core/source/rule_schema.dart';
import 'package:triomi/core/source/source_api.dart';
import 'package:triomi/core/source/source_providers.dart';
import 'package:triomi/core/source/source_registry.dart';
import 'package:triomi/core/source/tag_search.dart';
import 'package:triomi/core/storage/preferences.dart';
import 'package:triomi/core/theme/app_theme.dart';
import 'package:triomi/core/theme/app_tokens.dart';
import 'package:triomi/features/discover/widgets/media_item_card.dart';
import 'package:triomi/features/search/search_page.dart';

import 'fixtures/fake_http_client.dart';
import 'fixtures/fake_preferences.dart';
import 'fixtures/portable_rule_test_support.dart';

void main({Future<void> Function(String name)? capture}) {
  late String metadataRuleText;
  setUpAll(() async {
    metadataRuleText = await readSourceRuleAsset(
      'assets/rules/bangumi-anime.json',
    );
  });
  Future<Future<void> Function()> render(
    WidgetTester tester,
    MediaType type,
    List<SearchProvider> sources, {
    List<String> tags = const [],
    String? sourceId,
    SourceHttpClient? metadataHttp,
    CoverLayout layout = CoverLayout.adaptive,
    double textScale = 1,
    bool mirrorEnabled = true,
  }) async {
    if (!tester.testTextInput.isRegistered) {
      tester.testTextInput.register();
      addTearDown(tester.testTextInput.unregister);
    }
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    final preferences = memoryPreferences();
    await preferences.set(BangumiMirrorController.key, mirrorEnabled);
    if (type == MediaType.anime) {
      await preferences.set('anime.calendar.filter', {
        'year': 2020,
        'quarter': 1,
        'tags': ['stale'],
        'minScore': 10,
        'onlyWatching': true,
      });
    }
    final metadata = sources
        .where((source) => source.descriptor.id == 'bangumi-anime')
        .firstOrNull;
    final container = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(db),
        preferencesProvider.overrideWithValue(preferences),
        if (metadataHttp != null)
          sourceHttpClientProvider.overrideWithValue(metadataHttp),
        if (type == MediaType.anime && metadataHttp == null && metadata != null)
          bangumiPublicClientProvider.overrideWithValue(
            _MetadataSearchClient(metadata),
          ),
        sourcesProvider.overrideWith(
          () => _Sources(
            SourceRegistrySnapshot(
              entries: [
                for (final source in sources)
                  SourceEntry(
                    descriptor: source.descriptor,
                    source: source,
                    enabled: true,
                  ),
              ],
              failures: const [],
            ),
          ),
        ),
      ],
    );
    var closed = false;
    Future<void> close() async {
      if (closed) return;
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.runAsync(() async {
        container.dispose();
        await db.close();
      });
      closed = true;
    }

    addTearDown(close);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: AppTheme.light(covers: CoverAppearance(layout: layout)),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(textScale)),
            child: child!,
          ),
          home: SearchPage(
            type: type,
            initialTags: tags,
            initialSourceId: sourceId,
          ),
        ),
      ),
    );
    await advance(tester);
    return close;
  }

  for (final type in [MediaType.manga, MediaType.novel]) {
    testWidgets(
      '${type.name} tag text searches all matching sources and clear cancels late results',
      (tester) async {
        final pending = Completer<List<MediaItem>>();
        final tagged = _TaggedSource(pending, type: type);
        var unrelatedCalls = 0;
        final close = await render(
          tester,
          type,
          [
            tagged,
            _SearchSource('other', type, (_) async {
              unrelatedCalls++;
              return [];
            }),
            _SearchSource('wrong-media', MediaType.anime, (_) async {
              unrelatedCalls++;
              return [];
            }),
          ],
          tags: ['奇幻'],
          sourceId: tagged.id,
        );
        expect(tagged.requests, hasLength(1));
        expect(tagged.requests.single.$1, '奇幻');
        expect(tagged.requests.single.$2, isEmpty);
        expect(tagged.requests.single.$3, 1);
        expect(tagged.owner?.cancelled, isFalse);
        expect(unrelatedCalls, 1);
        await tester.tap(find.byTooltip('清空搜索'));
        await advance(tester);
        expect(tagged.owner?.cancelled, isTrue);
        pending.complete([
          MediaItem(
            sourceId: tagged.id,
            remoteId: 'late',
            type: type,
            title: 'late-tagged-book',
          ),
        ]);
        await advance(tester);
        expect(find.text('late-tagged-book'), findsNothing);
        expect(find.byType(InputChip), findsNothing);
        expect(tagged.requests, hasLength(1));
        expect(unrelatedCalls, 1);
        expect(find.byType(LinearProgressIndicator), findsNothing);
        await close();
      },
    );
  }

  testWidgets('anime results fill the available search viewport', (
    tester,
  ) async {
    _useTestViewport(tester, const Size(1200, 500));
    final close = await render(
      tester,
      MediaType.anime,
      const [],
      metadataHttp: FakeHttpClient((_) async => metadataPage(0, 24)),
    );
    await search(tester, 'keyword');
    final collection = find.byType(MediaItemCollection);
    final page = find.byType(SearchPage);
    expect(
      tester.getBottomRight(collection).dy,
      closeTo(tester.getBottomRight(page).dy, 1),
      reason: 'The result viewport must not stop above a blank lower page.',
    );
    expect(
      find.text('Anime result 23'),
      findsNothing,
      reason: 'Offscreen results must remain lazy.',
    );
    await close();
  });

  for (final scenario in [
    (layout: CoverLayout.adaptive, width: 1200.0, scale: 1.0),
    (layout: CoverLayout.grid, width: 320.0, scale: 2.0),
    (layout: CoverLayout.list, width: 320.0, scale: 2.0),
  ]) {
    testWidgets(
      'anime ${scenario.layout.name} at ${scenario.width} scrolls every result and pagination',
      (tester) async {
        _useTestViewport(
          tester,
          Size(
            scenario.width,
            scenario.layout == CoverLayout.adaptive ? 500 : 1000,
          ),
        );
        final pages = <int>[];
        var failNextPage = true;
        final http = FakeHttpClient((request) async {
          final offset = int.parse(
            Uri.parse(request.url).queryParameters['offset']!,
          );
          pages.add(offset);
          if (offset == 24 && failNextPage) {
            failNextPage = false;
            throw StateError('temporary failure');
          }
          return switch (offset) {
            0 => metadataPage(0, 24),
            24 => metadataPage(24, 29),
            _ => throw StateError('Unexpected offset $offset'),
          };
        });
        final close = await render(
          tester,
          MediaType.anime,
          const [],
          metadataHttp: http,
          layout: scenario.layout,
          textScale: scenario.scale,
        );
        await search(tester, 'keyword');
        final collection = find.byType(MediaItemCollection);
        final scrollable = find.descendant(
          of: collection,
          matching: find.byType(Scrollable),
        );
        Finder result(int index) => find.byWidgetPredicate(
          (widget) =>
              widget is MediaItemCard &&
                  widget.item.remoteId == '${index + 1}' ||
              widget is MediaItemRow && widget.item.remoteId == '${index + 1}',
        );
        Future<void> reach(Finder target) async {
          await tester.scrollUntilVisible(
            target,
            240,
            scrollable: scrollable,
            maxScrolls: 100,
          );
          await advance(tester);
          expect(target.hitTestable(), findsOneWidget);
        }

        expect(result(23), findsNothing);
        for (var index = 0; index < 24; index++) {
          await reach(result(index));
        }
        expect(
          tester.getBottomRight(result(23)).dy,
          lessThanOrEqualTo(tester.getBottomRight(collection).dy),
          reason: 'The final row must fit inside the visible result viewport.',
        );
        await tester.drag(scrollable, const Offset(0, -220));
        await advance(tester);
        expect(pages, [0, 24]);
        final retry = find.widgetWithText(TextButton, '重试本站');
        await reach(retry);
        expect(
          tester
              .widget<MediaItemCollection>(collection)
              .items
              .map((item) => item.remoteId),
          [for (var index = 1; index <= 24; index++) '$index'],
          reason: 'Append failure preserves all earlier results even when the retry row scrolls them offscreen.',
        );
        await tester.tap(retry);
        await advance(tester);
        expect(pages, [0, 24, 24]);
        for (var index = 24; index < 29; index++) {
          await reach(result(index));
        }
        await tester.drag(scrollable, const Offset(0, -220));
        await advance(tester);
        expect(pages, [0, 24, 24]);
        expect(result(28).hitTestable(), findsOneWidget);
        expect(tester.takeException(), isNull);
        await close();
      },
    );
  }

  testWidgets(
    'anime site pagination retries only the failed page and preserves earlier results',
    (tester) async {
      final pages = <int>[];
      var fail = true;
      final close = await render(tester, MediaType.anime, [
        _PagedSearchSource((query, page) async {
          pages.add(page);
          if (page == 2 && fail) {
            fail = false;
            throw StateError('offline');
          }
          return [
            MediaItem(
              sourceId: 'paged-site',
              remoteId: '$page',
              type: MediaType.anime,
              title: 'page $page',
            ),
          ];
        }, id: 'paged-site'),
      ], sourceId: 'paged-site');
      await search(tester, 'name');
      expect(pages, [1]);
      await tester.tap(find.widgetWithText(ListTile, 'paged-site'));
      await advance(tester);
      await tester.drag(find.byType(CustomScrollView), const Offset(0, -220));
      await advance(tester);
      expect(pages, [1, 2]);
      expect(find.text('page 1').hitTestable(), findsOneWidget);
      final retry = find.widgetWithText(TextButton, '重试本站');
      await tester.ensureVisible(retry);
      await advance(tester);
      await tester.tap(retry);
      await advance(tester);
      expect(pages, [1, 2, 2]);
      expect(find.text('page 1').hitTestable(), findsOneWidget);
      expect(find.text('page 2'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await close();
    },
  );

  testWidgets('anime modes isolate metadata and all enabled playback sources', (
    tester,
  ) async {
    if (capture == null) {
      tester.view.physicalSize = const Size(800, 1200);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
    }
    final calls = <String>[];
    final close = await render(tester, MediaType.anime, [
      for (final id in ['bangumi-anime', 'chosen-site', 'other-site'])
        _SearchSource(id, MediaType.anime, (query) async {
          calls.add(id);
          return [
            MediaItem(
              sourceId: id,
              remoteId: 'same-id',
              type: MediaType.anime,
              title: '$id result',
            ),
          ];
        }),
    ], sourceId: 'chosen-site');
    await search(tester, 'unlisted');
    expect(calls.toSet(), {'chosen-site', 'other-site'});
    expect(find.text('chosen-site result'), findsOneWidget);
    expect(find.text('other-site result'), findsOneWidget);
    expect(find.text('资料筛选'), findsNothing);
    await capture?.call('anime-playback-source-results');
    await tester.tap(find.text('Bangumi 搜索'));
    await advance(tester);
    expect(calls.last, 'bangumi-anime');
    expect(find.text('chosen-site result'), findsNothing);
    expect(find.text('有结果'), findsNothing);
    expect(find.text('bangumi-anime result'), findsOneWidget);
    await capture?.call('anime-metadata-results');
    await close();
  });

  testWidgets('only-results view does not interrupt pending sources', (
    tester,
  ) async {
    final late = Completer<List<MediaItem>>();
    SourceRequestCancellation? owner;
    var metadataCalls = 0;
    final close = await render(tester, MediaType.anime, [
      _SearchSource('bangumi-anime', MediaType.anime, (_) async {
        metadataCalls++;
        return [];
      }),
      _SearchSource(
        'custom-site',
        MediaType.anime,
        (query) async => [
          MediaItem(
            sourceId: 'custom-site',
            remoteId: 'site-only',
            type: MediaType.anime,
            title: query,
          ),
        ],
      ),
      _SearchSource('slow-site', MediaType.anime, (_) {
        owner = SourceRequestCancellation.current;
        return late.future;
      }),
      _SearchSource(
        'broken-site',
        MediaType.anime,
        (_) async => throw StateError('offline'),
      ),
      _SearchSource(
        'novel-site',
        MediaType.novel,
        (_) async => throw StateError('must not search novels'),
      ),
    ]);
    await tester.tap(find.text('聚合搜索'));
    await advance(tester);
    await search(tester, '未被Bangumi收录的作品');
    expect(metadataCalls, 0);
    await tester.tap(find.text('有结果'));
    await advance(tester);
    expect(metadataCalls, 0);
    expect(find.text('broken-site'), findsNothing);
    final card = find.byWidgetPredicate(
      (widget) =>
          widget is MediaItemCard && widget.item.remoteId == 'site-only',
    );
    expect(card, findsOneWidget);
    expect(tester.widget<MediaItemCard>(card).item.sourceId, 'custom-site');
    expect(find.text('novel-site'), findsNothing);
    expect(owner?.cancelled, isFalse);
    await capture?.call('anime-mixed-source-states');
    await tester.tap(find.byTooltip('清空搜索'));
    await advance(tester);
    expect(owner?.cancelled, isTrue);
    late.complete([
      const MediaItem(
        sourceId: 'slow-site',
        remoteId: 'late',
        type: MediaType.anime,
        title: 'late-result',
      ),
    ]);
    await advance(tester);
    expect(find.text('late-result'), findsNothing);
    expect(card, findsNothing);
    expect(metadataCalls, 0);
    await close();
  });

  testWidgets('only results keeps a blocked background source visible', (
    tester,
  ) async {
    final response = Completer<List<MediaItem>>();
    final close = await render(tester, MediaType.anime, [
      _SearchSource('blocked-site', MediaType.anime, (_) => response.future),
      _SearchSource('denied-site', MediaType.anime, (_) async {
        throw const SourceException(
          sourceId: 'denied-site',
          type: SourceErrorType.auth,
          message: '站点请求失败（HTTP 403）',
        );
      }),
    ], sourceId: 'blocked-site');
    await search(tester, 'fixture');
    await tester.tap(find.text('有结果'));
    await advance(tester);
    expect(find.text('正在搜索本站…'), findsOneWidget);
    response.completeError(
      const SourceException(
        sourceId: 'blocked-site',
        type: SourceErrorType.permission,
        message: '站点验证阻止了后台读取，请更换来源',
      ),
    );
    await advance(tester);
    expect(find.text('正在搜索本站…'), findsNothing);
    expect(find.textContaining('请更换来源'), findsOneWidget);
    expect(find.text('复制诊断'), findsOneWidget);
    expect(find.text('打开站点验证'), findsNothing);
    expect(find.text('denied-site'), findsNothing);
    await close();
  });

  testWidgets(
    'manual verification retries only the challenged source',
    (tester) async {
      const url = 'https://challenge.test/search?q=fixture';
      var verified = false;
      final http = FakeHttpClient(
        (request) async => request.headers['Cookie'] == 'fixture_session=saved'
            ? const SourceResponse(
                statusCode: 200,
                body:
                    '<div class="item"><a href="/show">Verified show</a></div>',
              )
            : const SourceResponse(
                statusCode: 403,
                body: '',
                headers: {'cf-mitigated': 'challenge'},
              ),
      );
      final source = KazumiSource(
        rule: KazumiRule.parse(
          jsonEncode({
            'api': '10',
            'name': 'Challenge site',
            'version': '1.0',
            'baseURL': 'https://challenge.test/',
            'searchURL': 'https://challenge.test/search?q=@keyword',
            'searchList': '//div[@class="item"]',
            'searchName': './a',
            'searchResult': './a',
            'chapterRoads': '//ul',
            'chapterResult': './li/a',
          }),
        ),
        http: http,
      );
      final opened = <Object?>[];
      final external = <Object?>[];
      const platform = MethodChannel('triomi/platform');
      final windows = defaultTargetPlatform == TargetPlatform.windows;
      final channel = MethodChannel(
        windows ? 'triomi/windows-web-session' : 'triomi/platform',
      );
      const paths = MethodChannel('plugins.flutter.io/path_provider');
      final messenger = tester.binding.defaultBinaryMessenger;
      if (windows) {
        messenger.setMockMethodCallHandler(
          paths,
          (_) async => 'C:/triomi-test',
        );
      }
      Future<Object?> session(MethodCall call) async {
        if (call.method == 'launchExternalUrl') {
          external.add(call.arguments['url']);
          return true;
        }
        if (call.method == (windows ? 'cookies' : 'ruleCookieHeader')) {
          if (call.arguments['url'] == url &&
              (windows || call.arguments['sourceId'] == source.descriptor.id) &&
              verified) {
            return 'fixture_session=saved';
          }
          return null;
        }
        if (call.method != (windows ? 'open' : 'ruleOpenSession')) return null;
        opened.add(call.arguments['url']);
        if (opened.length == 1) return {'ok': true, 'saved': false};
        verified = opened.length == 3;
        return {'ok': true, 'saved': true};
      }

      messenger.setMockMethodCallHandler(channel, session);
      if (windows) messenger.setMockMethodCallHandler(platform, session);
      addTearDown(() {
        messenger.setMockMethodCallHandler(channel, null);
        if (windows) {
          messenger.setMockMethodCallHandler(paths, null);
          messenger.setMockMethodCallHandler(platform, null);
        }
      });
      var unrelatedCalls = 0;
      final close = await render(tester, MediaType.anime, [
        source,
        _SearchSource('other-site', MediaType.anime, (_) async {
          unrelatedCalls++;
          return [];
        }),
      ], sourceId: source.descriptor.id);
      await search(tester, 'fixture');
      await tester.tap(find.text('有结果'));
      await advance(tester);
      final verify = find.text('打开站点验证');
      expect(verify, findsOneWidget);
      await tester.tap(find.text('在浏览器打开'));
      await advance(tester);
      expect(external, ['https://challenge.test']);
      expect(opened, isEmpty);
      expect(http.requests.map((request) => request.url), [url]);
      await tester.tap(verify);
      await advance(tester);
      expect(http.requests.map((request) => request.url), [url]);
      await tester.tap(verify);
      await advance(tester);
      expect(http.requests.map((request) => request.url), [url, url]);
      expect(find.text('本站仍要求验证，请更换来源'), findsOneWidget);
      expect(find.text('正在搜索本站…'), findsNothing);
      expect(find.text('Verified show'), findsNothing);
      await tester.tap(verify);
      await advance(tester);
      expect(opened, [url, url, url]);
      expect(http.requests.map((request) => request.url), [url, url, url]);
      expect(unrelatedCalls, 1);
      expect(find.text('Verified show'), findsOneWidget);
      await close();
    },
    // The USB suite runs in release mode on the actual iOS platform;
    // Flutter only permits platform overrides in debug builds.
    variant: kDebugMode
        ? const TargetPlatformVariant({
            TargetPlatform.android,
            TargetPlatform.iOS,
            TargetPlatform.windows,
          })
        : const DefaultTestVariant(),
  );
  testWidgets(
    'a slow metadata route yields, and subsequent pages stay on the winner',
    (tester) async {
      final slow = Completer<SourceResponse>();
      final http = FakeHttpClient((request) async {
        final uri = Uri.parse(request.url);
        if (uri.host == 'next.bgm.tv') return slow.future;
        expect(uri.host, 'api.bgmapi.com');
        return SourceResponse(
          statusCode: 200,
          body: jsonEncode({
            'data': [
              {
                'id': uri.queryParameters['offset'] == '0' ? 42 : 43,
                'type': 2,
                'name': 'Metadata result',
              },
            ],
            'total': 2,
          }),
        );
      });
      final metadata = BangumiSource(
        rule: SourceRule.parseJson(metadataRuleText),
        http: http,
      );
      var playbackCalls = 0;
      final close = await render(
        tester,
        MediaType.anime,
        [
          metadata,
          _SearchSource('playback-site', MediaType.anime, (_) async {
            playbackCalls++;
            return [];
          }),
        ],
        sourceId: 'bangumi-anime',
        metadataHttp: http,
      );
      await search(tester, 'keyword');
      expect(http.requests, hasLength(1));
      await tester.pump(const Duration(milliseconds: 800));
      await advance(tester);
      expect(http.requests, hasLength(2));
      expect(Uri.parse(http.requests.last.url).host, 'api.bgmapi.com');
      expect(find.text('Metadata result'), findsOneWidget);
      expect(http.requests.first.cancellation!.cancelled, isTrue);
      slow.complete(
        const SourceResponse(
          statusCode: 200,
          body: '{"data":[{"id":90,"type":2,"name":"late primary"}],"total":1}',
        ),
      );
      final body = jsonDecode(http.requests.last.body!) as Map;
      expect(body['keyword'], 'keyword');
      expect(playbackCalls, 0);
      expect(find.text('Metadata result'), findsOneWidget);
      final filter = body['filter'] as Map;
      expect(filter.containsKey('tag'), isFalse);
      expect(filter.containsKey('tags'), isFalse);
      expect(filter.containsKey('air_date'), isFalse);
      expect(filter.containsKey('rating'), isFalse);
      expect(find.text('资料筛选'), findsOneWidget);
      await tester.drag(find.byType(CustomScrollView), const Offset(0, -220));
      await advance(tester);
      final next = http.requests.last;
      expect(Uri.parse(next.url).host, 'api.bgmapi.com');
      expect(Uri.parse(next.url).queryParameters['offset'], '1');
      expect((jsonDecode(next.body!) as Map)['filter'], filter);
      expect((jsonDecode(next.body!) as Map)['keyword'], 'keyword');
      final collection = tester.widget<MediaItemCollection>(
        find.byType(MediaItemCollection),
      );
      expect(collection.items.map((item) => item.remoteId), ['42', '43']);
      await tester.drag(find.byType(CustomScrollView), const Offset(0, -220));
      await advance(tester);
      expect(http.requests, hasLength(3));
      expect(find.text('late primary'), findsNothing);
      expect(find.text('已经到底了'), findsOneWidget);
      await close();
    },
  );

  testWidgets(
    'anime tag-only search sends online filters and cancels when cleared',
    (tester) async {
      final pending = Completer<SourceResponse>();
      final http = FakeHttpClient((_) => pending.future);
      final source = BangumiSource(
        rule: SourceRule.parseJson(metadataRuleText),
        http: http,
      );
      var unrelatedCalls = 0;
      final close = await render(
        tester,
        MediaType.anime,
        [
          source,
          _SearchSource('wrong-media', MediaType.novel, (_) async {
            unrelatedCalls++;
            return [];
          }),
        ],
        tags: ['奇幻'],
        sourceId: source.descriptor.id,
        metadataHttp: http,
        mirrorEnabled: false,
      );
      expect(http.requests, hasLength(1));
      final request = http.requests.single;
      expect(request.method, 'POST');
      final body = jsonDecode(request.body!) as Map<String, dynamic>;
      expect(body['keyword'], '');
      expect((body['filter'] as Map)['tag'], ['奇幻']);
      expect(request.cancellation?.cancelled, isFalse);
      await tester.tap(find.text('资料筛选'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));
      await tester.tap(find.text('重置'));
      await tester.pump();
      await tester.tap(find.text('应用'));
      await tester.pump(const Duration(milliseconds: 250));
      await advance(tester);
      expect(request.cancellation?.cancelled, isTrue);
      pending.complete(
        SourceResponse(
          statusCode: 200,
          body: jsonEncode({
            'data': [
              {'id': 1, 'type': 2, 'name': 'late-anime'},
            ],
            'total': 1,
          }),
        ),
      );
      await advance(tester);
      expect(find.text('late-anime'), findsNothing);
      expect(find.byType(InputChip), findsNothing);
      expect(http.requests, hasLength(1));
      expect(unrelatedCalls, 0);
      expect(find.byType(LinearProgressIndicator), findsNothing);
      await close();
    },
  );

  testWidgets(
    'only-results hides an empty source without submitting a new query',
    (tester) async {
      var calls = 0;
      final close = await render(tester, MediaType.manga, [
        _SearchSource('empty', MediaType.manga, (_) async {
          calls++;
          return [];
        }),
        _SearchSource('found', MediaType.manga, (_) async {
          calls++;
          return [
            const MediaItem(
              sourceId: 'found',
              remoteId: 'book',
              type: MediaType.manga,
              title: '真正的结果',
            ),
          ];
        }),
      ]);
      await search(tester, '韩国');
      expect(find.text('empty'), findsOneWidget);
      await tester.tap(find.text('有结果'));
      await advance(tester);
      expect(find.text('empty'), findsNothing);
      expect(find.text('真正的结果'), findsOneWidget);
      await tester.tap(find.text('全部'));
      await advance(tester);
      expect(find.text('empty'), findsOneWidget);
      expect(calls, 2);
      await close();
    },
  );

  for (final type in [MediaType.manga, MediaType.novel]) {
    testWidgets('${type.name} legacy source sends tags as online keywords', (
      tester,
    ) async {
      final requests = <String>[];
      final close = await render(
        tester,
        type,
        [
          _SearchSource('legacy', type, (query) async {
            requests.add(query);
            return [
              MediaItem(
                sourceId: 'legacy',
                remoteId: 'online',
                type: type,
                title: 'Online result without local tag metadata',
              ),
            ];
          }),
        ],
        tags: ['奇幻'],
        sourceId: 'legacy',
      );
      expect(requests, ['奇幻']);
      expect(
        find.text('Online result without local tag metadata'),
        findsOneWidget,
      );
      await tester.tap(find.byTooltip('清空搜索'));
      await advance(tester);
      expect(requests, ['奇幻']);
      expect(
        find.text('Online result without local tag metadata'),
        findsNothing,
      );
      await close();
    });
  }

  testWidgets('novel search never invokes anime or manga sources', (
    tester,
  ) async {
    final called = <String>[];
    _SearchSource source(String id, MediaType type) =>
        _SearchSource(id, type, (query) async {
          called.add(id);
          return [
            MediaItem(
              sourceId: id,
              remoteId: 'same-id',
              type: type,
              title: '$id-result',
            ),
          ];
        });
    final close = await render(tester, MediaType.novel, [
      source('novel', MediaType.novel),
      source('comic', MediaType.manga),
      source('anime', MediaType.anime),
    ]);
    await search(tester, 'keyword');
    expect(called, ['novel']);
    expect(find.text('novel-result'), findsOneWidget);
    expect(find.text('comic-result'), findsNothing);
    await close();
  });

  testWidgets(
    'novel search scrolls across sources without a nested preview list',
    (tester) async {
      _SearchSource source(String id) => _SearchSource(
        id,
        MediaType.novel,
        (_) async => [
          for (var index = 1; index <= 4; index++)
            MediaItem(
              sourceId: id,
              remoteId: '$index',
              type: MediaType.novel,
              title: '$id-book-$index',
            ),
        ],
      );
      final close = await render(tester, MediaType.novel, [
        source('A'),
        source('B'),
      ]);
      await search(tester, 'book');
      expect(find.byType(ListView), findsOneWidget);
      expect(find.text('A-book-1'), findsOneWidget);
      expect(find.text('A-book-3'), findsNothing);
      await tester.scrollUntilVisible(
        find.text('B'),
        160,
        scrollable: find.byType(Scrollable).last,
      );
      expect(find.text('B').hitTestable(), findsOneWidget);
      await tester.tap(find.text('B'));
      await advance(tester);
      await tester.scrollUntilVisible(
        find.text('B-book-3'),
        140,
        scrollable: find.byType(Scrollable).last,
      );
      expect(find.text('B-book-3').hitTestable(), findsOneWidget);
      await close();
    },
  );

  testWidgets(
    'fast manga source remains usable while another source is pending',
    (tester) async {
      final slow = Completer<List<MediaItem>>();
      final close = await render(tester, MediaType.manga, [
        _SearchSource('slow', MediaType.manga, (_) => slow.future),
        _SearchSource(
          'fast',
          MediaType.manga,
          (_) async => [
            const MediaItem(
              sourceId: 'fast',
              remoteId: '1',
              type: MediaType.manga,
              title: 'available-now',
            ),
          ],
        ),
      ]);
      await search(tester, 'keyword');
      expect(find.text('available-now'), findsOneWidget);
      slow.complete([]);
      await advance(tester);
      await close();
    },
  );

  testWidgets('slow source stays pending until its actual result arrives', (
    tester,
  ) async {
    final pending = Completer<List<MediaItem>>();
    final close = await render(tester, MediaType.manga, [
      _SearchSource('slow', MediaType.manga, (_) => pending.future),
    ]);
    await search(tester, 'keyword');
    await tester.pump(const Duration(seconds: 25));
    expect(find.text('请求超时，可重试本站'), findsNothing);
    pending.complete([
      const MediaItem(
        sourceId: 'slow',
        remoteId: 'late-success',
        type: MediaType.manga,
        title: 'slow-but-valid-result',
      ),
    ]);
    await advance(tester);
    expect(find.text('slow-but-valid-result'), findsOneWidget);
    await close();
  });

  testWidgets('completion of an old query cannot replace a newer result', (
    tester,
  ) async {
    final old = Completer<List<MediaItem>>();
    final close = await render(tester, MediaType.novel, [
      _SearchSource(
        'novel',
        MediaType.novel,
        (query) => query == 'old'
            ? old.future
            : Future.value([
                const MediaItem(
                  sourceId: 'novel',
                  remoteId: 'new',
                  type: MediaType.novel,
                  title: 'new-result',
                ),
              ]),
      ),
    ]);
    await search(tester, 'old');
    await search(tester, 'new');
    expect(find.text('new-result'), findsOneWidget);
    old.complete([
      const MediaItem(
        sourceId: 'novel',
        remoteId: 'old',
        type: MediaType.novel,
        title: 'stale-result',
      ),
    ]);
    await advance(tester);
    expect(find.text('new-result'), findsOneWidget);
    expect(find.text('stale-result'), findsNothing);
    await close();
  });
}

class _MetadataSearchClient extends BangumiPublicClient {
  _MetadataSearchClient(this.provider)
    : super(
        FakeHttpClient(
          (_) async => const SourceResponse(
            statusCode: 500,
            body: 'unexpected transport',
          ),
        ),
      );

  final SearchProvider provider;

  @override
  Future<BangumiPublicPage> search({
    AnimePublicFilter filter = const AnimePublicFilter(),
    int offset = 0,
    int limit = BangumiPublicClient.pageSize,
    String keyword = '',
    BangumiSearchRoute? route,
  }) async {
    final items = await provider.search(
      keyword,
      page: offset ~/ BangumiPublicClient.pageSize + 1,
    );
    return BangumiPublicPage(
      rows: [
        for (final item in items)
          {'id': item.remoteId, 'type': 2, 'name': item.title},
      ],
      nextOffset: offset + items.length,
      hasMore: items.length == limit,
      searchRoute: route ?? BangumiSearchRoute.officialV0,
    );
  }
}

SourceResponse metadataPage(int start, int end) => SourceResponse(
  statusCode: 200,
  body: jsonEncode({
    'total': 29,
    'data': [
      for (var index = start; index < end; index++)
        {'id': index + 1, 'type': 2, 'name': 'Anime result $index'},
    ],
  }),
);

void _useTestViewport(WidgetTester tester, Size size) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  // These layout cases use a synthetic screen, with no device cutout or IME.
  tester.view.padding = const FakeViewPadding();
  tester.view.viewPadding = const FakeViewPadding();
  tester.view.viewInsets = const FakeViewPadding();
  addTearDown(tester.view.reset);
}

Future<void> advance(WidgetTester tester) async {
  for (var index = 0; index < 8; index++) {
    await tester.pump(const Duration(milliseconds: 30));
  }
}

Future<void> search(WidgetTester tester, String query) async {
  final field = find.byType(TextField);
  await tester.tap(field);
  await tester.pump();
  await tester.enterText(field, query);
  expect(tester.widget<TextField>(field).controller!.text, query);
  await tester.tap(find.byTooltip('搜索'));
  await advance(tester);
}

class _Sources extends SourceRegistryController {
  _Sources(this.snapshot);
  final SourceRegistrySnapshot snapshot;
  @override
  Future<SourceRegistrySnapshot> build() async => snapshot;
}

class _SearchSource implements SearchProvider {
  _SearchSource(this.id, this.type, this.call);
  final String id;
  final MediaType type;
  final Future<List<MediaItem>> Function(String) call;
  @override
  SourceDescriptor get descriptor => SourceDescriptor(
    id: id,
    name: id,
    type: type,
    kind: SourceKind.plugin,
    capabilities: const {SourceCapability.search},
  );
  @override
  bool get isReady => true;
  @override
  Future<List<MediaItem>> search(String keyword, {int page = 1}) =>
      call(keyword);
}

class _PagedSearchSource extends _SearchSource {
  _PagedSearchSource(this.searchPage, {String id = 'bangumi-anime'})
    : super(id, MediaType.anime, (_) async => []);

  final Future<List<MediaItem>> Function(String, int) searchPage;

  @override
  Future<List<MediaItem>> search(String keyword, {int page = 1}) =>
      searchPage(keyword, page);
}

class _TaggedSource extends _SearchSource implements TagSearchProvider {
  _TaggedSource(this.pending, {MediaType type = MediaType.novel})
    : super('tagged', type, (_) async => []);
  final Completer<List<MediaItem>> pending;
  final requests = <(String, List<String>, int)>[];
  SourceRequestCancellation? owner;
  @override
  Future<List<MediaItem>> search(String keyword, {int page = 1}) {
    requests.add((keyword, const [], page));
    owner = SourceRequestCancellation.current;
    return pending.future;
  }

  @override
  Future<List<SearchTag>> searchTags() async => const [
    SearchTag(id: 'fantasy', label: '奇幻'),
  ];
  @override
  Future<List<MediaItem>> searchTagged(
    String keyword, {
    required List<String> tags,
    int page = 1,
  }) {
    requests.add((keyword, List.of(tags), page));
    owner = SourceRequestCancellation.current;
    return pending.future;
  }
}
