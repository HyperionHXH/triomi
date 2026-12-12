import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:triomi/core/db/database_provider.dart';
import 'package:triomi/core/models/chapter.dart';
import 'package:triomi/core/models/media_item.dart';
import 'package:triomi/core/models/media_type.dart';
import 'package:triomi/features/history/history_page.dart';
import 'package:triomi/features/library/data/library_repository.dart';
import 'package:triomi/features/library/data/reading_progress.dart';

import 'fixtures/test_database.dart';

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 10; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 15)),
    );
    await tester.pump(const Duration(milliseconds: 60));
  }
}

void main() {
  testWidgets('tabs switch type and keep an independent query per type', (
    tester,
  ) async {
    final db = openTestDatabase();
    final library = LibraryRepository(db);
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.runAsync(db.close);
    });
    const titles = {
      MediaType.anime: 'Anime work',
      MediaType.manga: 'Manga work',
      MediaType.novel: 'Novel work',
    };
    await tester.runAsync(() async {
      for (final type in MediaType.values) {
        final item = MediaItem(
          sourceId: 'source-${type.name}',
          remoteId: 'work',
          type: type,
          title: titles[type]!,
        );
        await library.cacheItem(item);
        await library.recordHistory(
          sourceId: item.sourceId,
          remoteId: item.remoteId,
          chapter: Chapter(
            sourceId: item.sourceId,
            remoteId: 'chapter',
            title: '${type.name} chapter',
          ),
          position: 1,
        );
      }
    });
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          readingProgressProvider.overrideWith(
            (ref) => Stream.value(
              const <
                (String, String, String, String),
                ChapterReadingProgress
              >{},
            ),
          ),
        ],
        child: const MaterialApp(home: HistoryPage()),
      ),
    );
    await _settle(tester);
    expect(find.text('Anime work'), findsOneWidget);
    expect(find.text('Manga work'), findsNothing);
    expect(find.text('Novel work'), findsNothing);

    await tester.enterText(find.byType(TextField), ' missing ');
    await _settle(tester);
    expect(find.text('没有匹配的作品'), findsOneWidget);
    expect(find.text('Anime work'), findsNothing);

    await tester.tap(find.text('漫画'));
    await _settle(tester);
    // 每种类型保留各自的搜索词，切换后新类型从空查询开始。
    expect(find.text('Manga work'), findsOneWidget);
    expect(find.text('Anime work'), findsNothing);
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller!.text,
      isEmpty,
    );

    await tester.enterText(find.byType(TextField), 'missing');
    await _settle(tester);
    expect(find.text('没有匹配的作品'), findsOneWidget);
    expect(find.text('Manga work'), findsNothing);

    await tester.enterText(find.byType(TextField), 'Manga');
    await _settle(tester);
    expect(find.text('Manga work'), findsOneWidget);
    expect(find.text('没有匹配的作品'), findsNothing);

    await tester.tap(find.text('追番'));
    await _settle(tester);
    expect(find.text('Anime work'), findsNothing);
    expect(find.text('没有匹配的作品'), findsOneWidget);
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller!.text,
      ' missing ',
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('clearing history removes only the selected media type', (
    tester,
  ) async {
    final db = openTestDatabase();
    final library = LibraryRepository(db);
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.runAsync(db.close);
    });
    await tester.runAsync(() async {
      for (final type in [MediaType.anime, MediaType.manga]) {
        final item = MediaItem(
          sourceId: 'source-${type.name}',
          remoteId: 'work',
          type: type,
          title: '${type.name} kept?',
        );
        await library.cacheItem(item);
        await library.recordHistory(
          sourceId: item.sourceId,
          remoteId: item.remoteId,
          chapter: Chapter(
            sourceId: item.sourceId,
            remoteId: 'chapter',
            title: '${type.name} chapter',
          ),
          position: 1,
        );
      }
    });
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          readingProgressProvider.overrideWith(
            (ref) => Stream.value(
              const <
                (String, String, String, String),
                ChapterReadingProgress
              >{},
            ),
          ),
        ],
        child: const MaterialApp(home: HistoryPage()),
      ),
    );
    await _settle(tester);
    expect(find.text('anime kept?'), findsOneWidget);

    await tester.tap(find.byTooltip('清空历史'));
    await _settle(tester);
    expect(find.textContaining('全部追番历史'), findsOneWidget);
    await tester.tap(find.text('清空'));
    await _settle(tester);
    expect(find.text('anime kept?'), findsNothing);
    expect(find.text('还没有阅读记录'), findsOneWidget);

    await tester.tap(find.text('漫画'));
    await _settle(tester);
    expect(find.text('manga kept?'), findsOneWidget);
    expect(
      await tester.runAsync(() => library.recentHistory(type: MediaType.manga)),
      hasLength(1),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('completed chapters fade and progress stays exact', (
    tester,
  ) async {
    final db = openTestDatabase();
    final library = LibraryRepository(db);
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.runAsync(db.close);
    });
    final item = const MediaItem(
      sourceId: 'source-manga',
      remoteId: 'work',
      type: MediaType.manga,
      title: 'Manga work',
    );
    const done = Chapter(
      sourceId: 'source-manga',
      remoteId: 'done',
      title: 'Done chapter',
      sortIndex: 0,
    );
    const partial = Chapter(
      sourceId: 'source-manga',
      remoteId: 'partial',
      title: 'Partial chapter',
      sortIndex: 1,
    );
    await tester.runAsync(() async {
      await library.cacheItem(item);
      await library.recordHistory(
        sourceId: item.sourceId,
        remoteId: item.remoteId,
        chapter: done,
        position: 20,
        totalUnits: 20,
        isComplete: true,
      );
      await library.recordHistory(
        sourceId: item.sourceId,
        remoteId: item.remoteId,
        chapter: partial,
        position: 3,
        totalUnits: 20,
      );
    });
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          readingProgressProvider.overrideWith(
            (ref) => Stream.value(
              const <
                (String, String, String, String),
                ChapterReadingProgress
              >{},
            ),
          ),
        ],
        child: const MaterialApp(home: HistoryPage(type: MediaType.manga)),
      ),
    );
    await _settle(tester);
    expect(find.text('Done chapter'), findsOneWidget);
    expect(find.text('Partial chapter'), findsOneWidget);
    expect(
      tester.widget<Text>(find.text('Done chapter')).style!.color!.a,
      closeTo(0.45, 0.01),
    );
    expect(
      tester.widget<Text>(find.text('Partial chapter')).style!.color!.a,
      1,
    );
    expect(find.textContaining('4 / 20 页'), findsOneWidget);
    expect(find.textContaining('已读完'), findsNothing);
    expect(find.textContaining('完读'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
