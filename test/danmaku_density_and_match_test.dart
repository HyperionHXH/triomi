import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:triomi/core/db/database_provider.dart';
import 'package:triomi/core/models/chapter.dart';
import 'package:triomi/core/models/media_item.dart';
import 'package:triomi/core/models/media_type.dart';
import 'package:triomi/core/source/bangumi_public_client.dart';
import 'package:triomi/core/storage/preferences.dart';
import 'package:triomi/core/storage/secure_store.dart';
import 'package:triomi/features/library/data/library_providers.dart';
import 'package:triomi/features/player/danmaku_settings_page.dart';
import 'package:triomi/features/player/danmaku_sources_panel.dart';
import 'package:triomi/features/player/data/danmaku_density.dart';
import 'package:triomi/features/player/data/danmaku_settings.dart';
import 'package:triomi/features/player/data/hybrid_danmaku_client.dart';
import 'package:triomi/features/player/data/hybrid_danmaku_models.dart';

import 'fixtures/fake_http_client.dart';
import 'fixtures/fake_preferences.dart';
import 'fixtures/test_database.dart';

class _EmptyDanmakuClient extends HybridDanmakuClient {
  _EmptyDanmakuClient()
    : this._(
        FakeHttpClient((_) async => throw StateError('No real HTTP in tests')),
      );

  _EmptyDanmakuClient._(FakeHttpClient http)
    : super(http: http, bangumi: BangumiPublicClient(http));
  @override
  Future<List<DanmakuEpisodeChoice>> animekoEpisodes(String subjectId) async =>
      const [];

  @override
  Future<List<DanmakuEpisodeChoice>> bilibiliEpisodes(String reference) async =>
      const [];

  @override
  Future<List<DanmakuEpisodeChoice>> bilibiliEpisodesForSubject(
    String subjectId,
  ) async => const [];

  @override
  Future<List<DanmakuEpisodeChoice>> gamerEpisodes(String reference) async =>
      const [];

  @override
  Future<List<DanmakuEpisodeChoice>> gamerEpisodesForSubject(
    String subjectId,
  ) async => const [];

  @override
  Future<List<DanmakuComment>> comments(DanmakuEpisodeChoice episode) async =>
      const [];
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('buildDanmakuDensityBuckets uses fixed buckets and shifted times', () {
    expect(
      buildDanmakuDensityBuckets(const [
        DanmakuComment(time: 10, text: 'a'),
      ], Duration.zero),
      isEmpty,
    );
    expect(
      buildDanmakuDensityBuckets(const [], const Duration(seconds: 60)),
      isEmpty,
    );
    final buckets = buildDanmakuDensityBuckets(const [
      DanmakuComment(time: -1, text: 'before'),
      DanmakuComment(time: 0, text: 'start'),
      DanmakuComment(time: 30, text: 'mid1'),
      DanmakuComment(time: 30.2, text: 'mid2'),
      DanmakuComment(time: 60, text: 'end'),
      DanmakuComment(time: 65, text: 'after'),
    ], const Duration(seconds: 60));
    expect(buckets, hasLength(danmakuDensityBucketCount));
    expect(buckets[0], closeTo(0.5, 0.001));
    expect(buckets[30], 1.0);
    expect(buckets[danmakuDensityBucketCount - 1], closeTo(0.5, 0.001));
    expect(buckets[10], 0.0);
  });

  testWidgets(
    'player danmaku panel has one source-match deep link without global switches',
    (tester) async {
      final prefs = memoryPreferences();
      final container = ProviderContainer(
        overrides: [preferencesProvider.overrideWithValue(prefs)],
      );
      addTearDown(container.dispose);
      var tapped = 0;
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            home: Scaffold(
              body: DanmakuSettingsPanel(
                onCalibrate: () {},
                onLocal: () {},
                onSources: () => tapped++,
              ),
            ),
          ),
        ),
      );
      expect(find.text('屏蔽类型'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilterChip, '滚动'));
      await tester.pump();
      expect(container.read(danmakuSettingsProvider).showScroll, isFalse);
      expect(
        tester
            .widget<FilterChip>(find.widgetWithText(FilterChip, '滚动'))
            .selected,
        isTrue,
      );
      expect(find.text('来源匹配'), findsNothing);
      await tester.tap(find.byTooltip('更多弹幕选项'));
      await tester.pumpAndSettle();
      expect(find.text('来源匹配'), findsOneWidget);
      expect(find.text('时间校准'), findsOneWidget);
      expect(find.text('本地弹幕'), findsOneWidget);
      expect(find.text('关键词屏蔽'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(TabBarView),
          matching: find.text('弹幕切换'),
        ),
        findsNothing,
      );
      expect(find.text('BiliBili'), findsNothing);
      expect(find.text('恢复默认设置'), findsNothing);
      await tester.tap(find.text('来源匹配'));
      expect(tapped, 1);
    },
  );

  testWidgets(
    'global danmaku match pins most recently played episode without duplicates and keeps calibration out',
    (tester) async {
      final db = openTestDatabase();
      final prefs = memoryPreferences();
      final container = ProviderContainer(
        overrides: [
          databaseProvider.overrideWithValue(db),
          preferencesProvider.overrideWithValue(prefs),
          secureStoreProvider.overrideWithValue(MemorySecureStore()),
          hybridDanmakuClientProvider.overrideWithValue(_EmptyDanmakuClient()),
        ],
      );
      addTearDown(() async {
        await tester.pumpWidget(const SizedBox());
        container.dispose();
        await db.close();
      });

      const itemA = MediaItem(
        sourceId: 's1',
        remoteId: 'a1',
        title: 'Anime Alpha',
        type: MediaType.anime,
      );
      const ep1 = Chapter(sourceId: 's1', remoteId: 'ep1', title: '第 1 集');
      const ep2 = Chapter(sourceId: 's1', remoteId: 'ep2', title: '第 2 集');

      final library = container.read(libraryRepositoryProvider);
      await tester.runAsync(() async {
        await library.cacheItem(itemA);
        await library.saveChapters(
          itemSourceId: itemA.sourceId,
          itemRemoteId: itemA.remoteId,
          chapters: const [ep1, ep2],
        );
        await library.recordHistory(
          sourceId: itemA.sourceId,
          remoteId: itemA.remoteId,
          chapter: ep1,
          position: 12,
        );
        await library.recordHistory(
          sourceId: itemA.sourceId,
          remoteId: itemA.remoteId,
          chapter: ep2,
          position: 24,
        );
      });

      // Pin ep1 as the actively/most recently played episode; it must appear
      // once at the top above ep2 without duplicating ep1.
      container
          .read(recentDanmakuEpisodeProvider.notifier)
          .record(
            const RecentDanmakuEpisode(
              item: itemA,
              chapter: ep1,
              chapters: [ep1, ep2],
            ),
          );

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(home: DanmakuSettingsPage()),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('弹幕切换'));
      await tester.pumpAndSettle();

      expect(find.text('第 1 集'), findsOneWidget);
      expect(find.text('第 2 集'), findsOneWidget);
      final ep1Rect = tester.getRect(find.text('第 1 集'));
      final ep2Rect = tester.getRect(find.text('第 2 集'));
      expect(ep1Rect.top, lessThan(ep2Rect.top));

      await tester.tap(find.text('第 1 集'));
      await tester.pumpAndSettle();
      expect(find.byType(DanmakuSourcesPanel), findsOneWidget);
      expect(find.text('调整偏移'), findsNothing);
      expect(find.text('B站官方链接纠正'), findsOneWidget);
    },
  );
}
