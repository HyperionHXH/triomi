import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:triomi/core/db/app_database.dart';
import 'package:triomi/core/db/database_provider.dart';
import 'package:triomi/core/models/chapter.dart';
import 'package:triomi/core/models/media_item.dart';
import 'package:triomi/core/models/media_type.dart';
import 'package:triomi/core/models/source_descriptor.dart';
import 'package:triomi/core/models/source_metadata.dart';
import 'package:triomi/core/router/app_router.dart';
import 'package:triomi/core/source/kazumi_source.dart';
import 'package:triomi/core/source/source_api.dart';
import 'package:triomi/core/source/source_providers.dart';
import 'package:triomi/core/source/source_registry.dart';
import 'package:triomi/core/storage/preferences.dart';
import 'package:triomi/core/storage/secure_store.dart';
import 'package:triomi/features/detail/anime_source_sheet.dart';
import 'package:triomi/features/library/data/anime_identity_repository.dart';
import 'package:triomi/features/player/player_page.dart';

import 'fixtures/fake_preferences.dart';
import 'fixtures/test_database.dart';

const item = MediaItem(
  sourceId: 'metadata',
  remoteId: '1',
  type: MediaType.anime,
  title: '原名',
  url: 'https://example.test/1',
);

class TestSource implements SearchProvider, DetailProvider, ContentProvider {
  TestSource(
    this.id,
    this.searcher, {
    this.playable = true,
    this.chapterList,
    this.detailAction,
    this.playUrl,
  });
  final String id;
  final Future<List<MediaItem>> Function(String) searcher;
  final bool playable;
  final List<Chapter>? chapterList;
  final Future<void> Function()? detailAction;
  final String? playUrl;
  @override
  SourceDescriptor get descriptor => SourceDescriptor(
    id: id,
    name: id,
    type: MediaType.anime,
    kind: SourceKind.plugin,
    capabilities: {
      SourceCapability.search,
      SourceCapability.detail,
      if (playable) SourceCapability.content,
    },
  );
  @override
  bool get isReady => true;
  @override
  Future<List<MediaItem>> search(String keyword, {int page = 1}) =>
      searcher(keyword);
  @override
  Future<MediaItem> detail(MediaItem item) async {
    await detailAction?.call();
    return item;
  }

  @override
  Future<List<Chapter>> chapters(MediaItem item) async =>
      chapterList ?? [Chapter(sourceId: id, remoteId: '1', title: '第1话')];
  @override
  Future<ChapterContent> content(Chapter chapter) async => ChapterContent(
    playSources: [PlaySource(name: chapter.title, url: playUrl!)],
  );
  MediaItem result(String title) => MediaItem(
    sourceId: id,
    remoteId: title,
    type: MediaType.anime,
    title: title,
    url: 'https://example.test/$title',
  );
}

late AppDatabase testDb;

SourceRegistrySnapshot _snapshot(List<(TestSource, bool)> sources) =>
    SourceRegistrySnapshot(
      entries: [
        for (final (source, enabled) in sources)
          SourceEntry(
            descriptor: source.descriptor,
            source: source,
            enabled: enabled,
          ),
      ],
      failures: const [],
    );

class StubSources extends SourceRegistryController {
  StubSources(this.snapshot);
  SourceRegistrySnapshot snapshot;
  @override
  Future<SourceRegistrySnapshot> build() async => snapshot;

  void replace(SourceRegistrySnapshot next) {
    snapshot = next;
    state = AsyncValue.data(next);
  }
}

Widget _app(
  List<(TestSource, bool)> sources,
  Widget home, {
  StubSources? controller,
}) => ProviderScope(
  overrides: [
    databaseProvider.overrideWithValue(testDb),
    sourcesProvider.overrideWith(
      () => controller ?? StubSources(_snapshot(sources)),
    ),
  ],
  child: MaterialApp(home: home),
);

Widget pickerHarness(
  List<(TestSource, bool)> sources, {
  StubSources? controller,
  required ValueChanged<PlayerArgs?> onSelected,
}) => _app(
  sources,
  Scaffold(
    body: Builder(
      builder: (context) => TextButton(
        onPressed: () async {
          onSelected(await showAnimeSources(context, item));
        },
        child: const Text('打开来源'),
      ),
    ),
  ),
  controller: controller,
);

Future<void> pumpUntil(
  WidgetTester tester,
  bool Function() complete, {
  int attempts = 300,
}) async {
  for (var attempt = 0; attempt < attempts && !complete(); attempt++) {
    await tester.pump(const Duration(milliseconds: 10));
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 1)),
    );
  }
  expect(complete(), isTrue);
}

Future<void> openSheet(WidgetTester tester) async {
  await tester.tap(find.text('打开来源'));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
  await tester.pump();
}

void main() {
  setUp(() => testDb = openTestDatabase());
  tearDown(() async {
    await testDb.close();
  });
  testWidgets('只搜索已启用且可播放的来源，单站失败不影响其他来源', (tester) async {
    late TestSource good;
    good = TestSource('可用站', (_) async => [good.result('匹配作品')]);
    var excludedRequests = 0;
    final disabled = TestSource('停用站', (_) async {
      excludedRequests++;
      return [];
    });
    final metadata = TestSource('资料站', (_) async {
      excludedRequests++;
      return [];
    }, playable: false);
    final failed = TestSource('失败站', (_) async => throw StateError('offline'));
    await tester.pumpWidget(
      pickerHarness([
        (good, true),
        (failed, true),
        (disabled, false),
        (metadata, true),
      ], onSelected: (_) {}),
    );
    await openSheet(tester);
    await pumpUntil(
      tester,
      () =>
          find.text('匹配作品').evaluate().isNotEmpty &&
          find.text('搜索失败').evaluate().isNotEmpty,
    );
    expect(find.text('匹配作品'), findsOneWidget);
    expect(find.text('可用站'), findsOneWidget);
    expect(excludedRequests, 0);
    expect(find.text('停用站'), findsNothing);
    expect(find.text('资料站'), findsNothing);
    await tester.tap(find.text('失败站'));
    await tester.pumpAndSettle();
    expect(find.textContaining('offline'), findsOneWidget);
  });

  for (final (sameMedia, ambiguous) in [
    (true, false),
    (false, false),
    (false, true),
  ]) {
    testWidgets('换源续播：同一视频=$sameMedia，集数不唯一=$ambiguous', (tester) async {
      tester.view.physicalSize = const Size(440, 900);
      tester.view.devicePixelRatio = 1;
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      const platform = MethodChannel('triomi/platform');
      final channels = <MethodChannel>[];
      final opened = <Map<Object?, Object?>>[];
      final containing = <String>[
        'https://example.test/program.mp4',
        'https://example.test/other.mp4',
      ];
      final from = TestSource(
        'old',
        (_) async => [],
        playUrl: containing.first,
      );
      late final TestSource to;
      to = TestSource(
        'new',
        (_) async => [to.result('新站作品')],
        playUrl: sameMedia ? containing.first : containing.last,
        chapterList: [
          const Chapter(sourceId: 'new', remoteId: '1', title: '第1集'),
          const Chapter(
            sourceId: 'new',
            remoteId: 'sp',
            title: '第7集 · 总集篇',
            number: 7,
          ),
          Chapter(
            sourceId: 'new',
            remoteId: 'generated',
            title: '第7集',
            volumeTitle: '未标注线路',
            number: 7,
            sourceMetadata: SourceMetadata({
              Chapter.generatedEpisodeTitle: true,
            }),
          ),
          const Chapter(sourceId: 'new', remoteId: '7', title: '第7集'),
          if (ambiguous)
            const Chapter(
              sourceId: 'new',
              remoteId: 'alt7',
              title: 'EP 7',
              volumeTitle: '备用',
            ),
        ],
      );
      final router = GoRouter(
        initialLocation: AppRoutes.player,
        routes: [
          GoRoute(
            path: AppRoutes.player,
            builder: (_, state) {
              final args =
                  (state.extra as PlayerArgs?) ??
                  PlayerArgs(
                    item: from.result('原作品'),
                    chapters: const [
                      Chapter(sourceId: 'old', remoteId: '7', title: '第7集'),
                    ],
                    initialIndex: 0,
                  );
              return PlayerPage(key: ObjectKey(state.extra), args: args);
            },
          ),
        ],
      );
      messenger.setMockMethodCallHandler(platform, (_) async => null);
      messenger.setMockMethodCallHandler(SystemChannels.platform_views, (
        call,
      ) async {
        if (call.method == 'create') {
          final channel = MethodChannel(
            'triomi/native-video/${(call.arguments as Map)['id']}',
          );
          channels.add(channel);
          messenger.setMockMethodCallHandler(channel, (call) async {
            if (call.method == 'setUrl') {
              opened.add(Map.of(call.arguments as Map));
            }
            return null;
          });
        }
        return null;
      });
      addTearDown(() async {
        await tester.pumpWidget(const SizedBox());
        await tester.pump(const Duration(seconds: 6));
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 1)),
        );
        await tester.pump();
        router.dispose();
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
        messenger.setMockMethodCallHandler(platform, null);
        messenger.setMockMethodCallHandler(SystemChannels.platform_views, null);
        for (final channel in channels) {
          messenger.setMockMethodCallHandler(channel, null);
        }
      });
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            databaseProvider.overrideWithValue(testDb),
            sourcesProvider.overrideWith(
              () => StubSources(_snapshot([(from, true), (to, true)])),
            ),
            preferencesProvider.overrideWithValue(memoryPreferences()),
            secureStoreProvider.overrideWithValue(MemorySecureStore()),
          ],
          child: MaterialApp.router(routerConfig: router),
        ),
      );
      await pumpUntil(tester, () => opened.isNotEmpty);
      await messenger.handlePlatformMessage(
        channels.last.name,
        const StandardMethodCodec().encodeMethodCall(
          const MethodCall('prepared', {
            'position': 71000,
            'duration': 120000,
            'bufferedPosition': 90000,
            'playing': false,
          }),
        ),
        (_) {},
      );
      await tester.pump();
      await tester.tap(find.byTooltip('更换来源'));
      await pumpUntil(
        tester,
        () => find.text('新站作品').hitTestable().evaluate().isNotEmpty,
      );
      await tester.tap(find.text('新站作品').hitTestable());
      if (ambiguous) {
        await pumpUntil(
          tester,
          () => find.text('原剧集：第7集').evaluate().isNotEmpty,
        );
        expect(opened, hasLength(1), reason: '不应播放第一集或任意一条线路');
        await tester.tap(find.widgetWithText(OutlinedButton, '第7集'));
      }
      await pumpUntil(tester, () => opened.length > 1);
      expect(opened.last['title'], '新站作品 · 第7集');
      expect(opened.last['startMilliseconds'], sameMedia ? 71000 : 0);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(milliseconds: 1));
    }, variant: const TargetPlatformVariant({TargetPlatform.android}));
  }

  testWidgets('首个有结果的来源自动预览，其余来源保持收起', (tester) async {
    final empty = TestSource('空站', (_) async => []);
    late TestSource second;
    second = TestSource('有结果站', (_) async => [second.result('第二条')]);
    await tester.pumpWidget(
      pickerHarness([(empty, true), (second, true)], onSelected: (_) {}),
    );
    await openSheet(tester);
    await pumpUntil(tester, () => find.text('第二条').evaluate().isNotEmpty);
    expect(find.text('第二条'), findsOneWidget);
    expect(find.text('空站'), findsOneWidget);
    expect(find.text('有结果站'), findsOneWidget);
  });

  testWidgets('点击站点结果立即交接作品，不在选源面板读取目录', (tester) async {
    var requests = 0;
    late TestSource source;
    source = TestSource(
      '站点',
      (_) async => [source.result('第二季候选')],
      detailAction: () async {
        requests++;
      },
    );
    final selections = <PlayerArgs>[];
    await tester.pumpWidget(
      pickerHarness(
        [(source, true)],
        onSelected: (value) {
          if (value != null) selections.add(value);
        },
      ),
    );
    await openSheet(tester);
    await pumpUntil(tester, () => find.text('第二季候选').evaluate().isNotEmpty);
    final result = find.text('第二季候选');
    await tester.tap(result);
    await tester.tap(result, warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(selections.single.item.remoteId, '第二季候选');
    expect(selections.single.item.sourceId, source.id);
    expect(requests, 0);
    expect(find.byType(AnimeSourceSheet), findsNothing);
    expect(await AnimeIdentityRepository(testDb).links(item), isEmpty);
  });

  testWidgets('每个来源只预览首条，展开后可见全部并可收起', (tester) async {
    late TestSource source;
    source = TestSource(
      '站点',
      (_) async => [for (var i = 1; i <= 6; i++) source.result('候选$i')],
    );
    await tester.pumpWidget(
      pickerHarness([(source, true)], onSelected: (_) {}),
    );
    await openSheet(tester);
    await pumpUntil(tester, () => find.text('候选1').evaluate().isNotEmpty);
    expect(find.text('候选1'), findsOneWidget);
    expect(find.text('候选2'), findsNothing);
    await tester.tap(find.text('展开全部 6 个结果'));
    await tester.pumpAndSettle();
    expect(find.text('候选6'), findsOneWidget);
    await tester.ensureVisible(find.text('收起全部 6 个结果'));
    await tester.tap(find.text('收起全部 6 个结果'));
    await tester.pumpAndSettle();
    expect(find.text('候选2'), findsNothing);
    expect(find.text('候选1'), findsOneWidget);
  });

  testWidgets('不再显示最近使用，但保留已存来源关联', (tester) async {
    final available = TestSource('可用站', (_) async => []);
    final other = TestSource('另一站', (_) async => []);
    final repo = AnimeIdentityRepository(testDb);
    await repo.confirm(item, available.result('旧作品'));
    await repo.confirm(item, other.result('另一作品'));
    await tester.pumpWidget(
      pickerHarness([(available, true)], onSelected: (_) {}),
    );
    await openSheet(tester);
    await pumpUntil(tester, () => find.text('可用站').evaluate().isNotEmpty);
    expect(find.textContaining('最近使用'), findsNothing);
    expect(find.byType(TextField), findsNothing);
    expect(
      (await repo.links(item)).map((link) => link.sourceId),
      containsAll([available.id, other.id]),
    );
  });

  testWidgets('慢站不阻塞已返回结果，完成后清除搜索状态', (tester) async {
    final slow = Completer<List<MediaItem>>();
    late TestSource fast;
    fast = TestSource('快站', (_) async => [fast.result('快匹配')]);
    final slowSource = TestSource('慢站', (_) => slow.future);
    await tester.pumpWidget(
      pickerHarness([(fast, true), (slowSource, true)], onSelected: (_) {}),
    );
    await openSheet(tester);
    await pumpUntil(tester, () => find.text('快匹配').evaluate().isNotEmpty);
    expect(find.text('搜索中'), findsOneWidget);
    slow.complete([slowSource.result('慢匹配')]);
    await pumpUntil(tester, () => find.text('搜索中').evaluate().isEmpty);
    await tester.tap(find.text('慢站'));
    await tester.pumpAndSettle();
    expect(find.text('慢匹配'), findsOneWidget);
  });

  testWidgets('慢站占满并发时排队来源保持排队，超时后继续搜索', (tester) async {
    tester.view.physicalSize = const Size(800, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final hangs = <Completer<List<MediaItem>>>[];
    final sources = <TestSource>[];
    for (var index = 1; index <= 4; index++) {
      final hang = Completer<List<MediaItem>>();
      hangs.add(hang);
      sources.add(TestSource('慢站$index', (_) => hang.future));
    }
    late TestSource queued;
    queued = TestSource('排队站', (_) async => [queued.result('排队匹配')]);
    await tester.pumpWidget(
      pickerHarness([
        for (final source in sources) (source, true),
        (queued, true),
      ], onSelected: (_) {}),
    );
    await openSheet(tester);
    await pumpUntil(tester, () => find.text('排队中').evaluate().isNotEmpty);
    expect(find.text('搜索中'), findsNWidgets(4));
    await tester.pump(const Duration(seconds: 31));
    await pumpUntil(tester, () => find.text('排队匹配').evaluate().isNotEmpty);
    expect(find.text('搜索失败'), findsNWidgets(4));
    expect(find.text('排队中'), findsNothing);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    await tester.tap(find.text('慢站1'));
    await tester.pumpAndSettle();
    expect(find.textContaining('搜索来源超时'), findsOneWidget);
    for (final hang in hangs) {
      if (!hang.isCompleted) hang.complete([]);
    }
    await tester.pump();
  });

  testWidgets('已保存的本站别名用于首次搜索和保存', (tester) async {
    final queries = <String>[];
    late TestSource source;
    source = TestSource('站点', (query) {
      queries.add(query);
      return Future.value([source.result('匹配 $query')]);
    });
    final repo = AnimeIdentityRepository(testDb);
    await repo.saveAlias(item, source.id, '旧别名');
    await tester.pumpWidget(
      pickerHarness([(source, true)], onSelected: (_) {}),
    );
    await openSheet(tester);
    await pumpUntil(tester, () => find.text('匹配 旧别名').evaluate().isNotEmpty);
    expect(queries, ['旧别名']);
    await tester.tap(find.byTooltip('站点 的更多操作'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('保存本站别名'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '新别名');
    await tester.tap(find.text('保存并搜索'));
    await pumpUntil(tester, () => find.text('匹配 新别名').evaluate().isNotEmpty);
    expect(queries.last, '新别名');
    expect((await repo.links(item)).single.alias, '新别名');
  });

  testWidgets('站点重试失败后不会留下可点击的旧作品', (tester) async {
    var calls = 0;
    late TestSource source;
    source = TestSource('站点', (_) async {
      if (++calls == 1) return [source.result('旧作品'), source.result('旧作品')];
      throw StateError('重试请求失败');
    });
    await tester.pumpWidget(
      pickerHarness([(source, true)], onSelected: (_) {}),
    );
    await openSheet(tester);
    await pumpUntil(tester, () => find.text('旧作品').evaluate().isNotEmpty);
    expect(find.text('1 个结果'), findsOneWidget);
    await tester.tap(find.byTooltip('站点 的更多操作'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('重试'));
    await tester.pumpAndSettle();
    expect(find.textContaining('重试请求失败'), findsOneWidget);
    expect(find.text('旧作品'), findsNothing);
  });

  testWidgets('重试沿用本站别名并忽略旧请求的晚到结果', (tester) async {
    final old = Completer<List<MediaItem>>();
    final queries = <String>[];
    late TestSource source;
    source = TestSource('站点', (query) {
      queries.add(query);
      return queries.length == 1
          ? old.future
          : Future.value([source.result('匹配 $query')]);
    });
    await AnimeIdentityRepository(testDb).saveAlias(item, source.id, '旧别名');
    await tester.pumpWidget(
      pickerHarness([(source, true)], onSelected: (_) {}),
    );
    await openSheet(tester);
    await pumpUntil(tester, () => queries.isNotEmpty);
    await tester.tap(find.byTooltip('站点 的更多操作'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('重试'));
    await pumpUntil(tester, () => find.text('匹配 旧别名').evaluate().isNotEmpty);
    await tester.pump(const Duration(milliseconds: 400));
    expect(queries, ['旧别名', '旧别名']);
    old.complete([source.result('过期匹配')]);
    await tester.pumpAndSettle();
    expect(find.text('过期匹配'), findsNothing);
    expect(find.text('匹配 旧别名'), findsOneWidget);
  });

  testWidgets('需要验证时在折叠菜单和展开结果中均可打开验证', (tester) async {
    final source = TestSource(
      '站点',
      (_) async => throw const KazumiVerificationRequired(
        '站点',
        'https://example.test/verify',
      ),
    );
    await tester.pumpWidget(
      pickerHarness([(source, true)], onSelected: (_) {}),
    );
    await openSheet(tester);
    await pumpUntil(tester, () => find.text('需要验证').evaluate().isNotEmpty);
    await tester.tap(find.byTooltip('站点 的更多操作'));
    await tester.pumpAndSettle();
    expect(find.text('保存本站别名'), findsOneWidget);
    expect(find.text('重试'), findsOneWidget);
    expect(find.text('打开站点验证'), findsOneWidget);
    await tester.tapAt(const Offset(2, 2));
    await tester.pumpAndSettle();
    await tester.tap(find.text('站点'));
    await tester.pumpAndSettle();
    expect(find.text('需要网站验证'), findsOneWidget);
    expect(find.text('打开站点验证'), findsOneWidget);
  });
}
