import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:triomi/core/db/database_provider.dart';
import 'package:triomi/core/models/media_item.dart';
import 'package:triomi/core/models/media_type.dart';
import 'package:triomi/core/router/app_router.dart';
import 'package:triomi/core/source/source_providers.dart';
import 'package:triomi/core/storage/preferences.dart';
import 'package:triomi/core/storage/secure_store.dart';
import 'package:triomi/core/theme/app_theme.dart';
import 'package:triomi/features/library/data/library_repository.dart';
import 'package:triomi/features/novel/local/local_novel_library.dart';
import 'package:triomi/features/novel/local/local_novel_picker.dart';
import 'package:triomi/features/novel/local/local_novel_ui.dart';
import 'package:triomi/features/novel/reader/novel_reader_page.dart';

import '../test/fixtures/fake_http_client.dart';
import '../test/fixtures/fake_preferences.dart';
import '../test/fixtures/test_database.dart';

List<int> _epub() {
  const files = {
    'mimetype': 'application/epub+zip',
    'META-INF/container.xml': '<container><rootfiles><rootfile full-path="book.opf"/></rootfiles></container>',
    'book.opf': '<package xmlns:dc="http://purl.org/dc/elements/1.1/" version="3.0"><metadata><dc:title>纸上小书</dc:title><dc:creator>本地作者</dc:creator></metadata><manifest><item id="ch" href="chapter.xhtml" media-type="application/xhtml+xml"/></manifest><spine><itemref idref="ch"/></spine></package>',
    'chapter.xhtml': '<html xmlns="http://www.w3.org/1999/xhtml"><body><h1>纸上第一章</h1><p>这本书不需要网络。</p></body></html>',
  };
  final archive = Archive();
  for (final entry in files.entries) {
    final bytes = utf8.encode(entry.value);
    archive.addFile(ArchiveFile(entry.key, bytes.length, bytes));
  }
  return ZipEncoder().encode(archive);
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'staged picker copies import through the shelf and scoped cleanup keeps outside files',
    (tester) async {
      final root = await Directory.systemTemp.createTemp('triomi-novel-import-');
      final db = openTestDatabase();
      final library = LibraryRepository(db);
      final store = LocalNovelLibrary(db, library, documents: () async => root);
      final prefs = memoryPreferences();
      await prefs.set('novel.workspace.tab', 1);
      await prefs.set('novel.shelf.filter', 'local');
      final router = AppRouter.create(initialLocation: AppRoutes.novel);
      final container = ProviderContainer(
        overrides: [
          databaseProvider.overrideWithValue(db),
          preferencesProvider.overrideWithValue(prefs),
          secureStoreProvider.overrideWithValue(MemorySecureStore()),
          localNovelLibraryProvider.overrideWithValue(store),
        ],
      );
      // The native picker stages into Library/Caches/local-novel-input; the
      // fixture uses the same root so cleanup exercises the scoped bridge.
      final cache = Platform.isIOS
          ? await getApplicationCacheDirectory()
          : root;
      final staged = Directory(
        p.join(
          cache.path,
          'local-novel-input',
          'selection-00000000-0000-4000-8000-000000000000',
        ),
      );
      final outside = File(p.join(cache.path, 'triomi-outside-import.txt'));
      Future<void> see(Finder finder) async {
        for (var i = 0; i < 300 && finder.evaluate().isEmpty; i++) {
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 10)),
          );
          await tester.pump(const Duration(milliseconds: 40));
        }
        expect(finder, findsWidgets);
      }

      Future<void> gone(FileSystemEntity entity) async {
        for (var i = 0; i < 300 && entity.existsSync(); i++) {
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 10)),
          );
          await tester.pump(const Duration(milliseconds: 40));
        }
        expect(entity.existsSync(), isFalse);
      }

      try {
        await staged.create(recursive: true);
        final txt = File(p.join(staged.path, '纸上小说.txt'));
        await txt.writeAsString(
          '第一章 起点\n\n海边开始了。\n\n第二章 返程\n\n小船回到了港口。',
        );
        final epub = File(p.join(staged.path, 'example.epub'));
        await epub.writeAsBytes(_epub());
        await outside.writeAsString('not a picker copy');
        final selected = [
          PickedLocalNovel(txt.path, '纸上小说.txt'),
          PickedLocalNovel(epub.path, 'example.epub'),
        ];

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: MaterialApp(
              theme: AppTheme.light(),
              home: Scaffold(
                body: Consumer(
                  builder: (context, ref, _) => Center(
                    child: TextButton(
                      onPressed: () =>
                          unawaited(importLocalNovels(context, ref, files: selected)),
                      child: const Text('import fixture novels'),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.tap(find.text('import fixture novels'));
        await see(find.text('已导入 2 本'));
        if (Platform.isIOS) {
          await gone(txt);
          await gone(epub);
          await gone(staged);
        }

        // Cleanup never follows a path outside the picker-owned cache root.
        await deleteLocalNovelPickerCopies([
          PickedLocalNovel(outside.path, 'triomi-outside-import.txt'),
        ]);
        expect(outside.existsSync(), isTrue);

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: MaterialApp.router(
              theme: AppTheme.light(),
              routerConfig: router,
            ),
          ),
        );
        await see(find.text('纸上小说'));
        await see(find.text('纸上小书'));
        await tester.tap(find.text('纸上小说'));
        await see(find.textContaining('海边开始了'));
        expect(find.byType(NovelReaderPage), findsOneWidget);
      } finally {
        await tester.pumpWidget(const SizedBox.shrink());
        container.dispose();
        router.dispose();
        await db.close();
        await root.delete(recursive: true);
        if (staged.existsSync()) await staged.delete(recursive: true);
        if (outside.existsSync()) await outside.delete();
      }
    },
  );

  testWidgets(
    'local shelf reads TXT and EPUB offline and hides unsupported trial books',
    (tester) async {
      final root = await Directory.systemTemp.createTemp('triomi-novel-live-');
      final db = openTestDatabase();
      final library = LibraryRepository(db);
      final store = LocalNovelLibrary(db, library, documents: () async => root);
      final prefs = memoryPreferences();
      await prefs.set('novel.workspace.tab', 1);
      await prefs.set('novel.shelf.filter', 'local');
      final router = AppRouter.create(initialLocation: AppRoutes.novel);
      final container = ProviderContainer(
        overrides: [
          databaseProvider.overrideWithValue(db),
          preferencesProvider.overrideWithValue(prefs),
          secureStoreProvider.overrideWithValue(MemorySecureStore()),
          localNovelLibraryProvider.overrideWithValue(store),
          sourceHttpClientProvider.overrideWithValue(
            FakeHttpClient((_) async => throw StateError('offline')),
          ),
        ],
      );
      Future<void> see(Finder finder) async {
        for (var i = 0; i < 200 && finder.evaluate().isEmpty; i++) {
          await tester.pump(const Duration(milliseconds: 40));
        }
        expect(finder, findsWidgets);
      }

      Future<void> back() async {
        AppRouter.rootNavigator!.pop();
        await tester.pumpAndSettle();
      }

      try {
        final text = await File('${root.path}/纸上小说.txt')
            .writeAsString('第一章 起点\n\n海边开始了。\n\n第二章 返程\n\n小船回到了港口。');
        final epub = await File('${root.path}/example.epub')
            .writeAsBytes(_epub());
        final unsupported = await File('${root.path}/原页测试.pdf')
            .writeAsString('%PDF-1.4');
        await expectLater(
          store.importFile(unsupported, '原页测试.pdf'),
          throwsFormatException,
        );
        await store.importFile(text, '纸上小说.txt');
        await store.importFile(epub, 'example.epub');
        await library.addToLibrary(
          MediaItem(
            sourceId: localNovelSourceId,
            remoteId: 'a' * 64,
            type: MediaType.novel,
            title: '原页测试',
            url: 'triomi-local-book:pdf',
          ),
        );

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: MaterialApp.router(
              theme: AppTheme.light(),
              routerConfig: router,
            ),
          ),
        );
        await see(find.text('纸上小说'));
        expect(find.text('原页测试'), findsNothing);
        expect(find.byTooltip('导入本地小说'), findsOneWidget);
        expect(find.byTooltip('搜索小说'), findsNothing);
        await tester.tap(find.text('纸上小说'));
        await see(find.textContaining('海边开始了'));
        expect(find.byType(NovelReaderPage), findsOneWidget);
        await tester.tapAt(tester.getCenter(find.byType(NovelReaderPage)));
        await see(find.byTooltip('下一章'));
        await tester.tap(find.byTooltip('下一章'));
        await see(find.textContaining('小船回到了港口'));
        await back();
        await see(find.text('纸上小书'));
        await tester.tap(find.text('纸上小书'));
        await see(find.textContaining('这本书不需要网络'));
        await back();
        await tester.tap(find.text('已下载'));
        await tester.pumpAndSettle();
        expect(find.text('纸上小书'), findsNothing);
        expect(find.text('纸上小说'), findsNothing);
      } finally {
        await tester.pumpWidget(const SizedBox.shrink());
        container.dispose();
        router.dispose();
        await db.close();
        await root.delete(recursive: true);
      }
    },
  );
}
