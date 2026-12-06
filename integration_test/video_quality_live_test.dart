import 'dart:async';
import 'dart:io';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:integration_test/integration_test.dart';
import 'package:media_kit/media_kit.dart';
import 'package:media_kit_video/media_kit_video.dart';
import 'package:triomi/core/db/database_provider.dart';
import 'package:triomi/core/router/app_router.dart';
import 'package:triomi/core/source/js/runtime/flutter_js_runtime.dart';
import 'package:triomi/core/source/source_api.dart';
import 'package:triomi/core/source/source_providers.dart';
import 'package:triomi/core/storage/preferences.dart';
import 'package:triomi/core/storage/secure_store.dart';
import 'package:triomi/core/storage/storage_paths.dart';
import 'package:triomi/features/detail/anime_source_sheet.dart';
import 'package:triomi/features/detail/detail_page.dart';
import 'package:triomi/features/downloads/data/download_providers.dart';
import 'package:triomi/features/downloads/data/download_service.dart';
import 'package:triomi/features/downloads/downloads_page.dart';
import 'package:triomi/features/player/player_page.dart';

import '../test/fixtures/fake_preferences.dart';
import '../test/fixtures/test_database.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets(
    'imported open movie switches real video height without losing pause or position',
    (tester) async {
      MediaKit.ensureInitialized();
      final db = openTestDatabase();
      final directory = await Directory.systemTemp.createTemp(
        'triomi-live-quality-',
      );
      final sampleDirectory = Platform.environment['TRIOMI_MUX_SEGMENTS'];
      HttpServer? sampleServer;
      String? sampleOrigin;
      if (sampleDirectory != null) {
        // Use downloaded Mux video bytes when the public CDN is unstable.
        final segments = <String, List<int>>{
          for (final height in [184, 720, 1080])
            '$height': await File('$sampleDirectory/$height.ts').readAsBytes(),
        };
        sampleServer = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
        sampleOrigin = 'http://127.0.0.1:${sampleServer.port}/';
        sampleServer.listen((request) async {
          final response = request.response;
          final path = request.uri.pathSegments.lastOrNull ?? '';
          final name = path.split('.').first;
          if (path == 'x36xhzz.m3u8') {
            response.headers.contentType = ContentType(
              'application',
              'vnd.apple.mpegurl',
            );
            response.write(
              '#EXTM3U\n'
              '#EXT-X-STREAM-INF:BANDWIDTH=246440,RESOLUTION=320x184\n184.m3u8\n'
              '#EXT-X-STREAM-INF:BANDWIDTH=2149280,RESOLUTION=1280x720\n720.m3u8\n'
              '#EXT-X-STREAM-INF:BANDWIDTH=6221600,RESOLUTION=1920x1080\n1080.m3u8\n',
            );
          } else if (path.endsWith('.m3u8') && segments.containsKey(name)) {
            response.headers.contentType = ContentType(
              'application',
              'vnd.apple.mpegurl',
            );
            response.write(
              '#EXTM3U\n#EXT-X-TARGETDURATION:11\n'
              '#EXTINF:10.0,\n$name.ts\n#EXT-X-ENDLIST\n',
            );
          } else if (segments[name] case final bytes?
              when path.endsWith('.ts')) {
            response.headers.contentType = ContentType('video', 'mp2t');
            response.contentLength = bytes.length;
            response.add(bytes);
          } else {
            response.statusCode = HttpStatus.notFound;
          }
          await response.close();
        });
      }
      final preferences = memoryPreferences();
      await preferences.set(DownloadService.storageRootKey, directory.path);
      final scope = ProviderContainer(
        overrides: [
          databaseProvider.overrideWithValue(db),
          preferencesProvider.overrideWithValue(preferences),
          // The runner builds this test as its entrypoint, not the normal app.
          // Execute only the checked-in rule in the real in-process QuickJS.
          sourceJsRuntimeFactoryProvider.overrideWithValue(
            FlutterJsRuntime.new,
          ),
          secureStoreProvider.overrideWithValue(MemorySecureStore()),
        ],
      );
      Future<void> frame([Duration elapsed = Duration.zero]) => tester
          .pump(elapsed)
          .timeout(
            const Duration(seconds: 12),
            onTimeout: () {
              throw TimeoutException('Windows did not deliver a Flutter frame');
            },
          );
      try {
        final rule = await File(
          'integration_test/fixtures/mux_open_movie_rule.json',
        ).readAsString();
        final descriptor = await scope
            .read(sourceRegistryProvider)
            .importFromText(
              sampleOrigin == null
                  ? rule
                  : rule.replaceFirst(
                      'https://test-streams.mux.dev/',
                      sampleOrigin,
                    ),
            );
        final sources = await scope.read(sourcesProvider.future);
        final source = sources.enabledEntries
            .singleWhere((e) => e.descriptor.id == descriptor.id)
            .source;
        final item = (await (source as SearchProvider).search('Big Buck Bunny'))
            .single;
        final chapters = await (source as DetailProvider).chapters(item);
        final detailRouter = GoRouter(
          routes: [
            GoRoute(
              path: '/',
              builder: (_, _) => DetailPage(item: item),
            ),
            GoRoute(
              path: AppRoutes.player,
              builder: (_, state) =>
                  PlayerPage(args: state.extra! as PlayerArgs),
            ),
          ],
        );
        addTearDown(detailRouter.dispose);
        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: scope,
            child: MaterialApp.router(routerConfig: detailRouter),
          ),
        );
        expect(find.byType(Video), findsNothing);
        await tester.tap(find.byTooltip('更换来源'));
        final candidate = find.descendant(
          of: find.byType(AnimeSourceSheet),
          matching: find.text('Big Buck Bunny'),
        );
        for (
          var i = 0;
          i < 100 && candidate.hitTestable().evaluate().isEmpty;
          i++
        ) {
          await frame(const Duration(milliseconds: 50));
          await Future<void>.delayed(const Duration(milliseconds: 50));
        }
        expect(candidate.hitTestable(), findsOneWidget);
        await tester.tap(candidate.hitTestable());
        for (var i = 0; i < 100 && find.byType(Video).evaluate().isEmpty; i++) {
          await frame(const Duration(milliseconds: 50));
          await Future<void>.delayed(const Duration(milliseconds: 50));
        }
        expect(find.byType(Video), findsOneWidget);
        final player = tester
            .widget<Video>(find.byType(Video))
            .controller
            .player;
        final native = player.platform as NativePlayer;
        final failures = <String>[];
        final errors = player.stream.error.listen(failures.add);
        addTearDown(errors.cancel);
        Future<void> waitFor(
          bool Function() condition,
          String why, {
          Player? session,
          List<String>? diagnostics,
        }) async {
          final end = DateTime.now().add(const Duration(seconds: 35));
          while (!condition() && DateTime.now().isBefore(end)) {
            await frame(const Duration(milliseconds: 50));
            await Future<void>.delayed(const Duration(milliseconds: 50));
          }
          final state = (session ?? player).state;
          expect(
            condition(),
            isTrue,
            reason:
                '$why; ${state.position}; ${state.duration}; ${diagnostics ?? failures}',
          );
        }

        await native.setProperty('ao', 'null');
        await waitFor(
          () => player.state.position > const Duration(milliseconds: 500),
          'online picture and clock',
        );
        await player.pause();
        await tester.pump();
        final anchor = player.state.position;
        final quality = find.byKey(const ValueKey('player-quality'));
        Future<void> chooseQuality(String label) async {
          final point = tester.getCenter(find.byType(Video));
          await tester.sendEventToBinding(
            PointerHoverEvent(position: point, kind: PointerDeviceKind.mouse),
          );
          await waitFor(
            () => quality.hitTestable().evaluate().isNotEmpty,
            'source exposes quality choices',
          );
          await tester.tap(quality.hitTestable());
          final choice = find.widgetWithText(ChoiceChip, label);
          await waitFor(
            () => choice.hitTestable().evaluate().isNotEmpty,
            'visible quality $label',
          );
          await tester.tap(choice.hitTestable());
        }

        for (final height in [720, 1080]) {
          await chooseQuality('${height}p');
          await waitFor(
            () =>
                player.state.videoParams.h == height &&
                (player.state.position - anchor).abs() <
                    const Duration(seconds: 1),
            'decoded ${height}p at original position',
          );
          await tester.pump(const Duration(milliseconds: 400));
          await waitFor(
            () => find.byTooltip('播放设置').hitTestable().evaluate().isNotEmpty,
            'quality switch completes',
          );
          expect(player.state.playing, isFalse);
          debugPrint('Online $height decoded with playback paused.');
        }
        await chooseQuality('自动');
        await waitFor(
          () =>
              player.state.playlist.medias.singleOrNull?.uri ==
                  chapters.first.url &&
              player.state.duration > Duration.zero &&
              (player.state.position - anchor).abs() <
                  const Duration(seconds: 1),
          'adaptive master returns at the same position',
        );
        debugPrint('Adaptive playback restored at the same time.');
        expect(player.state.playing, isFalse);
        await tester.sendEventToBinding(
          PointerHoverEvent(
            position: tester.getCenter(find.byType(Video)),
            kind: PointerDeviceKind.mouse,
          ),
        );
        final episodes = find.byTooltip('剧集').hitTestable();
        await waitFor(
          () => episodes.evaluate().isNotEmpty,
          'episode drawer button',
        );
        await tester.tap(episodes);
        final download = find.byTooltip('缓存当前列表').hitTestable();
        await waitFor(
          () => download.evaluate().isNotEmpty,
          'download inside player',
        );
        await tester.tap(download);
        final first = find
            .byKey(const ValueKey('download-chapter:0'))
            .hitTestable();
        await waitFor(
          () => first.evaluate().isNotEmpty,
          'select episode for download',
        );
        await tester.tap(first);
        final downloadQuality = find
            .byKey(const ValueKey('detail-download-quality'))
            .hitTestable();
        await waitFor(
          () => downloadQuality.evaluate().isNotEmpty,
          'download quality options',
        );
        await tester.tap(downloadQuality);
        final low = find.text('184p').hitTestable();
        await waitFor(
          () => low.evaluate().isNotEmpty,
          'available 184p variant',
        );
        await tester.tap(low.last);
        final submit = find
            .byKey(const ValueKey('detail-download-start'))
            .hitTestable();
        await waitFor(
          () => submit.evaluate().isNotEmpty,
          'submit selected episode',
        );
        await tester.tap(submit);
        await waitFor(
          () => find.text('已加入下载队列：1 集').evaluate().isNotEmpty,
          'download accepted',
        );
        await tester.pumpWidget(const SizedBox.shrink());
        await frame();
        debugPrint('Public HLS download queued.');
        final repo = scope.read(downloadRepositoryProvider);
        final deadline = DateTime.now().add(const Duration(minutes: 2));
        var rows = await repo.listForItem(item.sourceId, item.remoteId);
        while (rows.single.status != 'done' &&
            DateTime.now().isBefore(deadline)) {
          expect(
            rows.single.status,
            isNot('failed'),
            reason: rows.single.errorMessage,
          );
          await Future<void>.delayed(const Duration(seconds: 1));
          rows = await repo.listForItem(item.sourceId, item.remoteId);
        }
        final row = rows.single;
        expect(row.status, 'done', reason: row.errorMessage);
        expect(row.videoHeight, 184);
        debugPrint('Public HLS download completed at 184p.');
        final offline = row.path!;
        expect(
          await File(storageFilePath(offline)).readAsString(),
          isNot(contains('https://')),
        );
        final router = GoRouter(
          routes: [
            GoRoute(path: '/', builder: (_, _) => const DownloadsPage()),
            GoRoute(
              path: AppRoutes.player,
              builder: (_, state) =>
                  PlayerPage(args: state.extra as PlayerArgs),
            ),
          ],
        );
        addTearDown(router.dispose);
        await scope
            .read(sourcesProvider.notifier)
            .setEnabled(descriptor.id, enabled: false);
        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: scope,
            child: MaterialApp.router(routerConfig: router),
          ),
        );
        await waitFor(
          () => find.text('Big Buck Bunny').evaluate().isNotEmpty,
          'completed download is listed',
        );
        await tester.tap(find.text('Big Buck Bunny'));
        final open = find
            .byWidgetPredicate(
              (widget) => widget is IconButton && widget.tooltip == '播放已下载视频',
            )
            .hitTestable();
        await waitFor(
          () => open.evaluate().isNotEmpty,
          'expanded download action is visible',
        );
        expect(find.text('184p'), findsOneWidget);
        debugPrint('Download list shows 184p.');
        await tester.tap(open);
        await waitFor(
          () => find.byType(Video).evaluate().isNotEmpty,
          'download action opens the real player',
        );
        final local = tester
            .widget<Video>(find.byType(Video))
            .controller
            .player;
        await (local.platform as NativePlayer).setProperty('ao', 'null');
        final localFailures = <String>[];
        final localErrors = local.stream.error.listen(localFailures.add);
        addTearDown(localErrors.cancel);
        await waitFor(
          () =>
              local.state.videoParams.h == row.videoHeight &&
              local.state.position > const Duration(milliseconds: 500),
          'completed offline variant decodes at its recorded height',
          session: local,
          diagnostics: localFailures,
        );
        debugPrint(
          'Downloaded stream decoded at 184p with the source disabled.',
        );
      } finally {
        await tester.pumpWidget(const SizedBox.shrink());
        scope.dispose();
        await db.close();
        await sampleServer?.close(force: true);
        await directory.delete(recursive: true);
      }
    },
    skip: !Platform.isWindows,
    timeout: const Timeout(Duration(minutes: 4)),
  );
}
