import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:triomi/core/db/app_database.dart';
import 'package:triomi/core/db/database_provider.dart';
import 'package:triomi/core/models/chapter.dart';
import 'package:triomi/core/models/media_item.dart';
import 'package:triomi/core/models/media_type.dart';
import 'package:triomi/core/models/source_descriptor.dart';
import 'package:triomi/core/source/source_api.dart';
import 'package:triomi/core/source/source_providers.dart';
import 'package:triomi/core/source/source_registry.dart';
import 'package:triomi/core/storage/preferences.dart';
import 'package:triomi/core/storage/secure_store.dart';
import 'package:triomi/features/downloads/data/download_repository.dart';
import 'package:triomi/features/novel/reader/novel_reader_page.dart';
import 'package:triomi/features/novel/reader/novel_reader_settings.dart';

import 'fixtures/fake_preferences.dart';
import 'fixtures/test_database.dart';

class _Content implements ContentProvider {
  static bool failFirstChapter = false;
  static int requests = 0;
  static bool singleParagraph = false;
  static String? fontFamily;
  static String? marker;
  @override
  SourceDescriptor get descriptor => const SourceDescriptor(
    id: 'reader-controls',
    name: 'Reader controls',
    type: MediaType.novel,
    kind: SourceKind.builtin,
  );
  @override
  bool get isReady => true;
  @override
  Future<ChapterContent> content(Chapter chapter) async {
    requests++;
    if (failFirstChapter && chapter.remoteId == 'one') {
      throw StateError('Chapter temporarily unavailable');
    }
    return ChapterContent(
      text: singleParagraph
          ? List.generate(4000, (i) => 'word$i').join(' ')
          : [
              ?marker,
              ...List.generate(
                60,
                (i) => 'Paragraph $i ${List.filled(50, 'reading').join(' ')}.',
              ),
            ].join('\n\n'),
      fontFamily: fontFamily,
    );
  }
}

class _Sources extends SourceRegistryController {
  @override
  Future<SourceRegistrySnapshot> build() async => SourceRegistrySnapshot(
    entries: [
      SourceEntry(
        descriptor: _Content().descriptor,
        source: _Content(),
        enabled: true,
      ),
    ],
    failures: const [],
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Preferences preferences;
  test(
    'all supported modes persist and unknown modes fall back safely',
    () async {
      final prefs = memoryPreferences();
      for (final mode in NovelReadingMode.values) {
        await NovelReaderSettings(mode: mode, fontSize: 23).save(prefs);
        final restored = NovelReaderSettings.load(prefs);
        expect(restored.mode, mode);
        expect(restored.fontSize, 23);
      }
      await prefs.set('novelReader.mode', 'unrecognized');
      expect(NovelReaderSettings.load(prefs).mode, NovelReadingMode.paged);
    },
  );

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 12; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 10)),
      );
      await tester.pump(const Duration(milliseconds: 30));
    }
  }

  Future<void> open(
    WidgetTester tester, {
    double scale = 1,
    bool failFirstChapter = false,
    bool singleParagraph = false,
    String? fontFamily,
    Future<Object?> Function(MethodCall)? onPlatformCall,
    String? marker,
    Future<void> Function(AppDatabase db)? seed,
    List<Chapter> chapters = const [
      Chapter(
        sourceId: 'reader-controls',
        remoteId: 'one',
        title: 'First chapter',
      ),
      Chapter(
        sourceId: 'reader-controls',
        remoteId: 'two',
        title: 'Second chapter',
      ),
    ],
  }) async {
    _Content.failFirstChapter = failFirstChapter;
    _Content.requests = 0;
    _Content.singleParagraph = singleParagraph;
    _Content.fontFamily = fontFamily;
    _Content.marker = marker;
    final db = openTestDatabase();
    if (seed != null) await seed(db);
    final docs = Directory.systemTemp.createTempSync('reader_controls_');
    preferences = memoryPreferences();
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    const paths = MethodChannel('plugins.flutter.io/path_provider');
    const platform = MethodChannel('triomi/platform');
    messenger.setMockMethodCallHandler(paths, (_) async => docs.path);
    messenger.setMockMethodCallHandler(
      platform,
      onPlatformCall ?? (_) async => null,
    );
    final container = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(db),
        preferencesProvider.overrideWithValue(preferences),
        secureStoreProvider.overrideWithValue(MemorySecureStore()),
        sourcesProvider.overrideWith(_Sources.new),
      ],
    );
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox());
      await settle(tester);
      container.dispose();
      await db.close();
      docs.deleteSync(recursive: true);
      messenger.setMockMethodCallHandler(paths, null);
      messenger.setMockMethodCallHandler(platform, null);
    });
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(scale)),
            child: child!,
          ),
          home: const Scaffold(body: Text('Reader landing')),
          initialRoute: '/reader',
          routes: {
            '/reader': (_) => NovelReaderPage(
              args: NovelReaderArgs(
                item: const MediaItem(
                  sourceId: 'reader-controls',
                  remoteId: 'book',
                  title: 'Book',
                  type: MediaType.novel,
                ),
                chapters: chapters,
                initialIndex: 0,
              ),
            ),
          },
        ),
      ),
    );
    await settle(tester);
  }

  String indicator(WidgetTester tester) => tester
      .widgetList<Text>(find.byType(Text))
      .map((text) => text.data ?? '')
      .firstWhere((text) => RegExp(r'^\d+ / \d+$').hasMatch(text));

  Future<void> controls(WidgetTester tester) async {
    await tester.tapAt(tester.getCenter(find.byType(NovelReaderPage)));
    await tester.pumpAndSettle();
  }

  /// 搜索面板有 250ms 防抖，且离线正文读取是真异步：两者都要等。
  Future<void> search(WidgetTester tester, String query) async {
    await tester.enterText(find.byType(TextField), query);
    await tester.pump(const Duration(milliseconds: 300));
    await settle(tester);
  }

  Future<void> mode(WidgetTester tester, String label) async {
    await tester.tap(find.byTooltip('阅读菜单'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('阅读设置'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ChoiceChip, label));
    await tester.tap(find.widgetWithText(FilledButton, '完成'));
    await settle(tester);
  }

  testWidgets('phone reading options retain scroll mode and night background', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1206, 2622);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await open(tester);
    expect(SystemChrome.latestStyle?.statusBarIconBrightness, Brightness.dark);
    await controls(tester);
    await tester.tap(find.byTooltip('阅读菜单'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('阅读设置'));
    await tester.pumpAndSettle();
    for (final label in ['上下滚动', '夜间']) {
      final chip = find.widgetWithText(ChoiceChip, label);
      await tester.ensureVisible(chip);
      await tester.pumpAndSettle();
      expect(chip.hitTestable(), findsOneWidget);
      await tester.tap(chip);
      await tester.pumpAndSettle();
      expect(tester.widget<ChoiceChip>(chip).selected, isTrue);
    }
    await tester.tap(find.widgetWithText(FilledButton, '完成'));
    await settle(tester);
    expect(NovelReaderSettings.load(preferences).mode, NovelReadingMode.scroll);
    expect(NovelReaderSettings.load(preferences).theme, NovelTheme.dark);
    expect(SystemChrome.latestStyle?.statusBarIconBrightness, Brightness.light);
    expect(SystemChrome.latestStyle?.statusBarBrightness, Brightness.dark);
    for (final control in [find.byType(BackButton), find.byTooltip('阅读菜单')]) {
      final glyph = tester.widget<RichText>(
        find.descendant(of: control, matching: find.byType(RichText)),
      );
      final foreground = glyph.text.style!.color!.computeLuminance();
      final background = NovelTheme.dark.background.computeLuminance();
      expect(
        (foreground + 0.05) / (background + 0.05),
        greaterThanOrEqualTo(4.5),
        reason: 'Night reader navigation icons must remain visible',
      );
    }
  });

  testWidgets(
    'body controls overlay without reflow and catalog changes the actual chapter',
    (tester) async {
      await open(tester);
      for (var i = 0; i < 4; i++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
        await tester.pumpAndSettle();
      }
      final before = indicator(tester);
      await controls(tester);
      expect(indicator(tester), before);
      await controls(tester);
      expect(indicator(tester), before);
      await controls(tester);
      expect(find.text('目录'), findsNothing);
      expect(find.byTooltip('下一章'), findsOneWidget);
      await tester.tap(find.byTooltip('章节目录'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Second chapter').last);
      await settle(tester);
      expect(find.textContaining('Book · Second chapter'), findsOneWidget);
      expect(indicator(tester), startsWith('1 /'));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'chapter edge turns do not skip or invent a page outside the chapter',
    (tester) async {
      await open(tester);
      final first = indicator(tester);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      await settle(tester);
      expect(indicator(tester), first);
      await controls(tester);
      final progress = tester.widget<Slider>(find.byType(Slider));
      progress.onChanged!(progress.max);
      await tester.pumpAndSettle();
      final last = indicator(tester);
      await controls(tester);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await settle(tester);
      expect(indicator(tester), startsWith('1 /'));
      await controls(tester);
      expect(find.textContaining('Book · Second chapter'), findsOneWidget);
      final next = tester.widget<IconButton>(
        find.byWidgetPredicate(
          (widget) => widget is IconButton && widget.tooltip == '下一章',
        ),
      );
      expect(next.onPressed, isNull);
      expect(
        _Content.requests,
        2,
        reason: 'rapid boundary input must load the adjacent chapter once',
      );
      await controls(tester);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      await settle(tester);
      expect(
        indicator(tester),
        last,
        reason: 'backward chapter edge restores its saved text anchor',
      );
      await controls(tester);
      expect(find.textContaining('Book · First chapter'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('paged taps slide adjacent pages together', (tester) async {
    await open(tester);
    final initial = indicator(tester);
    final reader = tester.getRect(find.byType(NovelReaderPage));
    await tester.tapAt(Offset(reader.right - 20, reader.center.dy));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 80));
    final current = find.byKey(const ValueKey('novel-current-page'));
    final adjacent = find.byKey(const ValueKey('novel-adjacent-page'));
    final outgoing = tester.getRect(current);
    final incoming = tester.getRect(adjacent);
    expect(outgoing.left, lessThan(reader.left + 20));
    expect(
      incoming.left,
      closeTo(outgoing.right, 0.01),
      reason:
          'slide pages stay edge-to-edge, not a card cover or same-side switch',
    );
    expect(
      indicator(tester),
      initial,
      reason: 'position is committed only after the slide settles',
    );
    await tester.tapAt(Offset(reader.right - 20, reader.center.dy));
    await tester.pumpAndSettle();
    expect(indicator(tester), startsWith('2 /'));
    expect(adjacent, findsNothing);

    await tester.tapAt(Offset(reader.left + 20, reader.center.dy));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 80));
    final reverseOutgoing = tester.getRect(current);
    final reverseIncoming = tester.getRect(adjacent);
    expect(reverseIncoming.right, closeTo(reverseOutgoing.left, 0.01));
    await tester.pumpAndSettle();
    expect(indicator(tester), initial);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'paged finger drag follows both directions and cancellation preserves position',
    (tester) async {
      await open(tester);
      final initial = indicator(tester);
      final center = tester.getCenter(find.byType(NovelReaderPage));
      final current = find.byKey(const ValueKey('novel-current-page'));
      final adjacent = find.byKey(const ValueKey('novel-adjacent-page'));
      final origin = tester.getRect(current);
      var gesture = await tester.startGesture(center);
      await gesture.moveBy(const Offset(-300, 0));
      await tester.pump();
      expect(tester.getRect(current).left, lessThan(origin.left - 200));
      expect(
        tester.getRect(adjacent).left,
        closeTo(tester.getRect(current).right, .01),
      );
      expect(
        indicator(tester),
        initial,
        reason: 'a preview must not save a new page',
      );
      await gesture.cancel();
      await tester.pumpAndSettle();
      expect(indicator(tester), initial);
      expect(tester.getRect(current).left, closeTo(origin.left, .01));
      expect(adjacent, findsNothing);

      await tester.dragFrom(center, const Offset(-500, 0));
      await tester.pumpAndSettle();
      expect(indicator(tester), startsWith('2 /'));
      gesture = await tester.startGesture(center);
      await gesture.moveBy(const Offset(300, 0));
      await tester.pump();
      expect(
        tester.getRect(adjacent).right,
        closeTo(tester.getRect(current).left, .01),
      );
      await gesture.up();
      await tester.pumpAndSettle();
      expect(indicator(tester), initial);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('vertical paging follows a drag while controls stay open', (
    tester,
  ) async {
    await open(tester);
    await controls(tester);
    await mode(tester, '上下翻页');
    final reader = find.byType(NovelReaderPage);
    final current = find.byKey(const ValueKey('novel-current-page'));
    final center = tester.getCenter(reader);
    final origin = tester.getRect(current);
    final initial = indicator(tester);
    final gesture = await tester.startGesture(center);
    await gesture.moveBy(Offset(0, -origin.height * .4));
    await tester.pump();
    expect(tester.getTopLeft(current).dy, lessThan(origin.top));
    expect(indicator(tester), initial);
    await gesture.up();
    await tester.pumpAndSettle();
    expect(indicator(tester), startsWith('2 /'));
    expect(find.byTooltip('阅读菜单'), findsOneWidget);
  });

  testWidgets('paged default tap zones reserve the middle half for controls', (
    tester,
  ) async {
    await open(tester);
    final initial = indicator(tester);
    final reader = tester.getRect(find.byType(NovelReaderPage));
    for (final fraction in [0.25, 0.28, 0.72, 0.75]) {
      await tester.tapAt(
        Offset(reader.left + reader.width * fraction, reader.center.dy),
      );
      await tester.pumpAndSettle();
      expect(find.byTooltip('阅读菜单'), findsOneWidget);
      expect(indicator(tester), initial);
      await controls(tester);
    }
    await tester.tapAt(
      Offset(reader.left + reader.width * 0.8, reader.center.dy),
    );
    await tester.pumpAndSettle();
    expect(indicator(tester), startsWith('2 /'));
    expect(find.byTooltip('阅读菜单'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'paged reflow keeps a long paragraph character anchor and source font without refetching',
    (tester) async {
      tester.view.physicalSize = const Size(800, 600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await open(tester, singleParagraph: true, fontFamily: 'source-required');
      for (var i = 0; i < 5; i++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
        await tester.pumpAndSettle();
      }
      Text firstText() => tester.widget<Text>(
        find
            .descendant(
              of: find.byKey(const ValueKey('novel-current-page')),
              matching: find.byType(Text),
            )
            .first,
      );
      String firstWord() =>
          RegExp(r'word\d+').firstMatch(firstText().data!)!.group(0)!;
      final beforeResize = firstWord();
      expect(beforeResize, isNot('word0'));
      final reader = tester.getRect(find.byType(NovelReaderPage));
      await tester.tapAt(Offset(reader.right - 20, reader.center.dy));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 80));
      tester.view.physicalSize = const Size(620, 600);
      await tester.pumpAndSettle();
      expect(firstText().data, contains(beforeResize));
      expect(firstText().style!.fontFamily, 'source-required');
      final beforeFontChange = firstWord();
      await controls(tester);
      await tester.tap(find.byTooltip('文字样式'));
      await tester.pumpAndSettle();
      final size = tester
          .widgetList<Slider>(find.byType(Slider))
          .firstWhere((slider) => slider.max == 32);
      size.onChanged!(24);
      await tester.pump();
      await tester.ensureVisible(find.widgetWithText(FilledButton, '完成'));
      await tester.tap(find.widgetWithText(FilledButton, '完成'));
      await settle(tester);
      expect(firstText().data, contains(beforeFontChange));
      expect(firstText().style!.fontFamily, 'source-required');
      expect(firstText().style!.fontSize, 24);
      expect(
        _Content.requests,
        1,
        reason: 'style/width reflow must reuse the loaded chapter',
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'card mode preserves reflow anchor, cancels short drag and commits one long drag',
    (tester) async {
      await open(tester);
      for (var i = 0; i < 3; i++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
        await tester.pumpAndSettle();
      }
      final before = indicator(tester);
      await controls(tester);
      await mode(tester, '卡片翻页');
      expect(indicator(tester), before);
      expect(NovelReaderSettings.load(preferences).mode, NovelReadingMode.card);
      await controls(tester);
      final center = tester.getCenter(find.byType(NovelReaderPage));
      final gesture = await tester.startGesture(center);
      await gesture.moveBy(const Offset(-50, 0));
      await tester.pump(const Duration(seconds: 1));
      await gesture.up();
      await tester.pumpAndSettle();
      expect(indicator(tester), before);
      await tester.dragFrom(center, const Offset(-500, 0));
      await tester.pumpAndSettle();
      expect(indicator(tester), startsWith('5 /'));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'scroll seeking returns to the same neighborhood when switching back to pages',
    (tester) async {
      await open(tester);
      await controls(tester);
      await mode(tester, '上下滚动');
      final slider = tester.widget<Slider>(find.byType(Slider));
      slider.onChanged!(30);
      await settle(tester);
      final sought = tester.widget<Slider>(find.byType(Slider));
      expect(
        sought.value,
        closeTo(30, 0.1),
        reason: 'seek thumb must publish the actual positioned-list result',
      );
      expect(find.text('50%'), findsOneWidget);
      await mode(tester, '左右翻页');
      final page = int.parse(indicator(tester).split(' / ').first);
      expect(
        page,
        greaterThan(10),
        reason: 'scroll anchor must not reset to chapter start',
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'chapter load errors retain working catalog and touch back navigation',
    (tester) async {
      await open(tester, failFirstChapter: true);
      expect(
        find.textContaining('Chapter temporarily unavailable'),
        findsOneWidget,
      );
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(find.text('Reader landing'), findsOneWidget);
      tester.state<NavigatorState>(find.byType(Navigator)).pushNamed('/reader');
      await settle(tester);
      await tester.tap(find.byTooltip('章节目录'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Second chapter').last);
      await settle(tester);
      await controls(tester);
      expect(find.textContaining('Book · Second chapter'), findsOneWidget);
      expect(indicator(tester), startsWith('1 /'));
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(find.text('Reader landing'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'search finds a chapter title, jumps to it, and one action returns to the original page',
    (tester) async {
      await open(tester);
      for (var i = 0; i < 3; i++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
        await tester.pumpAndSettle();
      }
      final origin = indicator(tester);
      expect(origin, startsWith('4 /'));
      await controls(tester);
      await tester.tap(find.byTooltip('搜索'));
      await tester.pumpAndSettle();
      await search(tester, 'Second chapter');
      expect(find.text('章节标题'), findsOneWidget);
      expect(find.text('First chapter'), findsNothing);
      await tester.tap(find.text('Second chapter').last);
      await settle(tester);
      expect(find.textContaining('Book · Second chapter'), findsOneWidget);
      expect(indicator(tester), startsWith('1 /'));
      expect(find.text('返回原处'), findsOneWidget);

      await tester.tap(find.text('返回原处'));
      await settle(tester);
      expect(find.textContaining('Book · First chapter'), findsOneWidget);
      expect(indicator(tester), origin);
      expect(find.text('返回原处'), findsNothing);
      expect(
        _Content.requests,
        2,
        reason: 'search must reuse chapter bodies, never refetch them',
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('multiple searches keep the original chapter available offline', (
    tester,
  ) async {
    await open(
      tester,
      marker: 'original-marker',
      chapters: [
        for (final id in ['one', 'two', 'three', 'four'])
          Chapter(
            sourceId: 'reader-controls',
            remoteId: id,
            title: 'Title $id',
          ),
      ],
    );
    _Content.failFirstChapter = true;
    _Content.marker = null;
    await controls(tester);
    for (final id in ['two', 'three', 'four']) {
      await tester.tap(find.byTooltip('搜索'));
      await tester.pumpAndSettle();
      await search(tester, 'Title $id');
      await tester.tap(find.text('Title $id').last);
      await settle(tester);
      expect(find.text('Book · Title $id'), findsOneWidget);
    }
    await tester.tap(find.byTooltip('搜索'));
    await tester.pumpAndSettle();
    await search(tester, 'original-marker');
    expect(find.text('其他章节正文'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tester.tap(find.text('返回原处'));
    await settle(tester);
    expect(find.text('Book · Title one'), findsOneWidget);
    expect(find.textContaining('original-marker'), findsWidgets);
    expect(_Content.requests, 4);
  });
  testWidgets(
    'search jumps inside the current chapter and returns to the committed page',
    (tester) async {
      await open(tester, marker: 'unique-needle-sentence');
      for (var i = 0; i < 4; i++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
        await tester.pumpAndSettle();
      }
      final origin = indicator(tester);
      await controls(tester);
      await tester.tap(find.byTooltip('搜索'));
      await tester.pumpAndSettle();
      await search(tester, 'unique-needle');
      expect(find.text('本章正文'), findsOneWidget);
      await tester.tap(find.textContaining('unique-needle-sentence').last);
      await settle(tester);
      expect(indicator(tester), startsWith('1 /'));
      expect(
        _Content.requests,
        1,
        reason: 'in-chapter search is answered from the loaded blocks',
      );
      await tester.tap(find.text('返回原处'));
      await settle(tester);
      expect(indicator(tester), origin);
      expect(find.text('返回原处'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'cross-chapter body search only reads downloaded bodies and never requests the source',
    (tester) async {
      await open(
        tester,
        seed: (db) async {
          await DownloadRepository(db).saveChapterContent(
            const Chapter(
              sourceId: 'reader-controls',
              remoteId: 'two',
              title: 'Second chapter',
              content: ChapterContent(text: '离线段落里藏着离线暗号。'),
            ),
            itemSourceId: 'reader-controls',
            itemRemoteId: 'book',
          );
        },
      );
      expect(_Content.requests, 1);
      await controls(tester);
      await tester.tap(find.byTooltip('搜索'));
      await tester.pumpAndSettle();
      await search(tester, '离线暗号');
      expect(find.text('其他章节正文'), findsOneWidget);
      expect(
        _Content.requests,
        1,
        reason: 'search must not fetch chapters that were never downloaded',
      );
      await tester.tap(find.textContaining('离线暗号').last);
      await settle(tester);
      expect(find.textContaining('Book · Second chapter'), findsOneWidget);
      expect(find.textContaining('离线暗号'), findsWidgets);
      expect(
        _Content.requests,
        1,
        reason: 'the downloaded body is read offline, not requested again',
      );
      await tester.tap(find.text('返回原处'));
      await settle(tester);
      expect(find.textContaining('Book · First chapter'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'scroll mode search return restores the reading neighborhood and resumes saving',
    (tester) async {
      await open(tester, marker: 'scroll-needle');
      await controls(tester);
      await mode(tester, '上下滚动');
      tester.widget<Slider>(find.byType(Slider)).onChanged!(20);
      await settle(tester);
      final origin = tester.widget<Slider>(find.byType(Slider)).value;
      expect(origin, greaterThan(1));
      await tester.tap(find.byTooltip('搜索'));
      await tester.pumpAndSettle();
      await search(tester, 'scroll-needle');
      await tester.tap(find.textContaining('scroll-needle').last);
      await settle(tester);
      expect(
        tester.widget<Slider>(find.byType(Slider)).value,
        lessThan(origin),
        reason: 'the needle sits at the chapter start',
      );
      await tester.tap(find.text('返回原处'));
      await settle(tester);
      expect(
        tester.widget<Slider>(find.byType(Slider)).value,
        closeTo(origin, 1.0),
        reason: 'scroll mode returns to the same block and offset',
      );
      expect(find.text('返回原处'), findsNothing);
      expect(_Content.requests, 1);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('narrow phone chrome keeps search reachable without overflow', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await open(tester);
    await controls(tester);
    expect(find.byTooltip('搜索'), findsOneWidget);
    await tester.tap(find.byTooltip('搜索'));
    await tester.pumpAndSettle();
    await search(tester, 'First');
    expect(find.text('章节标题'), findsOneWidget);
    await tester.tap(find.text('First chapter').last);
    await settle(tester);
    expect(find.textContaining('Book · First chapter'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'interface scaling does not change independently configured reading layout',
    (tester) async {
      await open(tester, scale: 2);
      final bodyText = tester
          .widgetList<Text>(find.byType(Text))
          .firstWhere((text) => (text.data ?? '').contains('Paragraph 0'));
      expect(bodyText.textScaler, TextScaler.noScaling);
      await controls(tester);
      await tester.tap(find.byTooltip('文字样式'));
      await tester.pumpAndSettle();
      final context = tester.element(find.text('文字样式'));
      expect(MediaQuery.textScalerOf(context).scale(14), 28);
      await tester.pumpAndSettle();
      final size = tester
          .widgetList<Slider>(find.byType(Slider))
          .firstWhere((slider) => slider.max == 32);
      size.onChanged!(24);
      await tester.pump();
      await tester.ensureVisible(find.widgetWithText(FilledButton, '完成'));
      await tester.tap(find.widgetWithText(FilledButton, '完成'));
      await settle(tester);
      expect(NovelReaderSettings.load(preferences).fontSize, 24);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Windows paged and card wheel turns one page per inertial burst without stealing overlays',
    (tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.windows;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);
      await open(tester);
      for (final label in ['左右翻页', '卡片翻页']) {
        if (label != '左右翻页') {
          await controls(tester);
          await mode(tester, label);
          await controls(tester);
        }
        final before = indicator(tester);
        final pageBefore = int.parse(before.split(' / ').first);
        final center = tester.getCenter(find.byType(NovelReaderPage));
        // Send an inertial wheel burst spanning past the 180ms page turn animation.
        await tester.sendEventToBinding(
          PointerScrollEvent(
            position: center,
            scrollDelta: const Offset(0, 120),
          ),
        );
        await tester.pump(const Duration(milliseconds: 100));
        await tester.sendEventToBinding(
          PointerScrollEvent(
            position: center,
            scrollDelta: const Offset(0, 60),
          ),
        );
        await tester.pump(const Duration(milliseconds: 120));
        await tester.sendEventToBinding(
          PointerScrollEvent(
            position: center,
            scrollDelta: const Offset(0, 20),
          ),
        );
        await tester.pumpAndSettle();
        final afterBurst = int.parse(indicator(tester).split(' / ').first);
        expect(
          afterBurst,
          pageBefore + 1,
          reason: '$label wheel inertia must not skip multiple pages',
        );

        // After inertia settles (>240ms), another wheel tick turns one more page.
        await tester.pump(const Duration(milliseconds: 260));
        await tester.sendEventToBinding(
          PointerScrollEvent(
            position: center,
            scrollDelta: const Offset(0, 120),
          ),
        );
        await tester.pumpAndSettle();
        expect(int.parse(indicator(tester).split(' / ').first), pageBefore + 2);

        // While chrome overlay is open, wheel does not turn underlying pages.
        await controls(tester);
        await tester.pump(const Duration(milliseconds: 260));
        await tester.sendEventToBinding(
          PointerScrollEvent(
            position: center,
            scrollDelta: const Offset(0, 120),
          ),
        );
        await tester.pumpAndSettle();
        expect(int.parse(indicator(tester).split(' / ').first), pageBefore + 2);
        await controls(tester);
      }
      expect(tester.takeException(), isNull);
      debugDefaultTargetPlatformOverride = null;
    },
  );

  testWidgets(
    'Windows scroll mode uses PageDown/Space/PageUp per screen and Esc closes overlays before popping',
    (tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.windows;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);
      await open(tester);
      await controls(tester);
      await mode(tester, '上下滚动');

      double scrollProgress() =>
          tester.widget<Slider>(find.byType(Slider)).value;

      // Chrome is still visible right after closing settings; Esc closes chrome first.
      expect(find.byTooltip('阅读菜单'), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.byTooltip('阅读菜单'), findsNothing);
      expect(find.byType(NovelReaderPage), findsOneWidget);

      await controls(tester);
      final start = scrollProgress();
      await controls(tester);

      await tester.sendKeyEvent(LogicalKeyboardKey.pageDown);
      await settle(tester);
      await controls(tester);
      final afterPageDown = scrollProgress();
      expect(afterPageDown, greaterThan(start));
      await controls(tester);

      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await settle(tester);
      await controls(tester);
      final afterSpace = scrollProgress();
      expect(afterSpace, greaterThan(afterPageDown));
      await controls(tester);

      await tester.sendKeyEvent(LogicalKeyboardKey.pageUp);
      await settle(tester);
      await controls(tester);
      final afterPageUp = scrollProgress();
      expect(afterPageUp, lessThan(afterSpace));

      // Open dialog overlay: Esc closes dialog first, then chrome, then pops reader.
      await tester.tap(find.byTooltip('章节目录'));
      await tester.pumpAndSettle();
      expect(find.text('章节目录'), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.text('章节目录'), findsNothing);
      expect(find.byTooltip('阅读菜单'), findsOneWidget);
      expect(find.byType(NovelReaderPage), findsOneWidget);

      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.byTooltip('阅读菜单'), findsNothing);
      expect(find.byType(NovelReaderPage), findsOneWidget);

      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.text('Reader landing'), findsOneWidget);
      expect(tester.takeException(), isNull);
      debugDefaultTargetPlatformOverride = null;
    },
  );

  testWidgets(
    'Windows widescreen centers max-width body in paged, card, and scroll modes while keeping narrow Windows and Android unchanged',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      // 1. Wide Windows (1280x720): centered 760px single column in paged, card, scroll.
      debugDefaultTargetPlatformOverride = TargetPlatform.windows;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);
      tester.view.physicalSize = const Size(1280, 720);
      await open(tester);

      final pagedRect = tester.getRect(
        find.byKey(const ValueKey('novel-current-page')),
      );
      expect(pagedRect.width, closeTo(novelDesktopMaxContentWidth, 0.5));
      expect(
        pagedRect.left,
        closeTo((1280 - novelDesktopMaxContentWidth) / 2, 0.5),
      );
      expect(
        pagedRect.right,
        closeTo(1280 - (1280 - novelDesktopMaxContentWidth) / 2, 0.5),
      );

      // Center tap toggles controls even on wide window; right tap turns page.
      final readerRect = tester.getRect(find.byType(NovelReaderPage));
      await tester.tapAt(readerRect.center);
      await tester.pumpAndSettle();
      expect(find.byTooltip('阅读菜单'), findsOneWidget);
      await mode(tester, '卡片翻页');
      await controls(tester);

      final cardRect = tester.getRect(
        find.byKey(const ValueKey('novel-current-page')),
      );
      expect(cardRect.width, closeTo(novelDesktopMaxContentWidth, 0.5));
      expect(
        cardRect.left,
        closeTo((1280 - novelDesktopMaxContentWidth) / 2, 0.5),
      );

      await controls(tester);
      await mode(tester, '上下滚动');
      await controls(tester);
      final scrollParagraph = find
          .byWidgetPredicate(
            (widget) =>
                widget is Text && (widget.data ?? '').contains('Paragraph 0'),
          )
          .first;
      final scrollRect = tester.getRect(scrollParagraph);
      expect(scrollRect.width, closeTo(novelDesktopMaxContentWidth, 0.5));
      expect(
        scrollRect.left,
        closeTo((1280 - novelDesktopMaxContentWidth) / 2, 0.5),
      );

      // 2. Narrow Windows (640x720): reverts to regular pageMargin (20px each side).
      await controls(tester);
      await mode(tester, '左右翻页');
      await controls(tester);
      tester.view.physicalSize = const Size(640, 720);
      await tester.pumpAndSettle();
      final narrowRect = tester.getRect(
        find.byKey(const ValueKey('novel-current-page')),
      );
      expect(narrowRect.width, closeTo(600, 0.5));
      expect(narrowRect.left, closeTo(20, 0.5));

      // 3. Wide Android (1280x720): full width minus pageMargin, no desktop clamp.
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      tester.view.physicalSize = const Size(1280, 720);
      await tester.pumpWidget(const SizedBox());
      await settle(tester);
      await open(tester);
      final androidPaged = tester.getRect(
        find.byKey(const ValueKey('novel-current-page')),
      );
      expect(androidPaged.width, closeTo(1240, 0.5));
      expect(androidPaged.left, closeTo(20, 0.5));
      await controls(tester);
      await mode(tester, '上下滚动');
      await controls(tester);
      final androidScroll = tester.getRect(
        find
            .byWidgetPredicate(
              (widget) =>
                  widget is Text && (widget.data ?? '').contains('Paragraph 0'),
            )
            .first,
      );
      expect(androidScroll.width, closeTo(1240, 0.5));
      expect(androidScroll.left, closeTo(20, 0.5));
      expect(tester.takeException(), isNull);
      debugDefaultTargetPlatformOverride = null;
    },
  );

  testWidgets(
    'Windows wide-to-narrow resize reflow restores committed character anchor in paged and scroll modes',
    (tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.windows;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);
      tester.view.physicalSize = const Size(1280, 720);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await open(tester, singleParagraph: true);
      for (var i = 0; i < 4; i++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
        await tester.pumpAndSettle();
      }
      Text firstText() => tester.widget<Text>(
        find
            .descendant(
              of: find.byKey(const ValueKey('novel-current-page')),
              matching: find.byType(Text),
            )
            .first,
      );
      String firstWord() =>
          RegExp(r'word\d+').firstMatch(firstText().data!)!.group(0)!;
      final committed = firstWord();
      expect(committed, isNot('word0'));

      // Start an uncommitted page turn animation, then resize from wide to narrow.
      final reader = tester.getRect(find.byType(NovelReaderPage));
      await tester.tapAt(Offset(reader.right - 20, reader.center.dy));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 60));
      tester.view.physicalSize = const Size(620, 720);
      await tester.pumpAndSettle();
      expect(firstText().data, contains(committed));

      // Resize back to wide: committed anchor still preserved without refetching.
      final afterNarrow = firstWord();
      tester.view.physicalSize = const Size(1280, 720);
      await tester.pumpAndSettle();
      expect(firstText().data, contains(afterNarrow));
      expect(_Content.requests, 1);

      // Scroll mode resize preserves reading neighborhood.
      await tester.pumpWidget(const SizedBox());
      await settle(tester);
      await open(tester);
      await controls(tester);
      await mode(tester, '上下滚动');
      tester.widget<Slider>(find.byType(Slider)).onChanged!(30);
      await settle(tester);
      expect(
        tester.widget<Slider>(find.byType(Slider)).value,
        closeTo(30, 0.5),
      );
      tester.view.physicalSize = const Size(620, 720);
      await settle(tester);
      expect(
        tester.widget<Slider>(find.byType(Slider)).value,
        closeTo(30, 1.0),
      );
      expect(tester.takeException(), isNull);
      debugDefaultTargetPlatformOverride = null;
    },
  );

  testWidgets(
    'Windows novel reader toggles fullscreen with F, unwinds overlays before fullscreen on Esc, restores on back/dispose, and hides screen orientation',
    (tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.windows;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);
      final fullscreenCalls = <bool>[];
      await open(
        tester,
        onPlatformCall: (call) async {
          if (call.method == 'setWindowFullscreen') {
            final enabled = (call.arguments as Map)['enabled'] as bool;
            fullscreenCalls.add(enabled);
            return enabled;
          }
          return null;
        },
      );

      // Windows settings hides useless screen orientation.
      await controls(tester);
      await tester.tap(find.byTooltip('阅读菜单'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('阅读设置'));
      await tester.pumpAndSettle();
      expect(find.text('屏幕方向'), findsNothing);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();

      // F toggles fullscreen even while chrome is visible.
      await tester.sendKeyEvent(LogicalKeyboardKey.keyF);
      await tester.pump();
      expect(fullscreenCalls, [true]);
      expect(find.byTooltip('退出全屏'), findsOneWidget);

      // Open dialog: Esc closes dialog -> closes chrome -> exits fullscreen -> pops.
      await tester.tap(find.byTooltip('章节目录'));
      await tester.pumpAndSettle();
      expect(find.text('章节目录'), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.text('章节目录'), findsNothing);
      expect(find.byTooltip('阅读菜单'), findsOneWidget);
      expect(fullscreenCalls, [true]);

      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.byTooltip('阅读菜单'), findsNothing);
      expect(fullscreenCalls, [true]);

      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pump();
      expect(fullscreenCalls, [true, false]);
      expect(find.byType(NovelReaderPage), findsOneWidget);

      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.text('Reader landing'), findsOneWidget);

      // Back button restores fullscreen before leaving.
      tester.state<NavigatorState>(find.byType(Navigator)).pushNamed('/reader');
      await settle(tester);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyF);
      await tester.pump();
      await controls(tester);
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(fullscreenCalls, [true, false, true, false]);
      expect(find.text('Reader landing'), findsOneWidget);

      // Direct disposal restores fullscreen.
      tester.state<NavigatorState>(find.byType(Navigator)).pushNamed('/reader');
      await settle(tester);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyF);
      await tester.pump();
      expect(fullscreenCalls, [true, false, true, false, true]);
      await tester.pumpWidget(const SizedBox());
      await settle(tester);
      expect(fullscreenCalls, [true, false, true, false, true, false]);

      // Android retains screen orientation in novel settings.
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      await open(tester);
      await controls(tester);
      await tester.tap(find.byTooltip('阅读菜单'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('阅读设置'));
      await tester.pumpAndSettle();
      expect(find.text('屏幕方向'), findsOneWidget);
      expect(tester.takeException(), isNull);
      debugDefaultTargetPlatformOverride = null;
    },
  );
}
