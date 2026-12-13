import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:path_provider/path_provider.dart';
import 'package:triomi/core/db/database_provider.dart';
import 'package:triomi/core/models/chapter.dart';
import 'package:triomi/core/models/media_item.dart';
import 'package:triomi/core/models/media_type.dart';
import 'package:triomi/core/router/app_router.dart';
import 'package:triomi/core/source/source_providers.dart';
import 'package:triomi/core/storage/preferences.dart';
import 'package:triomi/core/storage/secure_store.dart';
import 'package:triomi/core/theme/app_theme.dart';
import 'package:triomi/features/downloads/data/download_providers.dart';
import 'package:triomi/features/downloads/data/download_repository.dart';
import 'package:triomi/features/library/data/library_repository.dart';

import '../test/fixtures/fake_http_client.dart';
import '../test/fixtures/fake_preferences.dart';
import '../test/fixtures/test_database.dart';

class _IdleQueue extends DownloadController {
  @override
  Future<List<DownloadGroup>> build() async => [];
  @override
  Future<void> resume() async {}
}

void main({Future<void> Function(String name)? capture}) {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets(
    'native downloads and history keep media, search and reading state separate',
    (tester) async {
      if (!tester.testTextInput.isRegistered) {
        tester.testTextInput.register();
        addTearDown(tester.testTextInput.unregister);
      }
      final db = openTestDatabase();
      final library = LibraryRepository(db);
      final downloads = DownloadRepository(db);
      final router = AppRouter.create(initialLocation: AppRoutes.downloads);
      final container = ProviderContainer(
        overrides: [
          databaseProvider.overrideWithValue(db),
          preferencesProvider.overrideWithValue(memoryPreferences()),
          secureStoreProvider.overrideWithValue(MemorySecureStore()),
          downloadsProvider.overrideWith(_IdleQueue.new),
          sourceHttpClientProvider.overrideWithValue(
            FakeHttpClient((_) async => throw StateError('offline acceptance')),
          ),
        ],
      );
      final boundary = GlobalKey();
      Future<void> see(Finder finder) async {
        for (var i = 0; i < 100 && finder.evaluate().isEmpty; i++) {
          await tester.pump(const Duration(milliseconds: 40));
        }
        expect(finder, findsWidgets);
      }

      Future<void> shot(String name) async {
        await tester.pumpAndSettle();
        if (capture != null) {
          await capture(name);
          return;
        }
        final render =
            boundary.currentContext!.findRenderObject()!
                as RenderRepaintBoundary;
        final image = await render.toImage(pixelRatio: 1.5);
        try {
          final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
          final dir = Platform.isAndroid
              ? (await getExternalStorageDirectory())!
              : Directory('${Directory.systemTemp.path}/triomi-0190-evidence');
          await dir.create(recursive: true);
          final path = '${dir.path}/$name.png';
          await File(path).writeAsBytes(bytes!.buffer.asUint8List());
          debugPrint('MEDIA_RECORD_SCREENSHOT=$path');
        } finally {
          image.dispose();
        }
      }

      const names = {
        MediaType.anime: '海风动画',
        MediaType.manga: '纸上漫画',
        MediaType.novel: '远航小说',
      };
      try {
        for (final type in MediaType.values) {
          final item = MediaItem(
            sourceId: 'acceptance-${type.name}',
            remoteId: 'book',
            type: type,
            title: names[type]!,
          );
          final chapters = [
            for (var i = 1; i <= 2; i++)
              Chapter(
                sourceId: item.sourceId,
                remoteId: 'chapter-$i',
                title: '第 $i ${type == MediaType.anime ? '集' : '章'}',
                sortIndex: i - 1,
              ),
          ];
          await library.cacheItem(item);
          await library.saveChapters(
            itemSourceId: item.sourceId,
            itemRemoteId: item.remoteId,
            chapters: chapters,
          );
          for (final chapter in chapters) {
            if (type == MediaType.novel) {
              await downloads.saveChapterContent(
                chapter.copyWith(
                  content: const ChapterContent(text: '离线验收正文。'),
                ),
              );
            } else {
              final id = await downloads.enqueue(
                sourceId: item.sourceId,
                remoteId: item.remoteId,
                chapter: chapter,
              );
              await downloads.markDone(id);
            }
          }
          if (type == MediaType.novel) {
            expect(
              await downloads.listForItem(item.sourceId, item.remoteId),
              isEmpty,
            );
          }
          await library.recordHistory(
            sourceId: item.sourceId,
            remoteId: item.remoteId,
            chapter: chapters[0],
            position: 0,
            isComplete: true,
            totalUnits: 20,
          );
          await library.recordHistory(
            sourceId: item.sourceId,
            remoteId: item.remoteId,
            chapter: chapters[1],
            position: type == MediaType.anime ? 95 : 3,
            totalUnits: type == MediaType.anime ? 1400 : 20,
          );
          if (type == MediaType.manga) {
            await library.setChapterRead(
              sourceId: item.sourceId,
              itemRemoteId: item.remoteId,
              chapters: [chapters.first],
              read: true,
            );
          }
        }
        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: RepaintBoundary(
              key: boundary,
              child: MaterialApp.router(
                theme: AppTheme.light(),
                routerConfig: router,
              ),
            ),
          ),
        );
        await see(find.text('海风动画'));
        expect(find.text('纸上漫画'), findsNothing);
        await tester.tap(find.byKey(const ValueKey('download-group-header')));
        await see(find.text('第 1 集'));
        expect(
          tester.widget<Text>(find.text('第 1 集')).style!.color!.a,
          closeTo(0.45, .01),
        );
        expect(find.byTooltip('播放已下载视频'), findsNWidgets(2));
        await shot('downloads-anime');
        await tester.tap(find.text('漫画'));
        await see(find.text('纸上漫画'));
        expect(find.text('海风动画'), findsNothing);
        await tester.tap(find.byKey(const ValueKey('download-group-header')));
        await see(find.text('第 1 章'));
        expect(
          tester.widget<Text>(find.text('第 1 章')).style!.color!.a,
          closeTo(.45, .01),
        );
        await shot('downloads-manga');
        await tester.enterText(find.byType(TextField), 'missing');
        await see(find.text('没有匹配的作品'));
        await tester.tap(find.text('小说'));
        await see(find.text('远航小说'));
        await tester.tap(find.byKey(const ValueKey('download-group-header')));
        await see(find.text('第 1 章'));
        expect(
          tester.widget<Text>(find.text('第 1 章')).style!.color!.a,
          closeTo(.45, .01),
        );
        expect(find.textContaining('4 / 20 段'), findsOneWidget);
        expect(find.byTooltip('打开章节'), findsNWidgets(2));
        await shot('downloads-novel');
        await tester.tap(find.text('漫画'));
        await see(find.text('没有匹配的作品'));
        await tester.enterText(find.byType(TextField), '纸上');
        await see(find.text('纸上漫画'));
        router.go(AppRoutes.history);
        await see(find.text('海风动画'));
        expect(find.textContaining('已观看 01:35'), findsOneWidget);
        await shot('history-anime');
        await tester.tap(find.text('漫画'));
        await see(find.text('纸上漫画'));
        expect(find.text('海风动画'), findsNothing);
        await shot('history-manga');
        await tester.enterText(find.byType(TextField), 'not-found');
        await see(find.text('没有匹配的作品'));
        await tester.tap(find.text('小说'));
        await see(find.text('远航小说'));
        expect(find.textContaining('4 / 20 段'), findsOneWidget);
        await shot('history-novel');
        expect(tester.takeException(), isNull);
      } finally {
        await tester.pumpWidget(const SizedBox.shrink());
        container.dispose();
        router.dispose();
        await db.close();
      }
    },
  );
}
