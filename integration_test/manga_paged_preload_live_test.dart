import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:dio/io.dart';
import 'package:flutter/gestures.dart' show kDoubleTapTimeout;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:triomi/core/db/database_provider.dart';
import 'package:triomi/core/models/chapter.dart';
import 'package:triomi/core/models/media_item.dart';
import 'package:triomi/core/models/media_type.dart';
import 'package:triomi/core/models/source_descriptor.dart';
import 'package:triomi/core/source/http_client.dart';
import 'package:triomi/core/source/source_api.dart';
import 'package:triomi/core/source/source_providers.dart';
import 'package:triomi/core/source/source_registry.dart';
import 'package:triomi/core/storage/preferences.dart';
import 'package:triomi/core/storage/secure_store.dart';
import 'package:triomi/core/storage/storage_paths.dart';
import 'package:triomi/core/widgets/source_network_image.dart';
import 'package:triomi/features/downloads/data/download_repository.dart';
import 'package:triomi/features/reader/manga_page_image.dart';
import 'package:triomi/features/reader/manga_reader_page.dart';
import 'package:triomi/features/reader/reader_settings.dart';

import '../test/fixtures/fake_preferences.dart';
import '../test/fixtures/test_database.dart';
import 'local_manga_source_live_test.dart' as local_manga;

class _Pages implements ContentSource, ContentProvider {
  _Pages(this.urls);
  final List<String> urls;

  @override
  SourceDescriptor get descriptor => const SourceDescriptor(
    id: 'paged-fixture',
    name: 'Paged fixture',
    type: MediaType.manga,
    kind: SourceKind.builtin,
    capabilities: {SourceCapability.content},
  );

  @override
  bool get isReady => true;

  @override
  Future<ChapterContent> content(Chapter chapter) async =>
      ChapterContent(images: urls);
}

class _Registry extends SourceRegistryController {
  _Registry(this.source);
  final _Pages source;

  @override
  Future<SourceRegistrySnapshot> build() async => SourceRegistrySnapshot(
    entries: [
      SourceEntry(descriptor: source.descriptor, source: source, enabled: true),
    ],
    failures: const [],
  );
}

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  binding.allTestsPassed.future.then(
    (ok) => debugPrint('TRIOMI_MANGA_PAGED_RESULT=$ok'),
  );
  local_manga.main();
  pagedPreloadTests();
}

void pagedPreloadTests() {
  for (final offline in [false, true]) {
    testWidgets(
      'paged ${offline ? 'downloaded' : 'HTTP'} images are decoded before turning',
      (tester) async {
        final dir = await Directory.systemTemp.createTemp('triomi-paged-');
        final db = openTestDatabase();
        final dio = Dio();
        dio.httpClientAdapter = IOHttpClientAdapter(
          createHttpClient: () => HttpClient()..findProxy = (_) => 'DIRECT',
        );
        final http = DioSourceHttpClient(dio: dio);
        final requests = <String>[];
        final names = [for (var i = 0; i < 7; i++) '$i.bmp'];
        final server = offline
            ? null
            : await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
        server?.listen((request) async {
          requests.add(request.uri.path);
          request.response.headers.contentType = ContentType('image', 'bmp');
          request.response.add(_bmp(int.parse(request.uri.path[1])));
          await request.response.close();
        });
        final fileNames = [for (var i = 0; i < 7; i++) '$i.png'];
        final urls = offline
            ? [
                for (final name in fileNames)
                  File('${dir.path}/$name').uri.toString(),
              ]
            : [
                for (final name in names)
                  'http://127.0.0.1:${server!.port}/$name',
              ];
        final downloads = DownloadRepository(db);
        const chapter = Chapter(
          sourceId: 'paged-fixture',
          remoteId: 'chapter',
          title: '第一话',
          url: 'https://fixture.test/chapter',
        );
        if (offline) {
          for (var i = 0; i < fileNames.length; i++) {
            await File('${dir.path}/${fileNames[i]}').writeAsBytes(_bmp(i));
          }
          await DownloadManifest.write(
            directory: dir.path,
            files: fileNames,
            title: chapter.title,
          );
          final task = await downloads.enqueue(
            sourceId: 'paged-fixture',
            remoteId: 'book',
            chapter: chapter,
          );
          await downloads.markDone(task, path: dir.path);
        }
        // Downloaded pages must win over the source, which offers no images here.
        final source = _Pages(offline ? const [] : urls);
        final scope = ProviderContainer(
          overrides: [
            databaseProvider.overrideWithValue(db),
            preferencesProvider.overrideWithValue(memoryPreferences()),
            secureStoreProvider.overrideWithValue(MemorySecureStore()),
            sourceHttpClientProvider.overrideWithValue(http),
            sourcesProvider.overrideWith(() => _Registry(source)),
          ],
        );
        await scope
            .read(readerSettingsProvider.notifier)
            .setMode(offline ? ReadingMode.rtl : ReadingMode.ltr);
        try {
          await tester.pumpWidget(
            UncontrolledProviderScope(
              container: scope,
              child: const MaterialApp(
                home: MangaReaderPage(
                  args: MangaReaderArgs(
                    item: MediaItem(
                      sourceId: 'paged-fixture',
                      remoteId: 'book',
                      title: 'Paged fixture',
                      type: MediaType.manga,
                    ),
                    chapters: [chapter],
                    initialIndex: 0,
                  ),
                ),
              ),
            ),
          );
          Finder page(int index) => find.byWidgetPredicate(
            (widget) => widget is MangaPageImage && widget.url == urls[index],
          );
          final cache = PaintingBinding.instance.imageCache;
          for (var i = 0; i < 300 && page(0).evaluate().isEmpty; i++) {
            await tester.pump(const Duration(milliseconds: 10));
            await Future<void>.delayed(const Duration(milliseconds: 10));
          }
          final pageContext = tester.element(page(0));
          final width =
              (MediaQuery.sizeOf(pageContext).width *
                      MediaQuery.devicePixelRatioOf(pageContext))
                  .round()
                  .clamp(480, 2400);
          ImageProvider provider(int index) => ResizeImage(
            offline
                ? FileImage(
                    File(storageFilePath(Uri.parse(urls[index]).toFilePath())),
                  )
                : SourceNetworkImage(
                    urls[index],
                    http: http,
                    sourceId: 'paged-fixture',
                  ),
            width: width,
            height: 8192,
            policy: ResizeImagePolicy.fit,
          );
          Future<void> waitCached(int index) async {
            final key = await provider(index)
                .obtainKey(ImageConfiguration.empty);
            final limit = DateTime.now().add(const Duration(seconds: 3));
            while (!cache.statusForKey(key).keepAlive &&
                DateTime.now().isBefore(limit)) {
              await tester.pump(const Duration(milliseconds: 10));
              await Future<void>.delayed(const Duration(milliseconds: 10));
            }
            expect(
              cache.statusForKey(key).keepAlive,
              isTrue,
              reason:
                  'page ${index + 1} must decode before navigation; HTTP requests: $requests',
            );
          }

          await waitCached(3);
          if (!offline) {
            final deadline = DateTime.now().add(const Duration(seconds: 3));
            while (!requests.contains('/6.bmp') &&
                DateTime.now().isBefore(deadline)) {
              await tester.pump(const Duration(milliseconds: 10));
              await Future<void>.delayed(const Duration(milliseconds: 10));
            }
            expect(
              requests,
              contains('/6.bmp'),
              reason: 'current chapter bytes are prefetched before turning',
            );
          }
          expect(find.text('1/7'), findsOneWidget);
          if (!offline) {
            expect(
              requests,
              containsAll(['/0.bmp', '/1.bmp', '/2.bmp', '/3.bmp']),
            );
          }
          final viewport = tester.getRect(find.byType(PageView));
          final nextPage = Offset(
            viewport.left + viewport.width * (offline ? .15 : .85),
            viewport.center.dy,
          );
          for (var i = 1; i <= 4; i++) {
            await tester.tapAt(nextPage);
            await tester.pump(
              kDoubleTapTimeout + const Duration(milliseconds: 50),
            );
            await tester.pump(const Duration(milliseconds: 200));
            expect(find.text('${i + 1}/7'), findsOneWidget);
            expect(
              find.descendant(of: page(i), matching: find.byType(FittedBox)),
              findsOneWidget,
            );
            expect(
              find.descendant(
                of: page(i),
                matching: find.byType(CircularProgressIndicator),
              ),
              findsNothing,
            );
          }
          await waitCached(6);
          if (!offline) {
            expect(requests.toSet(), {for (final name in names) '/$name'});
            expect(
              requests.length,
              names.length,
              reason: 'preload and display must share the same HTTP reads',
            );
          }
          expect(tester.takeException(), isNull);
        } finally {
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pump();
          scope.dispose();
          http.close();
          await server?.close(force: true);
          await db.close();
          await dir.delete(recursive: true);
        }
      },
    );
  }
}

// Distinct 2×3 uncompressed images, decoded by the platform image codec.
Uint8List _bmp(int index) {
  const width = 2, height = 3, stride = 8, offset = 54;
  final bytes = ByteData(offset + height * stride)
    ..setUint16(0, 0x4d42, Endian.little)
    ..setUint32(2, offset + height * stride, Endian.little)
    ..setUint32(10, offset, Endian.little)
    ..setUint32(14, 40, Endian.little)
    ..setUint32(18, width, Endian.little)
    ..setUint32(22, height, Endian.little)
    ..setUint16(26, 1, Endian.little)
    ..setUint16(28, 24, Endian.little);
  for (var y = 0; y < height; y++) {
    for (var x = 0; x < width; x++) {
      final start = offset + y * stride + x * 3;
      bytes.setUint8(start, 255 - index * 30);
      bytes.setUint8(start + 2, index * 30);
    }
  }
  return bytes.buffer.asUint8List();
}
