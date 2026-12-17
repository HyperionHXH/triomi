import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
// ignore: depend_on_referenced_packages
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:triomi/core/db/database_provider.dart';
import 'package:triomi/core/models/chapter.dart';
import 'package:triomi/core/models/media_item.dart';
import 'package:triomi/core/models/media_type.dart';
import 'package:triomi/core/models/source_descriptor.dart';
import 'package:triomi/core/router/app_router.dart';
import 'package:triomi/core/source/source_api.dart';
import 'package:triomi/core/source/source_providers.dart';
import 'package:triomi/core/source/source_registry.dart';
import 'package:triomi/core/storage/preferences.dart';
import 'package:triomi/core/storage/secure_store.dart';
import 'package:triomi/core/theme/app_theme.dart';
import 'package:triomi/features/library/data/library_repository.dart';
import 'package:triomi/features/novel/novel_book_card.dart';

import '../test/fixtures/fake_preferences.dart';
import '../test/fixtures/test_database.dart';
import 'fixtures/ios_test_binding.dart';

class _NovelPaths extends PathProviderPlatform {
  _NovelPaths(this.path);

  final String path;

  @override
  Future<String?> getApplicationDocumentsPath() async => path;
}

const _books = [
  MediaItem(
    sourceId: 'layout-novel',
    remoteId: '1',
    type: MediaType.novel,
    title: '纸页上的旅行',
    author: '测试作者甲',
    description: '从海边列车启程的故事。简介保留在书卡内，长标题也能在窄窗阅读。',
    tags: ['旅行', '日常'],
  ),
  MediaItem(
    sourceId: 'layout-novel',
    remoteId: '2',
    type: MediaType.novel,
    title: '雨后书店',
    author: '测试作者乙',
    description: '旧书店打开前，一位客人带来了一封来自远方的信。',
    tags: ['奇幻'],
  ),
];

class _LayoutNovel extends ContentSource
    implements DiscoverProvider, DetailProvider, ContentProvider {
  @override
  SourceDescriptor get descriptor => const SourceDescriptor(
    id: 'layout-novel',
    name: '验收小说源',
    type: MediaType.novel,
    kind: SourceKind.builtin,
    capabilities: {
      SourceCapability.discover,
      SourceCapability.detail,
      SourceCapability.content,
    },
  );

  @override
  List<DiscoverFeed> get feeds => const [
    DiscoverFeed(id: 'hot', name: '热门'),
    DiscoverFeed(id: 'new', name: '更新'),
  ];

  @override
  Future<List<MediaItem>> discover(DiscoverFeed feed, {int page = 1}) async =>
      page == 1 ? _books : [];

  @override
  Future<MediaItem> detail(MediaItem item) async => item;

  @override
  Future<List<Chapter>> chapters(MediaItem item) async => [
    for (final (index, title) in const [(1, '海边的晨光'), (2, '第二封信')])
      Chapter(
        sourceId: descriptor.id,
        remoteId: '${item.remoteId}:$index',
        title: title,
        volumeTitle: '第一卷',
        number: index.toDouble(),
      ),
  ];

  @override
  Future<ChapterContent> content(Chapter chapter) async => ChapterContent(
    text: List.filled(16, '${chapter.title}。风把窗边的书页轻轻掀开。').join('\n\n'),
  );
}

class _LayoutSources extends SourceRegistryController {
  @override
  Future<SourceRegistrySnapshot> build() async {
    final source = _LayoutNovel();
    return SourceRegistrySnapshot(
      entries: [
        SourceEntry(
          descriptor: source.descriptor,
          source: source,
          enabled: true,
        ),
      ],
      failures: const [],
    );
  }
}

void main() {
  if (Platform.isIOS) {
    initializeIosIntegrationBinding();
  } else {
    IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  }
  testWidgets('Novel workspace, detail and reader retain usable controls', (
    tester,
  ) async {
    if (!Platform.isIOS) {
      tester.view.physicalSize = const Size(1360, 850);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final documents = await Directory.systemTemp.createTemp(
        'triomi-novel-live-',
      );
      final previousPaths = PathProviderPlatform.instance;
      PathProviderPlatform.instance = _NovelPaths(documents.path);
      addTearDown(() async {
        PathProviderPlatform.instance = previousPaths;
        await documents.delete(recursive: true);
      });
    }
    final db = openTestDatabase();
    await LibraryRepository(db).addToLibrary(_books.first);
    final router = AppRouter.create(initialLocation: AppRoutes.novel);
    final scope = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(db),
        preferencesProvider.overrideWithValue(memoryPreferences()),
        secureStoreProvider.overrideWithValue(MemorySecureStore()),
        sourcesProvider.overrideWith(_LayoutSources.new),
      ],
    );
    final frame = GlobalKey();
    const output = String.fromEnvironment('TRIOMI_NOVEL_SCREENSHOTS');
    Future<void> capture(String name) async {
      if (Platform.isIOS) {
        await captureIosDeviceEvidence('sync231-novel-$name');
        return;
      }
      if (output.isEmpty) return;
      final boundary =
          frame.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await boundary.toImage();
      try {
        final bytes = (await image.toByteData(format: ui.ImageByteFormat.png))!;
        await Directory(output).create(recursive: true);
        await File('$output/$name.png')
            .writeAsBytes(bytes.buffer.asUint8List());
      } finally {
        image.dispose();
      }
    }

    Future<void> visible(Finder finder) async {
      for (var i = 0; i < 80 && finder.hitTestable().evaluate().isEmpty; i++) {
        await tester.pump(const Duration(milliseconds: 30));
      }
      expect(finder.hitTestable(), findsOneWidget);
    }

    try {
      await tester.pumpWidget(
        RepaintBoundary(
          key: frame,
          child: UncontrolledProviderScope(
            container: scope,
            child: MaterialApp.router(
              theme: AppTheme.light(),
              darkTheme: AppTheme.dark(),
              debugShowCheckedModeBanner: false,
              routerConfig: router,
            ),
          ),
        ),
      );
      final neighboring = find.text(_books.last.title);
      await visible(neighboring);
      final cards = find.byType(NovelBookCard);
      final firstTop = tester.getTopLeft(cards.first).dy;
      final lastTop = tester.getTopLeft(cards.last).dy;
      final width =
          tester.view.physicalSize.width / tester.view.devicePixelRatio;
      if (Platform.isIOS && width < 920) {
        expect(lastTop, greaterThan(firstTop));
      } else {
        expect(lastTop, closeTo(firstTop, 1));
      }
      await capture('discovery');
      await tester.tap(find.text('书架'));
      await visible(find.text('已下载'));
      await visible(find.text(_books.first.title));
      expect(neighboring, findsNothing);
      await capture('shelf');
      await tester.tap(find.text(_books.first.title));
      await visible(find.text('开始阅读'));
      await tester.tap(find.text('章节'));
      await visible(find.text('第一卷'));
      await tester.tap(find.text('第一卷'));
      await visible(find.text('海边的晨光'));
      await capture('catalog');
      final read = find.widgetWithText(FilledButton, '开始阅读');
      await tester.ensureVisible(read);
      await tester.tap(read.hitTestable());
      final body = find.textContaining('风把窗边');
      for (var i = 0; i < 80 && body.evaluate().isEmpty; i++) {
        await tester.pump(const Duration(milliseconds: 30));
      }
      expect(body, findsWidgets);
      await tester.tapAt(tester.getCenter(find.byType(Scaffold).last));
      await visible(find.byTooltip('文字样式'));
      await capture('reader');
      await tester.tap(find.byTooltip('章节目录'));
      await visible(find.text('第二封信'));
      await tester.tap(find.text('第二封信'));
      await visible(find.textContaining('纸页上的旅行 · 第二封信'));
      await tester.tap(find.byTooltip('搜索'));
      final searchInput = find.descendant(
        of: find.byType(Dialog),
        matching: find.byType(TextField),
      );
      await visible(searchInput);
      await tester.enterText(searchInput, '风把窗边');
      final resultTitle = find
          .byWidgetPredicate(
            (widget) =>
                widget is Text &&
                widget.data == null &&
                (widget.textSpan?.toPlainText().contains('风把窗边') ?? false),
          )
          .first;
      final resultRow = find
          .ancestor(of: resultTitle, matching: find.byType(ListTile))
          .first;
      await visible(find.text('本章正文'));
      await visible(resultTitle);
      await capture('reader-search');
      await tester.tap(resultRow);
      await visible(find.text('返回原处'));
      await tester.tap(find.text('返回原处'));
      await tester.pumpAndSettle();
      expect(find.text('返回原处'), findsNothing);
    } finally {
      await tester.pumpWidget(const SizedBox.shrink());
      router.dispose();
      scope.dispose();
      await db.close();
    }
  }, skip: !(Platform.isWindows || Platform.isIOS));
}
