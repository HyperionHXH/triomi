import 'dart:async';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter/gestures.dart' show kDoubleTapTimeout;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:triomi/core/db/app_database.dart';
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
import 'package:triomi/features/downloads/data/download_providers.dart';
import 'package:triomi/features/downloads/data/download_repository.dart';
import 'package:triomi/features/downloads/data/download_service.dart';
import 'package:triomi/features/downloads/downloads_page.dart';
import 'package:triomi/features/library/data/anime_identity_repository.dart';
import 'package:triomi/features/library/data/library_repository.dart';
import 'package:triomi/features/player/data/danmaku_settings.dart';
import 'package:triomi/features/player/data/player_settings.dart';
import 'package:triomi/features/player/player_interaction_surface.dart';
import 'package:triomi/features/player/player_page.dart';

import '../test/fixtures/fake_preferences.dart';
import 'fixtures/ios_test_binding.dart';
import 'fixtures/ios_tour_fixtures.dart' show TourHttpClient;

const _item = MediaItem(
  sourceId: 'offline-video-fixture', remoteId: 'work',
  title: '离线视频验收', type: MediaType.anime,
);

class _Source extends ContentSource implements ContentProvider, DetailProvider {
  _Source(this.url);
  final String url;
  var requests = 0;
  var available = true;

  static const chapter = Chapter(
    sourceId: 'offline-video-fixture', remoteId: 'ep1', title: '离线播放', number: 1,
  );

  @override
  Future<MediaItem> detail(MediaItem item) async => item;

  @override
  Future<List<Chapter>> chapters(MediaItem item) async => [chapter];

  @override
  SourceDescriptor get descriptor => const SourceDescriptor(
    id: 'offline-video-fixture', name: 'Offline video fixture',
    type: MediaType.anime, kind: SourceKind.plugin,
    capabilities: {SourceCapability.content, SourceCapability.detail},
  );

  @override
  Future<ChapterContent> content(Chapter chapter) async {
    requests++;
    if (!available) throw StateError('下载源已关闭');
    return ChapterContent(playSources: [PlaySource(name: 'fixture', url: url)]);
  }
}

class _Registry extends SourceRegistryController {
  _Registry(this.source);
  final _Source source;
  @override
  Future<SourceRegistrySnapshot> build() async => SourceRegistrySnapshot(
    entries: [SourceEntry(descriptor: source.descriptor, source: source, enabled: true)],
    failures: const [],
  );
}

void main() {
  initializeIosIntegrationBinding();
  for (final hls in [false, true]) {
    final format = hls ? 'hls' : 'mp4';
    testWidgets('iOS downloads page plays saved $format with the origin shut down', (tester) async {
      final fixture = Uri.parse(const String.fromEnvironment('TRIOMI_VIDEO_URL'));
      expect(fixture.host, '127.0.0.1');
      final media = {
        for (final name in hls
            ? ['offline.m3u8', 'offline-0.ts', 'offline-1.ts', 'offline-2.ts',
                'offline-low.m3u8', 'offline-low-0.ts']
            : ['sample.mp4'])
          '/$name': await _fixtureBytes(fixture.resolve(name)),
      };
      if (hls) {
        media['/master.m3u8'] = '#EXTM3U\n'
            '#EXT-X-STREAM-INF:BANDWIDTH=500000,RESOLUTION=640x360\noffline.m3u8\n'
            '#EXT-X-STREAM-INF:BANDWIDTH=200000,RESOLUTION=320x180\noffline-low.m3u8\n'
            .codeUnits;
      }
      final requested = <String>[];
      final origin = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(() => origin.close(force: true));
      origin.listen((request) async {
        requested.add(request.uri.path);
        final bytes = media[request.uri.path];
        final response = request.response;
        if (bytes == null) {
          response.statusCode = HttpStatus.notFound;
        } else {
          response.contentLength = bytes.length;
          response.headers.set(HttpHeaders.cacheControlHeader, 'no-store');
          response.headers.contentType = switch (request.uri.path.split('.').last) {
            'm3u8' => ContentType('application', 'vnd.apple.mpegurl'),
            'ts' => ContentType('video', 'mp2t'),
            _ => ContentType('video', 'mp4'),
          };
          response.add(bytes);
        }
        await response.close();
      });
      final base = Uri.parse('http://127.0.0.1:${origin.port}');
      final source = _Source(base.resolve(hls ? 'master.m3u8' : 'sample.mp4').toString());
      final http = TourHttpClient(base);
      final root = await Directory.systemTemp.createTemp('triomi-offline-video-');
      final database = AppDatabase.forTesting(NativeDatabase.memory());
      final prefs = memoryPreferences();
      await prefs.set(DownloadService.storageRootKey, root.path);
      await PlayerSettings(autoNext: false, doubleTapSeek: hls).save(prefs);
      await const DanmakuSettings(enabled: false).save(prefs);
      final scope = ProviderContainer(overrides: [
        databaseProvider.overrideWithValue(database),
        preferencesProvider.overrideWithValue(prefs),
        secureStoreProvider.overrideWithValue(MemorySecureStore()),
        sourceHttpClientProvider.overrideWithValue(http),
        sourcesProvider.overrideWith(() => _Registry(source)),
        animeSubjectProvider.overrideWith((ref, item) => const Stream<MediaItem>.empty()),
        downloadRepositoryProvider.overrideWithValue(
          DownloadRepository(database, iosDocuments: () async => root),
        ),
      ]);
      final router = GoRouter(routes: [
        GoRoute(path: '/', builder: (_, _) => const DownloadsPage(type: MediaType.anime)),
        GoRoute(path: AppRoutes.player, builder: (_, state) => PlayerPage(args: state.extra! as PlayerArgs)),
      ]);
      final repo = scope.read(downloadRepositoryProvider);
      final library = LibraryRepository(database);
      const chapter = _Source.chapter;
      Future<void> until(bool Function() ready, String reason) async {
        final deadline = DateTime.now().add(const Duration(seconds: 35));
        while (!ready() && DateTime.now().isBefore(deadline)) {
          await tester.pump(const Duration(milliseconds: 100));
        }
        expect(ready(), isTrue, reason: reason);
      }
      Future<void> playDownload() async {
        final play = find.byTooltip('播放已下载视频').hitTestable();
        if (play.evaluate().isEmpty) {
          final completed = find.text('1/1 已完成');
          await until(() => completed.evaluate().isNotEmpty, 'Downloaded row must remain visible');
          await tester.tap(completed);
          await tester.pump(const Duration(milliseconds: 400));
        }
        await tester.ensureVisible(play);
        await tester.tap(play);
        await tester.pump();
      }
      try {
        await library.cacheItem(_item);
        await library.saveChapters(itemSourceId: _item.sourceId, itemRemoteId: _item.remoteId, chapters: [chapter]);
        await tester.pumpWidget(UncontrolledProviderScope(container: scope,
          child: MaterialApp.router(routerConfig: router)));
        if (hls) {
          unawaited(router.push<void>(AppRoutes.player, extra: const PlayerArgs.site(item: _item)));
          final quality = find.byKey(const ValueKey('player-quality'));
          double position() => tester.widgetList<Slider>(find.byType(Slider))
              .where((slider) => slider.max >= 29000).firstOrNull?.value ?? 0;
          await until(() => quality.hitTestable().evaluate().isNotEmpty && position() > 800,
              'Site route loads its catalog and exposes actual HLS variants');
          await tester.tap(find.byTooltip('暂停').hitTestable());
          await until(() => find.byTooltip('播放').hitTestable().evaluate().isNotEmpty,
              'Pause the native player before changing quality');
          final pausedAt = position();
          requested.clear();
          await tester.tap(quality);
          await until(() => find.text('180p').hitTestable().evaluate().isNotEmpty,
              'The lower available quality is selectable');
          await tester.tap(find.text('180p').hitTestable());
          await until(() => requested.contains('/offline-low-0.ts') &&
              find.byTooltip('播放').hitTestable().evaluate().isNotEmpty && position() > 0,
              'AVPlayer opens the selected stream and stays paused');
          await tester.pump(const Duration(milliseconds: 600));
          expect(position(), closeTo(pausedAt, 350));
          final target = tester.getRect(find.byKey(const ValueKey('player-blank-input')));
          Future<void> doubleTapAt(double fraction) async {
            final point = Offset(target.left + target.width * fraction, target.center.dy);
            await tester.tapAt(point);
            await tester.pump(const Duration(milliseconds: 80));
            await tester.tapAt(point);
            await tester.pump();
          }
          await doubleTapAt(.9);
          await until(() => (position() - pausedAt - 15000).abs() < 350,
              'Right-side double tap seeks ahead 15 seconds');
          await tester.pump(const Duration(milliseconds: 700));
          expect(position(), closeTo(pausedAt + 15000, 350));
          expect(find.byTooltip('播放').hitTestable(), findsOneWidget);
          await doubleTapAt(.1);
          await until(() => (position() - pausedAt).abs() < 350,
              'Left-side double tap seeks back 15 seconds');
          await tester.pump(const Duration(milliseconds: 700));
          expect(position(), closeTo(pausedAt, 350));
          expect(find.byTooltip('播放').hitTestable(), findsOneWidget);
          await tester.tap(find.byTooltip('播放').hitTestable());
          await until(() => position() > pausedAt + 500, 'The selected variant advances after resume');
          if (quality.hitTestable().evaluate().isEmpty) {
            await tester.tapAt(tester.getCenter(find.byType(PlayerInteractionSurface)));
            await tester.pump(kDoubleTapTimeout);
          }
          expect(find.descendant(of: quality, matching: find.text('180p')), findsOneWidget);
          await captureIosDeviceEvidence('sync227-avplayer-quality');
          router.pop();
          await tester.pump(const Duration(milliseconds: 500));
        }
        requested.clear();
        await scope.read(downloadsProvider.future);
        final added = await scope.read(downloadsProvider.notifier).enqueue(
          item: _item,
          chapters: [chapter],
          preferredHeight: hls ? 360 : null,
        );
        expect(added, 1);
        await until(
          () => find.text('1/1 已完成').evaluate().isNotEmpty,
          'The production queue must complete the $format download',
        );
        final done = (await repo.findRow(
          sourceId: _item.sourceId,
          remoteId: _item.remoteId,
          chapterRemoteId: chapter.remoteId,
        ))!;
        expect(done.status, 'done');
        expect(await File(done.path!).length(), greaterThan(0));
        expect(done.videoHeight, 360);
        if (hls) {
          expect(requested, containsAll(['/offline.m3u8', '/offline-1.ts']));
          expect(requested, isNot(contains('/offline-low.m3u8')));
        }
        if (hls) {
          final suffix = done.path!.substring(root.path.length + 1);
          await repo.markPath(done.id, '/var/mobile/Containers/Data/Application/'
              '01234567-89ab-cdef-0123-456789abcdef/Documents/$suffix');
          expect(
            await repo.localVideoPath(
              _item.sourceId, _item.remoteId, chapter.remoteId,
              chapterSourceId: chapter.sourceId,
            ),
            await File(done.path!).resolveSymbolicLinks(),
          );
        }
        final resolved = source.requests;
        expect(resolved, hls ? 2 : 1);
        source.available = false;
        await origin.close(force: true);
        media.clear();
        final resumeSeconds = hls ? 12.0 : 4.0;
        await library.recordHistory(sourceId: _item.sourceId, remoteId: _item.remoteId, chapter: chapter, position: resumeSeconds);
        await playDownload();
        await until(() => tester.widgetList<Slider>(find.byType(Slider)).any((s) =>
          s.max >= 29000 && s.value >= resumeSeconds * 1000 + 700) ||
          find.text('这一集暂时无法播放').evaluate().isNotEmpty,
          'AVPlayer must decode saved $format and resume with its origin unavailable');
        final playbackError = find.text('这一集暂时无法播放');
        expect(
          playbackError,
          findsNothing,
          reason: playbackError.evaluate().isEmpty ? null :
              tester.widgetList<Text>(find.byType(Text))
                  .map((text) => text.data).whereType<String>().join(' | '),
        );
        expect(find.byType(UiKitView), findsOneWidget);
        expect(source.requests, resolved, reason: 'The player must not resolve another online address');
        await captureIosDeviceEvidence('offline-video-$format-playing');
        router.pop();
        await tester.pump(const Duration(milliseconds: 400));
        if (!hls) {
          await File(done.path!).delete();
          await playDownload();
          await until(() => find.textContaining('请重新下载').evaluate().isNotEmpty,
            'A missing completed video must report missing storage, not use the Internet');
          expect(source.requests, resolved);
        }
      } finally {
        await tester.pumpWidget(const SizedBox());
        await tester.pump(const Duration(milliseconds: 500));
        router.dispose();
        scope.dispose();
        http.close();
        await database.close();
        await root.delete(recursive: true);
      }
    }, skip: !Platform.isIOS, timeout: const Timeout(Duration(minutes: 4)));
  }
}

Future<List<int>> _fixtureBytes(Uri url) async {
  final client = HttpClient();
  try {
    final request = await client.getUrl(url);
    request.followRedirects = false;
    final response = await request.close();
    expect(response.statusCode, HttpStatus.ok);
    return await response.expand((bytes) => bytes).toList();
  } finally {
    client.close(force: true);
  }
}
