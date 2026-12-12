// iOS local manga acceptance: the sandbox Documents folder is the only local
// manga root, and the Files app exposes it for import
// (On My iPhone → Triomi → downloads/local).
//
// Run alone on a simulator or device:
//   flutter test integration_test/ios_local_manga_test.dart -d <device>
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive_io.dart' as zip;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:triomi/core/db/database_provider.dart';
import 'package:triomi/core/router/app_router.dart';
import 'package:triomi/core/source/source_providers.dart';
import 'package:triomi/core/storage/preferences.dart';
import 'package:triomi/core/storage/secure_store.dart';
import 'package:triomi/core/theme/app_theme.dart';
import 'package:triomi/features/library/data/library_repository.dart';
import 'package:triomi/features/local/local_archive_image.dart';
import 'package:triomi/features/local/local_manga_source.dart';
import 'package:triomi/features/manga/manga_source_page.dart';
import 'package:triomi/features/reader/manga_reader_page.dart';

import '../test/fixtures/fake_http_client.dart';
import '../test/fixtures/fake_preferences.dart';
import '../test/fixtures/test_database.dart';
import 'fixtures/ios_test_binding.dart';

Future<ImageInfo> _decode(ImageProvider provider) async {
  final stream = provider.resolve(ImageConfiguration.empty);
  final decoded = Completer<ImageInfo>();
  final listener = ImageStreamListener(
    (image, synchronousCall) {
      if (!decoded.isCompleted) decoded.complete(image.clone());
    },
    onError: (Object error, StackTrace? stack) {
      if (!decoded.isCompleted) decoded.completeError(error, stack);
    },
  );
  stream.addListener(listener);
  try {
    return await decoded.future.timeout(const Duration(seconds: 20));
  } finally {
    stream.removeListener(listener);
    await provider.evict();
  }
}

void main() {
  initializeIosIntegrationBinding();

  testWidgets(
    'iOS scans the Files-visible Documents downloads/local root and reads a CBZ offline',
    (tester) async {
      // Keep the native viewport: the acceptance host screenshots the real
      // device surface, so the test must not shrink it to a non-device size.
      final documents = await getApplicationDocumentsDirectory();
      final root = Directory(p.join(documents.path, 'downloads', 'local'));

      // The default root is the sandbox Documents folder, never an external
      // folder grant; iOS cannot scan outside the app container.
      final resolved = await resolveLocalMangaRoot(memoryPreferences());
      expect(p.equals(resolved.path, root.path), isTrue);
      expect(p.isWithin(documents.path, resolved.path), isTrue);

      final seriesName =
          'iOS Local Acceptance ${DateTime.now().microsecondsSinceEpoch}';
      final series = Directory(p.join(root.path, seriesName));
      addTearDown(() async {
        if (await series.exists()) await series.delete(recursive: true);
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

      Future<void> waitFor(Finder finder, {int maxSteps = 160}) async {
        for (var i = 0; i < maxSteps && finder.evaluate().isEmpty; i++) {
          await tester.pump(const Duration(milliseconds: 50));
        }
        expect(
          finder,
          findsWidgets,
          reason:
              'Visible texts: ${tester.widgetList<Text>(find.byType(Text)).map((t) => t.data).join(' | ')}',
        );
      }

      try {
        await series.create(recursive: true);
        await File(p.join(series.path, 'cover.jpg')).writeAsBytes(_png(210));
        final ch1 = await Directory(p.join(series.path, 'Chapter 1')).create();
        await File(p.join(ch1.path, '1.png')).writeAsBytes(_png(30));
        await File(p.join(ch1.path, '2.png')).writeAsBytes(_png(60));
        final cbz = zip.Archive()
          ..addFile(zip.ArchiveFile('dir/2.png', _png(90).length, _png(90)))
          ..addFile(zip.ArchiveFile('dir/10.png', _png(150).length, _png(150)));
        final archive = await File(
          p.join(series.path, 'Chapter 2.cbz'),
        ).writeAsBytes(zip.ZipEncoder().encode(cbz));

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
        await waitFor(find.text(seriesName));
        // iOS never offers a folder picker; the Files-visible root and the
        // explicit import library are the supported entry points.
        expect(find.text('选择漫画目录'), findsNothing);
        expect(find.byTooltip('本地导入库'), findsOneWidget);
        await tester.pumpAndSettle();

        await captureIosDeviceEvidence('local-manga-documents-root');

        // Covers and pages must decode through the real iOS file/archive IO.
        final cover = await _decode(
          LocalFileImage(p.join(series.path, 'cover.jpg')),
        );
        expect(cover.image.width, greaterThan(0));
        cover.image.dispose();
        final page = await _decode(
          LocalArchiveImage(
            LocalArchiveImageUri(
              archivePath: archive.path,
              entryName: 'dir/10.png',
            ),
            source: LocalMangaSource(resolveRoot: () async => root),
          ),
        );
        expect(page.image.width, greaterThan(0));
        page.image.dispose();

        await tester.tap(find.text(seriesName));
        await waitFor(find.text('Chapter 1'));
        await waitFor(find.text('Chapter 2'));
        await tester.tap(find.text('Chapter 2'));
        await waitFor(find.byType(MangaReaderPage));
        await waitFor(find.byType(Slider));
        expect(find.text('1/2'), findsOneWidget);

        tester.widget<Slider>(find.byType(Slider)).onChanged!(2);
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.text('2/2'), findsOneWidget);
        await captureIosDeviceEvidence('local-manga-cbz-reader');
        expect(
          await LibraryRepository(db).chapterPositionOf(
            localMangaSourceId,
            seriesName,
            '$seriesName/Chapter 2.cbz',
          ),
          1,
        );
        expect(tester.takeException(), isNull);
        // ignore: avoid_print
        print(
          'IOS_LOCAL_MANGA_SMOKE (${Platform.operatingSystem}): '
          'Documents/downloads/local scan, Files guidance, cover and CBZ decode, '
          'reader progress passed',
        );
      } finally {
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump(const Duration(milliseconds: 100));
        router.dispose();
        scope.dispose();
        await db.close();
      }
    },
    timeout: const Timeout(Duration(minutes: 6)),
    skip: !Platform.isIOS,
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
