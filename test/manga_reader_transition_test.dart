import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scrollable_positioned_list/scrollable_positioned_list.dart';
import 'package:triomi/core/db/database_provider.dart';
import 'package:triomi/core/models/chapter.dart';
import 'package:triomi/core/models/media_item.dart';
import 'package:triomi/core/models/media_type.dart';
import 'package:triomi/core/models/source_metadata.dart';
import 'package:triomi/core/source/source_providers.dart';
import 'package:triomi/core/source/source_registry.dart';
import 'package:triomi/core/storage/preferences.dart';
import 'package:triomi/core/storage/secure_store.dart';
import 'package:triomi/features/downloads/data/download_providers.dart';
import 'package:triomi/features/downloads/data/download_repository.dart';
import 'package:triomi/features/library/data/library_providers.dart';
import 'package:triomi/features/library/data/merged_manga_repository.dart';
import 'package:triomi/features/reader/manga_page_image.dart';
import 'package:triomi/features/reader/manga_reader_page.dart';
import 'package:triomi/features/reader/manga_reader_settings.dart';

import 'fixtures/fake_preferences.dart';
import 'fixtures/test_database.dart';

class _Downloads extends DownloadRepository {
  _Downloads(super.db, this.path);
  final String path;
  final requests = <String>[];
  bool failSecond = false;

  @override
  Future<String?> localImageDir(String sourceId, String chapterRemoteId) async {
    requests.add('$sourceId/$chapterRemoteId');
    if (failSecond && chapterRemoteId == '2') {
      throw StateError('second chapter unavailable');
    }
    return path;
  }
}

class _EmptySources extends SourceRegistryController {
  @override
  Future<SourceRegistrySnapshot> build() async =>
      const SourceRegistrySnapshot(entries: [], failures: []);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const item = MediaItem(
    sourceId: 'local-comic',
    remoteId: 'book',
    title: 'Descending catalog',
    type: MediaType.manga,
  );
  List<Chapter> catalog({bool locked = false}) => [
    const Chapter(
      sourceId: 'local-comic',
      remoteId: '3',
      title: '第三话',
      number: 3,
      sortIndex: 0,
    ),
    Chapter(
      sourceId: 'local-comic',
      remoteId: '2',
      title: '真正的第二话',
      number: 2,
      sortIndex: 1,
      locked: locked,
    ),
    const Chapter(
      sourceId: 'local-comic',
      remoteId: '1',
      title: '第一话',
      number: 1,
      sortIndex: 2,
    ),
  ];

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 15; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 15)),
      );
      await tester.pump(Duration.zero);
    }
  }

  Future<({ProviderContainer container, _Downloads downloads})> open(
    WidgetTester tester, {
    bool locked = false,
    int initialIndex = 2,
    Future<MangaReaderArgs> Function(ProviderContainer)? createArgs,
    bool expectPageView = true,
    bool wrapLandingRoute = false,
    Future<Object?> Function(MethodCall)? onPlatformCall,
  }) async {
    final directory = Directory.systemTemp.createTempSync('triomi_transition_');
    final bytes = base64Decode(
      'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+ip1sAAAAASUVORK5CYII=',
    );
    for (var page = 0; page < 2; page++) {
      File('${directory.path}/$page.png').writeAsBytesSync(bytes);
    }
    File('${directory.path}/manifest.json').writeAsStringSync(
      jsonEncode({
        'files': ['0.png', '1.png'],
        'complete': true,
        'totalPages': 2,
      }),
    );
    final db = openTestDatabase();
    final downloads = _Downloads(db, directory.path);
    final container = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(db),
        downloadRepositoryProvider.overrideWithValue(downloads),
        preferencesProvider.overrideWithValue(memoryPreferences()),
        secureStoreProvider.overrideWithValue(MemorySecureStore()),
        sourcesProvider.overrideWith(_EmptySources.new),
      ],
    );
    const platform = MethodChannel('triomi/platform');
    const paths = MethodChannel('plugins.flutter.io/path_provider');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(
      platform,
      onPlatformCall ?? (_) async => null,
    );
    messenger.setMockMethodCallHandler(paths, (_) async => directory.path);
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox());
      await settle(tester);
      container.dispose();
      await tester.runAsync(
        () => db.close().timeout(const Duration(seconds: 5)),
      );
      directory.deleteSync(recursive: true);
      messenger.setMockMethodCallHandler(platform, null);
      messenger.setMockMethodCallHandler(paths, null);
    });
    final args = createArgs == null
        ? MangaReaderArgs(
            item: item,
            chapters: catalog(locked: locked),
            initialIndex: initialIndex,
          )
        : (await tester.runAsync(() => createArgs(container)))!;
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: wrapLandingRoute
            ? MaterialApp(
                home: const Scaffold(body: Text('Manga landing')),
                initialRoute: '/reader',
                routes: {'/reader': (_) => MangaReaderPage(args: args)},
              )
            : MaterialApp(home: MangaReaderPage(args: args)),
      ),
    );
    await settle(tester);
    if (expectPageView) {
      final pages = find.byType(PageView);
      final deadline = DateTime.now().add(const Duration(seconds: 10));
      while (pages.evaluate().isEmpty && DateTime.now().isBefore(deadline)) {
        await settle(tester);
      }
      expect(
        pages,
        findsOneWidget,
        reason: 'The real local chapter must finish loading before navigation',
      );
    }
    return (container: container, downloads: downloads);
  }

  Future<void> finishChapter(WidgetTester tester) async {
    await tester.sendKeyEvent(LogicalKeyboardKey.pageDown);
    await tester.pump(const Duration(milliseconds: 250));
    await tester.sendKeyEvent(LogicalKeyboardKey.pageDown);
    await tester.pump();
  }

  Future<void> closeReader(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await settle(tester);
  }

  for (final skipFiltered in [false, true]) {
    testWidgets(
      'directory unread filter preserves real chapter indexes and skipFiltered=$skipFiltered',
      (tester) async {
        final fixture = await open(
          tester,
          createArgs: (container) async {
            final library = container.read(libraryRepositoryProvider);
            await library.cacheItem(item);
            await library.saveChapters(
              itemSourceId: item.sourceId,
              itemRemoteId: item.remoteId,
              chapters: catalog(),
            );
            await library.setChapterRead(
              sourceId: item.sourceId,
              itemRemoteId: item.remoteId,
              chapters: [catalog()[1]],
              read: true,
            );
            final preferences = container.read(mangaReaderPreferencesProvider);
            await preferences.set('chapterFilter', 'unread');
            await preferences.set('skipRead', false);
            await preferences.set('skipFiltered', skipFiltered);
            return MangaReaderArgs(
              item: item,
              chapters: catalog(),
              initialIndex: 2,
            );
          },
        );
        await tester.tap(find.byTooltip('目录'));
        await tester.pumpAndSettle();
        expect(find.text('真正的第二话'), findsNothing);
        expect(find.text('第三话'), findsOneWidget);
        await tester.tap(find.widgetWithText(ListTile, '第一话'));
        await settle(tester);
        await tester.tap(find.byTooltip('下一章'));
        await settle(tester);
        await tester.tap(find.text('继续阅读'));
        await settle(tester);
        expect(
          fixture.downloads.requests.last,
          skipFiltered ? 'local-comic/3' : 'local-comic/2',
        );
      },
    );
  }
  testWidgets(
    'reader setting changes apply to next chapter, reopened chapter and another work',
    (tester) async {
      final fixture = await open(tester);
      await tester.tap(find.byTooltip('阅读设置'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('上下翻页'));
      await tester.pump();
      await tester.tap(find.text('完整显示'));
      await tester.pump();
      await tester.pumpAndSettle();
      Navigator.of(tester.element(find.text('完整显示'))).pop();
      await settle(tester);
      void expectGlobalLayout() {
        expect(
          tester
              .widget<PageView>(find.byType(PageView).hitTestable())
              .scrollDirection,
          Axis.vertical,
        );
        expect(
          tester
              .widgetList<MangaPageImage>(find.byType(MangaPageImage))
              .every((image) => image.fit == BoxFit.contain),
          isTrue,
        );
      }

      expectGlobalLayout();
      await tester.tap(find.byTooltip('下一章'));
      await settle(tester);
      await tester.tap(find.text('继续阅读'));
      await settle(tester);
      expect(fixture.downloads.requests.last, 'local-comic/2');
      expectGlobalLayout();
      await closeReader(tester);
      Future<void> reopen(MediaItem work, int index) async {
        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: fixture.container,
            child: MaterialApp(
              home: MangaReaderPage(
                args: MangaReaderArgs(
                  item: work,
                  chapters: work == item
                      ? catalog()
                      : [
                          for (final chapter in catalog())
                            Chapter(
                              sourceId: chapter.sourceId,
                              remoteId: '${work.remoteId}/${chapter.remoteId}',
                              title: chapter.title,
                              number: chapter.number,
                              sortIndex: chapter.sortIndex,
                            ),
                        ],
                  initialIndex: index,
                ),
              ),
            ),
          ),
        );
        await settle(tester);
        expectGlobalLayout();
        await closeReader(tester);
      }

      await reopen(item, 1);
      await reopen(
        const MediaItem(
          sourceId: 'local-comic',
          remoteId: 'another',
          title: 'Another work',
          type: MediaType.manga,
        ),
        2,
      );
    },
  );
  testWidgets('night reader exposes the next chapter to accessibility', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 3;
    tester.view.physicalSize = const Size(1206, 2622);
    tester.view.padding = const FakeViewPadding(top: 186, bottom: 102);
    tester.view.viewPadding = tester.view.padding;
    addTearDown(tester.view.reset);
    await open(tester);
    final settings = find.byTooltip('阅读设置');
    await tester.tap(settings);
    await tester.pumpAndSettle();
    await tester.tap(find.text('滤镜'));
    await tester.pumpAndSettle();
    final scroll = find.descendant(
      of: find.byKey(const PageStorageKey<String>('color')),
      matching: find.byType(Scrollable),
    );
    final night = find.widgetWithText(SwitchListTile, '夜间模式');
    await tester.scrollUntilVisible(night, 250, scrollable: scroll);
    await tester.tap(night);
    await tester.pumpAndSettle();
    final brightness = find.widgetWithText(ChoiceChip, '20%');
    await tester.scrollUntilVisible(brightness, 150, scrollable: scroll);
    await tester.tap(brightness);
    await tester.pumpAndSettle();
    Navigator.of(tester.element(brightness)).pop();
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('manga-night-scrim')), findsOneWidget);

    await tester.tap(find.byTooltip('下一章'));
    await tester.pump();
    expect(find.bySemanticsLabel('继续阅读'), findsWidgets);
    expect(tester.takeException(), isNull, reason: 'Opening the chapter prompt');
    await tester.tap(find.text('继续阅读'));
    await settle(tester);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull, reason: 'Opening the next chapter');
    expect(find.bySemanticsLabel('继续阅读'), findsNothing);
    expect(find.bySemanticsLabel(RegExp('真正的第二话')), findsWidgets);
    expect(find.byKey(const ValueKey('manga-night-scrim')), findsOneWidget);
  }, variant: const TargetPlatformVariant({TargetPlatform.iOS}));
  for (final doublePage in [false, true]) {
    testWidgets(
      'dispose persists the last rendered spread (doublePage: $doublePage)',
      (tester) async {
        tester.view.physicalSize = const Size(1000, 700);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final fixture = await open(tester);
        await tester.runAsync(
          () => fixture.container
              .read(mangaReaderPreferencesProvider)
              .set('doublePage', doublePage),
        );
        await settle(tester);
        expect(find.text('1/2'), findsOneWidget);
        await closeReader(tester);
        final library = fixture.container.read(libraryRepositoryProvider);
        final states = await tester.runAsync(
          () => library.watchMangaChapterStates('local-comic', 'book').first,
        );
        expect(states!.single.totalPages, 2);
        expect(
          states.single.isRead,
          doublePage,
          reason: 'Only the two-page spread displays the final page',
        );
        expect(
          await tester.runAsync(
            () => library.chapterPositionOf('local-comic', 'book', '1'),
          ),
          0,
        );
      },
    );
  }

  testWidgets(
    'cached unknown numbers use recognized reading order and progress without rewriting raw chapters',
    (tester) async {
      const owner = MediaItem(
        sourceId: 'local-comic',
        remoteId: 'legacy-owner',
        title: 'Manga 86',
        type: MediaType.manga,
      );
      late List<Chapter> cachedChapters;
      final fixture = await open(
        tester,
        createArgs: (container) async {
          final library = container.read(libraryRepositoryProvider);
          await library.addToLibrary(owner);
          await library.saveChapters(
            itemSourceId: owner.sourceId,
            itemRemoteId: owner.remoteId,
            chapters: [
              for (final number in [3, 2, 1])
                Chapter(
                  sourceId: owner.sourceId,
                  remoteId: '$number',
                  title:
                      '${owner.sourceTitle} 第$number'
                      '话',
                  number: -1,
                  sortIndex: 3 - number,
                  sourceMetadata: SourceMetadata({'mihonChapterNumber': -1}),
                ),
            ],
          );
          cachedChapters = await library.loadChapters(
            owner.sourceId,
            owner.remoteId,
          );
          expect(cachedChapters.map((chapter) => chapter.remoteId), [
            '3',
            '2',
            '1',
          ]);
          expect(
            cachedChapters.map((chapter) => chapter.number),
            everyElement(-1),
          );
          return MangaReaderArgs(
            item: owner,
            chapters: cachedChapters,
            initialIndex: 2,
          );
        },
      );
      final library = fixture.container.read(libraryRepositoryProvider);
      expect(fixture.downloads.requests, ['local-comic/1']);
      expect(find.text('Manga 86 第1话'), findsOneWidget);
      final initialEntries = await tester.runAsync(
        () => library.listLibrary(type: MediaType.manga),
      );
      expect(
        initialEntries!.single.entry.progress,
        1,
        reason: 'The source sentinel and descending sortIndex are not chapter progress',
      );
      await finishChapter(tester);
      expect(find.text('Manga 86 第2话'), findsOneWidget);
      await tester.tap(find.text('继续阅读'));
      await settle(tester);
      expect(fixture.downloads.requests, ['local-comic/1', 'local-comic/2']);
      expect(find.text('Manga 86 第2话'), findsOneWidget);
      expect(find.text('1/2'), findsOneWidget);
      final entries = await tester.runAsync(
        () => library.listLibrary(type: MediaType.manga),
      );
      expect(entries!.single.entry.progress, 2);
      expect(entries.single.item.remoteId, owner.remoteId);
      final history = await tester.runAsync(
        () => library.recentHistory(type: MediaType.manga),
      );
      expect(
        history!
            .map(
              (entry) =>
                  (entry.sourceId, entry.remoteId, entry.chapterRemoteId),
            )
            .toSet(),
        {
          (owner.sourceId, owner.remoteId, '1'),
          (owner.sourceId, owner.remoteId, '2'),
        },
      );
      expect(
        history.singleWhere((entry) => entry.chapterRemoteId == '1').position,
        1,
      );
      expect(
        history.singleWhere((entry) => entry.chapterRemoteId == '2').position,
        0,
      );
      expect(
        await tester.runAsync(
          () => library.lastReadOf(item.sourceId, item.remoteId),
        ),
        isNull,
        reason:
            'Reading must not write history to another work on the same source',
      );
      final persistedChapters = await tester.runAsync(
        () => library.loadChapters(owner.sourceId, owner.remoteId),
      );
      for (final chapters in [cachedChapters, persistedChapters!]) {
        expect(chapters.map((chapter) => chapter.remoteId), ['3', '2', '1']);
        expect(chapters.map((chapter) => chapter.number), everyElement(-1));
        expect(
          chapters.map(
            (chapter) => chapter.sourceMetadata!.toJson()['mihonChapterNumber'],
          ),
          everyElement(-1),
        );
      }
      await closeReader(tester);
    },
  );

  testWidgets(
    'manual next previews current and next before loading either title as content',
    (tester) async {
      final fixture = await open(tester);
      expect(find.text('1/2'), findsOneWidget);
      await tester.tap(find.byTooltip('下一章'));
      await tester.pump();
      expect(find.text('当前章节：'), findsOneWidget);
      expect(find.text('第一话'), findsOneWidget);
      expect(find.text('下一章：'), findsOneWidget);
      expect(find.text('真正的第二话'), findsOneWidget);
      expect(find.byType(PageView), findsNothing);
      expect(fixture.downloads.requests, ['local-comic/1']);
      final library = fixture.container.read(libraryRepositoryProvider);
      expect(
        await tester.runAsync(
          () => library.chapterPositionOf('local-comic', 'book', '2'),
        ),
        isNull,
        reason: 'A next-chapter title in the preview is not a visit',
      );
      await tester.tap(find.widgetWithText(FilledButton, '继续阅读'));
      await settle(tester);
      expect(fixture.downloads.requests, ['local-comic/1', 'local-comic/2']);
      expect(find.text('当前章节：'), findsNothing);
      expect(find.text('1/2'), findsOneWidget);
      await closeReader(tester);
    },
  );

  testWidgets('descending 3,2,1 first chapter continues to actual second', (
    tester,
  ) async {
    final fixture = await open(tester);
    final library = fixture.container.read(libraryRepositoryProvider);
    final initialStates = await tester.runAsync(
      () => library.watchMangaChapterStates('local-comic', 'book').first,
    );
    expect(initialStates!.single.totalPages, 2);
    expect(
      initialStates.single.isRead,
      false,
      reason: 'Opening page one is not completion',
    );
    await finishChapter(tester);
    expect(find.text('已读完：'), findsOneWidget);
    expect(find.text('真正的第二话'), findsOneWidget);
    expect(find.text('已经是最后一章'), findsNothing);
    expect(fixture.downloads.requests, ['local-comic/1']);
    await tester.tap(find.text('继续阅读'));
    await settle(tester);
    expect(fixture.downloads.requests.last, 'local-comic/2');
    expect(find.text('1/2'), findsOneWidget);
    final position = await tester.runAsync(
      () => library.chapterPositionOf('local-comic', 'book', '1'),
    );
    expect(
      position,
      1,
      reason: 'Completed source-qualified chapter anchor survives',
    );
    final states = await tester.runAsync(
      () => library.watchMangaChapterStates('local-comic', 'book').first,
    );
    expect(
      states!.singleWhere((state) => state.chapterRemoteId == '1').isRead,
      true,
    );
    expect(
      states.singleWhere((state) => state.chapterRemoteId == '2').isRead,
      false,
    );
    await tester.tap(find.byTooltip('上一章'));
    await settle(tester);
    expect(find.text('2/2'), findsOneWidget);
    tester.widget<Slider>(find.byType(Slider)).onChanged!(1);
    await tester.pump(const Duration(milliseconds: 250));
    await settle(tester);
    final revisited = await tester.runAsync(
      () => library.watchMangaChapterStates('local-comic', 'book').first,
    );
    expect(
      revisited!.singleWhere((state) => state.chapterRemoteId == '1').isRead,
      true,
      reason: 'Revisiting an earlier page must not clear completion',
    );
    await closeReader(tester);
  });

  testWidgets(
    'real same-source merged directory continues in confirmed order',
    (tester) async {
      final fixture = await open(
        tester,
        createArgs: (container) async {
          const other = MediaItem(
            sourceId: 'local-comic',
            remoteId: 'other-book',
            title: 'Second merged work',
            type: MediaType.manga,
          );
          final library = container.read(libraryRepositoryProvider);
          await library.cacheItem(item);
          await library.cacheItem(other);
          for (final (owner, firstNumber) in [(item, 1), (other, 3)]) {
            await library.saveChapters(
              itemSourceId: owner.sourceId,
              itemRemoteId: owner.remoteId,
              chapters: [
                for (var offset = 0; offset < 2; offset++)
                  Chapter(
                    sourceId: owner.sourceId,
                    remoteId: '${firstNumber + offset}',
                    title: '合并第${firstNumber + offset}话',
                    number: (firstNumber + offset).toDouble(),
                    sortIndex: offset,
                  ),
              ],
            );
          }
          final merged = container.read(mergedMangaRepositoryProvider);
          await merged.save(anchor: item, members: [item, other]);
          final directory = await merged.directory(
            item,
            snapshot: () async =>
                const SourceRegistrySnapshot(entries: [], failures: []),
          );
          expect(directory.chapters.map((chapter) => chapter.remoteId), [
            '1',
            '2',
            '3',
            '4',
          ]);
          expect(
            directory.owners.values.map((owner) => owner.remoteId).toSet(),
            {'book', 'other-book'},
          );
          return MangaReaderArgs(
            item: item,
            chapters: directory.chapters,
            initialIndex: 0,
            chapterOwners: directory.owners,
          );
        },
      );
      for (var next = 2; next <= 4; next++) {
        await finishChapter(tester);
        expect(find.text('合并第$next话'), findsOneWidget);
        await tester.tap(find.text('继续阅读'));
        await settle(tester);
        expect(fixture.downloads.requests.last, 'local-comic/$next');
      }
      expect(fixture.downloads.requests, [
        'local-comic/1',
        'local-comic/2',
        'local-comic/3',
        'local-comic/4',
      ]);
      final library = fixture.container.read(libraryRepositoryProvider);
      expect(
        await tester.runAsync(
          () => library.chapterPositionOf('local-comic', 'other-book', '3'),
        ),
        1,
      );
      expect(
        await tester.runAsync(
          () => library.chapterPositionOf('local-comic', 'book', '3'),
        ),
        isNull,
        reason: 'Progress stays with the actual same-source chapter owner',
      );
      await closeReader(tester);
    },
  );

  testWidgets('cancel transition preserves final page and never opens next', (
    tester,
  ) async {
    final fixture = await open(tester);
    await finishChapter(tester);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pump();
    expect(find.text('已读完：'), findsNothing);
    expect(find.text('2/2'), findsOneWidget);
    expect(fixture.downloads.requests, ['local-comic/1']);
    await closeReader(tester);
  });

  testWidgets('actual final chapter surface has no invented next chapter', (
    tester,
  ) async {
    final fixture = await open(tester, initialIndex: 0);
    await finishChapter(tester);
    expect(find.text('已经是最后一章'), findsOneWidget);
    expect(find.text('继续阅读'), findsNothing);
    await tester.tap(find.text('返回本章'));
    await tester.pump();
    expect(find.text('2/2'), findsOneWidget);
    expect(fixture.downloads.requests, ['local-comic/3']);
    await closeReader(tester);
  });

  testWidgets('locked actual next is shown, not skipped or opened', (
    tester,
  ) async {
    final fixture = await open(tester, locked: true);
    await finishChapter(tester);
    expect(find.text('真正的第二话'), findsOneWidget);
    expect(find.text('下一章已锁定'), findsOneWidget);
    final button = tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, '继续阅读'),
    );
    expect(button.onPressed, isNull);
    await tester.sendKeyEvent(LogicalKeyboardKey.pageDown);
    await tester.pump();
    expect(fixture.downloads.requests, ['local-comic/1']);
    expect(find.text('已读完：'), findsOneWidget);
    await closeReader(tester);
  });

  testWidgets(
    'failed next remains retryable and back retains completed anchor',
    (tester) async {
      final fixture = await open(tester);
      fixture.downloads.failSecond = true;
      await finishChapter(tester);
      await tester.tap(find.text('继续阅读'));
      await settle(tester);
      expect(find.textContaining('second chapter unavailable'), findsOneWidget);
      expect(find.text('重试下一章'), findsOneWidget);
      final library = fixture.container.read(libraryRepositoryProvider);
      expect(
        await tester.runAsync(
          () => library.chapterPositionOf('local-comic', 'book', '2'),
        ),
        isNull,
        reason: 'Failed target never creates page-zero history',
      );
      await tester.tap(find.text('返回本章'));
      await settle(tester);
      expect(find.text('2/2'), findsOneWidget);
      expect(fixture.downloads.requests.last, 'local-comic/1');
      await closeReader(tester);
    },
  );

  testWidgets('touch swipe reveals the same transition as keyboard', (
    tester,
  ) async {
    await open(tester);
    final pageView = tester.widget<PageView>(find.byType(PageView));
    final delta = pageView.reverse
        ? const Offset(700, 0)
        : const Offset(-700, 0);
    await tester.drag(find.byType(PageView), delta);
    await tester.pump(const Duration(milliseconds: 400));
    await tester.drag(find.byType(PageView), delta);
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('已读完：'), findsOneWidget);
    expect(find.text('真正的第二话'), findsOneWidget);
    await closeReader(tester);
  });

  testWidgets(
    'failed next retries actual same chapter without changing source',
    (tester) async {
      final fixture = await open(tester);
      fixture.downloads.failSecond = true;
      await finishChapter(tester);
      await tester.tap(find.text('继续阅读'));
      await settle(tester);
      fixture.downloads.failSecond = false;
      await tester.tap(find.text('重试下一章'));
      await settle(tester);
      expect(fixture.downloads.requests, [
        'local-comic/1',
        'local-comic/2',
        'local-comic/2',
      ]);
      expect(find.text('1/2'), findsOneWidget);
      expect(find.text('已读完：'), findsNothing);
      await closeReader(tester);
    },
  );

  testWidgets(
    'long catalog opens at current or nearest filtered chapter with fixed filter and switchable empty state',
    (tester) async {
      final longChapters = [
        for (var i = 0; i < 60; i++)
          Chapter(
            sourceId: item.sourceId,
            remoteId: '${i + 1}',
            title: '长目录第${i + 1}话',
            number: (i + 1).toDouble(),
            sortIndex: i,
          ),
      ];
      await open(
        tester,
        createArgs: (container) async {
          final library = container.read(libraryRepositoryProvider);
          await library.cacheItem(item);
          await library.saveChapters(
            itemSourceId: item.sourceId,
            itemRemoteId: item.remoteId,
            chapters: longChapters,
          );
          // Mark chapter 45 (and all except 42 & 49) read, then open chapter 45.
          await library.setChapterRead(
            sourceId: item.sourceId,
            itemRemoteId: item.remoteId,
            chapters: [
              for (var i = 0; i < 60; i++)
                if (i != 41 && i != 48) longChapters[i],
            ],
            read: true,
          );
          return MangaReaderArgs(
            item: item,
            chapters: longChapters,
            initialIndex: 44,
          );
        },
      );

      // 1. All filter: opens positioned at current chapter 45 with filter fixed at top.
      await tester.tap(find.byTooltip('目录'));
      await tester.pumpAndSettle();
      expect(find.text('章节目录筛选'), findsOneWidget);
      final row45 = find.widgetWithText(ListTile, '长目录第45话');
      expect(row45, findsOneWidget);
      final filterRect = tester.getRect(find.text('章节目录筛选'));
      final listTop = tester.getRect(row45);
      expect(filterRect.bottom, lessThanOrEqualTo(listTop.top + 8));

      // 2. Switch to unread: current chapter 45 is filtered out; jumps to nearest (42).
      await tester.tap(find.text('全部章节'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('仅未读章节').last);
      await tester.pumpAndSettle();
      expect(row45, findsNothing);
      expect(find.widgetWithText(ListTile, '长目录第42话'), findsOneWidget);

      // Close, reopen with all chapters read under unread filter: empty list still switches filter.
      Navigator.of(tester.element(find.text('章节目录筛选'))).pop();
      await tester.pumpAndSettle();
      await closeReader(tester);
      await open(
        tester,
        createArgs: (c) async {
          final library = c.read(libraryRepositoryProvider);
          await library.cacheItem(item);
          await library.saveChapters(
            itemSourceId: item.sourceId,
            itemRemoteId: item.remoteId,
            chapters: longChapters,
          );
          await library.setChapterRead(
            sourceId: item.sourceId,
            itemRemoteId: item.remoteId,
            chapters: longChapters,
            read: true,
          );
          await c
              .read(mangaReaderPreferencesProvider)
              .set('chapterFilter', 'unread');
          return MangaReaderArgs(
            item: item,
            chapters: longChapters,
            initialIndex: 44,
          );
        },
      );
      await tester.tap(find.byTooltip('目录'));
      await tester.pumpAndSettle();
      expect(find.text('没有符合条件的章节'), findsOneWidget);
      expect(find.text('章节目录筛选'), findsOneWidget);
      await tester.tap(find.text('仅未读章节'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('全部章节').last);
      await tester.pumpAndSettle();
      expect(find.widgetWithText(ListTile, '长目录第45话'), findsOneWidget);
      expect(nearestFilteredChapterIndex([10, 20, 41, 48], 44), 2);
      expect(nearestFilteredChapterIndex(const [], 44), 0);
      Navigator.of(tester.element(find.text('章节目录筛选'))).pop();
      await tester.pumpAndSettle();
      await closeReader(tester);
    },
  );

  test(
    'computeWebtoonWheelAction clamps to chapter boundary before transition',
    () {
      expect(
        computeWebtoonWheelAction(
          deltaY: -120,
          remainingToEnd: 0,
          localComplete: true,
          inertiaActive: false,
        ),
        (step: -120.0, hitBoundary: false, triggerTransition: false),
      );
      expect(
        computeWebtoonWheelAction(
          deltaY: 120,
          remainingToEnd: 40,
          localComplete: true,
          inertiaActive: false,
        ),
        (step: 40.0, hitBoundary: true, triggerTransition: false),
      );
      expect(
        computeWebtoonWheelAction(
          deltaY: 120,
          remainingToEnd: 0,
          localComplete: true,
          inertiaActive: true,
        ),
        (step: 0.0, hitBoundary: true, triggerTransition: false),
      );
      expect(
        computeWebtoonWheelAction(
          deltaY: 120,
          remainingToEnd: 0,
          localComplete: true,
          inertiaActive: false,
        ),
        (step: 0.0, hitBoundary: true, triggerTransition: true),
      );
      expect(
        computeWebtoonWheelAction(
          deltaY: 120,
          remainingToEnd: 0,
          localComplete: false,
          inertiaActive: false,
        ),
        (step: 0.0, hitBoundary: true, triggerTransition: false),
      );
    },
  );

  testWidgets(
    'autoWebtoon renders webtoon strip matching effective mode and Windows wheel stops at chapter boundary before transition',
    (tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.windows;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);
      const webtoonItem = MediaItem(
        sourceId: 'local-comic',
        remoteId: 'webtoon-book',
        title: 'Auto webtoon',
        type: MediaType.manga,
        tags: ['条漫'],
      );
      final fixture = await open(
        tester,
        expectPageView: false,
        createArgs: (container) async {
          await container
              .read(mangaReaderPreferencesProvider)
              .set('autoWebtoon', true);
          return MangaReaderArgs(
            item: webtoonItem,
            chapters: catalog(),
            initialIndex: 2,
          );
        },
      );
      expect(find.byType(ScrollablePositionedList), findsOneWidget);
      expect(find.byType(PageView), findsNothing);

      final center = tester.getCenter(find.byType(MangaReaderPage));
      ScrollPosition scrollPosition() =>
          tester.state<ScrollableState>(find.byType(Scrollable)).position;

      expect(scrollPosition().pixels, closeTo(0, 1));
      await tester.sendEventToBinding(
        PointerScrollEvent(position: center, scrollDelta: const Offset(0, 180)),
      );
      await tester.pump();
      expect(scrollPosition().pixels, closeTo(180, 1));

      // Fast inertial burst reaching the end clamps to the last content boundary
      // and must not trigger chapter transition in a single sweep.
      for (var i = 0; i < 12; i++) {
        await tester.sendEventToBinding(
          PointerScrollEvent(
            position: center,
            scrollDelta: const Offset(0, 200),
          ),
        );
        await tester.pump(const Duration(milliseconds: 40));
      }
      await tester.pump();
      expect(find.text('已读完：'), findsNothing);
      expect(scrollPosition().pixels, greaterThan(900));

      // Upward wheel still scrolls back from the boundary.
      final boundaryPixels = scrollPosition().pixels;
      await tester.sendEventToBinding(
        PointerScrollEvent(
          position: center,
          scrollDelta: const Offset(0, -120),
        ),
      );
      await tester.pump();
      expect(scrollPosition().pixels, closeTo(boundaryPixels - 120, 1));

      // Scroll back to boundary and let inertia settle; next downward wheel shows transition.
      await tester.sendEventToBinding(
        PointerScrollEvent(position: center, scrollDelta: const Offset(0, 200)),
      );
      await tester.pump();
      expect(find.text('已读完：'), findsNothing);

      await tester.pump(const Duration(milliseconds: 280));
      await tester.sendEventToBinding(
        PointerScrollEvent(position: center, scrollDelta: const Offset(0, 120)),
      );
      await tester.pump();
      expect(find.text('已读完：'), findsOneWidget);
      expect(find.text('真正的第二话'), findsOneWidget);

      // Trailing inertia on the transition screen does not auto-open next chapter.
      await tester.sendEventToBinding(
        PointerScrollEvent(position: center, scrollDelta: const Offset(0, 120)),
      );
      await tester.pump(const Duration(milliseconds: 60));
      expect(fixture.downloads.requests, ['local-comic/1']);
      await closeReader(tester);
      debugDefaultTargetPlatformOverride = null;
    },
  );

  testWidgets(
    'Windows paged wheel inertia stops at chapter end instead of jumping straight to transition',
    (tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.windows;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);
      final fixture = await open(tester);
      final center = tester.getCenter(find.byType(MangaReaderPage));

      for (final delta in [120.0, 80.0, 40.0]) {
        await tester.sendEventToBinding(
          PointerScrollEvent(position: center, scrollDelta: Offset(0, delta)),
        );
        await tester.pump(const Duration(milliseconds: 60));
      }
      await tester.pump(const Duration(milliseconds: 250));
      expect(find.text('2/2'), findsOneWidget);
      expect(find.text('已读完：'), findsNothing);

      // After inertia settles, another downward wheel reveals chapter transition.
      await tester.pump(const Duration(milliseconds: 280));
      await tester.sendEventToBinding(
        PointerScrollEvent(position: center, scrollDelta: const Offset(0, 120)),
      );
      await tester.pump();
      expect(find.text('已读完：'), findsOneWidget);
      expect(fixture.downloads.requests, ['local-comic/1']);
      await closeReader(tester);
      debugDefaultTargetPlatformOverride = null;
    },
  );

  testWidgets(
    'Windows F toggles fullscreen, Esc unwinds transition -> chrome -> fullscreen -> pop, and focus restores after overlays',
    (tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.windows;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);
      final fullscreenCalls = <bool>[];
      await open(
        tester,
        wrapLandingRoute: true,
        onPlatformCall: (call) async {
          if (call.method == 'setWindowFullscreen') {
            final enabled = (call.arguments as Map)['enabled'] as bool;
            fullscreenCalls.add(enabled);
            return enabled;
          }
          return null;
        },
      );

      double chromeOpacity() =>
          tester.widget<AnimatedOpacity>(find.byType(AnimatedOpacity)).opacity;

      // Open TOC and settings, verify Esc closes modal (not reader) and focus returns.
      await tester.tap(find.byTooltip('目录'));
      await tester.pumpAndSettle();
      expect(find.text('章节目录筛选'), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.text('章节目录筛选'), findsNothing);
      expect(chromeOpacity(), 1);
      expect(find.byType(MangaReaderPage), findsOneWidget);

      await tester.tap(find.byTooltip('阅读设置'));
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(chromeOpacity(), 1);

      // Reader focus is restored: PageDown turns page immediately without tapping.
      await tester.sendKeyEvent(LogicalKeyboardKey.pageDown);
      await tester.pump(const Duration(milliseconds: 250));
      expect(find.text('2/2'), findsOneWidget);

      // F toggles Windows fullscreen.
      await tester.sendKeyEvent(LogicalKeyboardKey.keyF);
      await tester.pump();
      expect(fullscreenCalls, [true]);
      expect(find.byTooltip('退出全屏'), findsOneWidget);

      // Enter chapter transition, then unwind with Esc step-by-step.
      await tester.sendKeyEvent(LogicalKeyboardKey.pageDown);
      await tester.pump();
      expect(find.text('已读完：'), findsOneWidget);

      // 1. Esc cancels chapter transition (restores chrome, stays fullscreen).
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pump();
      expect(find.text('已读完：'), findsNothing);
      expect(chromeOpacity(), 1);
      expect(fullscreenCalls, [true]);

      // 2. Esc collapses toolbar (stays on reader & stays fullscreen).
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pump(const Duration(milliseconds: 250));
      expect(chromeOpacity(), 0);
      expect(find.byType(MangaReaderPage), findsOneWidget);
      expect(fullscreenCalls, [true]);

      // 3. Esc exits Windows fullscreen (stays on reader).
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pump();
      expect(fullscreenCalls, [true, false]);
      expect(find.byType(MangaReaderPage), findsOneWidget);

      // 4. Esc exits the reader route.
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.text('Manga landing'), findsOneWidget);

      // Re-open, enter fullscreen, and verify Back button restores window.
      tester.state<NavigatorState>(find.byType(Navigator)).pushNamed('/reader');
      await settle(tester);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyF);
      await tester.pump();
      expect(fullscreenCalls, [true, false, true]);
      await tester.tap(find.byTooltip('返回'));
      await tester.pumpAndSettle();
      expect(fullscreenCalls, [true, false, true, false]);
      expect(find.text('Manga landing'), findsOneWidget);

      // Re-open, enter fullscreen, and verify dispose restores window.
      tester.state<NavigatorState>(find.byType(Navigator)).pushNamed('/reader');
      await settle(tester);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyF);
      await tester.pump();
      expect(fullscreenCalls, [true, false, true, false, true]);
      await closeReader(tester);
      expect(fullscreenCalls, [true, false, true, false, true, false]);
      debugDefaultTargetPlatformOverride = null;
    },
  );

  testWidgets(
    'manga reader does not steal Esc or navigation keys from an active EditableText',
    (tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.windows;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);
      final controller = TextEditingController();
      final inputFocus = FocusNode();
      addTearDown(controller.dispose);
      addTearDown(inputFocus.dispose);

      final fixture = await open(tester);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: fixture.container,
          child: MaterialApp(
            home: Stack(
              children: [
                MangaReaderPage(
                  args: MangaReaderArgs(
                    item: item,
                    chapters: catalog(),
                    initialIndex: 2,
                  ),
                ),
                Positioned(
                  top: 0,
                  left: 0,
                  width: 200,
                  child: Material(
                    child: TextField(
                      controller: controller,
                      focusNode: inputFocus,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
      await settle(tester);
      inputFocus.requestFocus();
      await tester.pump();
      expect(inputFocus.hasFocus, isTrue);

      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.sendKeyEvent(LogicalKeyboardKey.pageDown);
      await tester.pump();
      expect(inputFocus.hasFocus, isTrue);
      expect(find.text('1/2'), findsOneWidget);
      await closeReader(tester);
      debugDefaultTargetPlatformOverride = null;
    },
  );
}
