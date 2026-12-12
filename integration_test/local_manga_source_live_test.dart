import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive_io.dart' as zip;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:path/path.dart' as p;
// ignore: depend_on_referenced_packages
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:triomi/core/db/database_provider.dart';
import 'package:triomi/core/router/app_router.dart';
import 'package:triomi/core/source/source_providers.dart';
import 'package:triomi/core/storage/preferences.dart';
import 'package:triomi/core/storage/secure_store.dart';
import 'package:triomi/core/theme/app_theme.dart';
import 'package:triomi/features/library/data/library_repository.dart';
import 'package:triomi/features/local/local_manga_source.dart';
import 'package:triomi/features/manga/manga_source_page.dart';
import 'package:triomi/features/reader/manga_reader_page.dart';

import '../test/fixtures/fake_http_client.dart';
import '../test/fixtures/fake_preferences.dart';
import '../test/fixtures/test_database.dart';

class _TempDocumentsPathProvider extends PathProviderPlatform {
  _TempDocumentsPathProvider(this.path);

  final String path;

  @override
  Future<String?> getApplicationDocumentsPath() async => path;

  @override
  Future<String?> getApplicationSupportPath() async => path;

  @override
  Future<String?> getTemporaryPath() async => path;
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'Windows local manga folder source scans downloads/local, refreshes, and reads CBZ offline',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 820);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final documents = await Directory.systemTemp.createTemp(
        'triomi-local-manga-live-',
      );
      final localDir = await Directory(
        p.join(documents.path, 'downloads', 'local'),
      ).create(recursive: true);

      final previousPaths = PathProviderPlatform.instance;
      PathProviderPlatform.instance = _TempDocumentsPathProvider(
        documents.path,
      );
      addTearDown(() async {
        PathProviderPlatform.instance = previousPaths;
        await documents.delete(recursive: true);
      });

      final db = openTestDatabase();
      final prefs = memoryPreferences();
      await prefs.set('manga.workspace.tab', 2);
      final router = AppRouter.create(initialLocation: AppRoutes.manga);
      final scope = ProviderContainer(
        overrides: [
          databaseProvider.overrideWithValue(db),
          preferencesProvider.overrideWithValue(prefs),
          secureStoreProvider.overrideWithValue(MemorySecureStore()),
          sourceHttpClientProvider.overrideWithValue(
            FakeHttpClient((_) async => throw StateError('offline local test')),
          ),
        ],
      );

      Future<void> waitFor(Finder finder, {int maxSteps = 120}) async {
        for (var i = 0; i < maxSteps && finder.evaluate().isEmpty; i++) {
          await tester.pump(const Duration(milliseconds: 50));
        }
        expect(finder, findsWidgets);
      }

      try {
        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: scope,
            child: MaterialApp.router(
              theme: AppTheme.light(),
              darkTheme: AppTheme.dark(),
              debugShowCheckedModeBanner: false,
              routerConfig: router,
            ),
          ),
        );

        await waitFor(find.text('本地来源'));
        await tester.tap(find.text('本地来源'));
        await waitFor(find.byType(MangaSourcePage));
        await waitFor(find.text('未发现本地漫画'));
        expect(find.text('选择漫画目录'), findsOneWidget);

        // Populate Komikku-structured series under <documents>/downloads/local/
        final series = await Directory(
          p.join(localDir.path, 'Local Live Series'),
        ).create();
        await File(p.join(series.path, 'cover.jpg')).writeAsBytes(_png(210));
        final ch1 = await Directory(p.join(series.path, 'Chapter 1')).create();
        await File(p.join(ch1.path, '1.png')).writeAsBytes(_png(30));
        await File(p.join(ch1.path, '2.png')).writeAsBytes(_png(60));
        final cbz = zip.Archive()
          ..addFile(zip.ArchiveFile('dir/2.png', _png(90).length, _png(90)))
          ..addFile(zip.ArchiveFile('dir/10.png', _png(150).length, _png(150)));
        await File(
          p.join(series.path, 'Chapter 2.cbz'),
        ).writeAsBytes(zip.ZipEncoder().encode(cbz));

        await tester.tap(find.text('刷新目录'));
        await waitFor(find.text('Local Live Series'));

        await tester.tap(find.text('Local Live Series'));
        await waitFor(find.text('Chapter 1'));
        await waitFor(find.text('Chapter 2'));

        // Open CBZ chapter and verify streaming pages & progress save.
        await tester.tap(find.text('Chapter 2'));
        await waitFor(find.byType(MangaReaderPage));
        await waitFor(find.byType(Slider));
        expect(find.text('1/2'), findsOneWidget);

        tester.widget<Slider>(find.byType(Slider)).onChanged!(2);
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.text('2/2'), findsOneWidget);
        expect(
          await LibraryRepository(db).chapterPositionOf(
            localMangaSourceId,
            'Local Live Series',
            'Local Live Series/Chapter 2.cbz',
          ),
          1,
        );
        expect(tester.takeException(), isNull);
      } finally {
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump(const Duration(milliseconds: 100));
        router.dispose();
        scope.dispose();
        await db.close();
      }
    },
    skip: !Platform.isWindows,
  );
}

Uint8List _png(int red) {
  final result = BytesBuilder()..add([137, 80, 78, 71, 13, 10, 26, 10]);
  void chunk(String type, List<int> bytes) {
    final body = [...ascii.encode(type), ...bytes];
    final length = ByteData(4)..setUint32(0, bytes.length);
    final crc = ByteData(4)..setUint32(0, zip.getCrc32(body));
    result
      ..add(length.buffer.asUint8List())
      ..add(body)
      ..add(crc.buffer.asUint8List());
  }

  final header = ByteData(13)
    ..setUint32(0, 1)
    ..setUint32(4, 1)
    ..setUint8(8, 8)
    ..setUint8(9, 6);
  chunk('IHDR', header.buffer.asUint8List());
  chunk('IDAT', zlib.encode([0, red & 0xff, 80, 160, 255]));
  chunk('IEND', const []);
  return result.takeBytes();
}
