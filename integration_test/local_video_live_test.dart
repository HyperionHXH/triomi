import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:integration_test/integration_test.dart';
import 'package:media_kit/media_kit.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:triomi/core/db/database_provider.dart';
import 'package:triomi/core/models/media_type.dart';
import 'package:triomi/core/router/app_router.dart';
import 'package:triomi/core/source/source_providers.dart';
import 'package:triomi/core/storage/preferences.dart';
import 'package:triomi/core/storage/secure_store.dart';
import 'package:triomi/features/anime/local_video_library.dart';
import 'package:triomi/features/anime/local_video_page.dart';
import 'package:triomi/features/history/history_page.dart';
import 'package:triomi/features/library/data/library_repository.dart';
import 'package:triomi/features/player/player_interaction_surface.dart';
import 'package:triomi/features/player/player_page.dart';

import '../test/fixtures/fake_http_client.dart';
import '../test/fixtures/fake_preferences.dart';
import '../test/fixtures/test_database.dart';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  unawaited(
    binding.allTestsPassed.future.then(
      (ok) => debugPrint('LOCAL_VIDEO_RESULT=$ok'),
    ),
  );
  localVideoTests();
}

void localVideoTests({Future<void> Function(String)? capture}) {
  testWidgets(
    'local video opens original media, selects an episode and resumes from history',
    (tester) async {
      if (Platform.isWindows) MediaKit.ensureInitialized();
      final documents = Platform.isIOS
          ? await getApplicationDocumentsDirectory()
          : null;
      final windowsRoot = Platform.isWindows
          ? await Directory.systemTemp.createTemp('triomi-video-')
          : null;
      const title = '三端验收 本地视频';
      if (windowsRoot != null || documents != null) {
        final parent =
            windowsRoot?.path ?? p.join(documents!.path, 'local-videos');
        final directory = await Directory(p.join(parent, title))
            .create(recursive: true);
        addTearDown(() => (windowsRoot ?? directory).delete(recursive: true));
        final fixture = File(
          documents == null
              ? 'tools/fixture_media/sample.mp4'
              : p.join(documents.path, 'fixture_media', 'sample.mp4'),
        );
        for (final name in ['E2.mp4', 'E10.mp4']) {
          await fixture.copy(p.join(directory.path, name));
        }
      }
      if (windowsRoot != null) {
        const channel = MethodChannel('triomi/platform');
        const codec = StandardMethodCodec();
        final messenger = tester.binding.defaultBinaryMessenger;
        messenger.setMockMessageHandler(channel.name, (message) {
          if (codec.decodeMethodCall(message!).method == 'pickDirectory') {
            return Future.value(codec.encodeSuccessEnvelope(windowsRoot.path));
          }
          return messenger.delegate.send(channel.name, message);
        });
        addTearDown(() => messenger.setMockMessageHandler(channel.name, null));
      }
      final db = openTestDatabase();
      final scope = ProviderContainer(
        overrides: [
          databaseProvider.overrideWithValue(db),
          preferencesProvider.overrideWithValue(memoryPreferences()),
          secureStoreProvider.overrideWithValue(MemorySecureStore()),
          sourceHttpClientProvider.overrideWithValue(
            FakeHttpClient(
              (_) async => throw StateError(
                'Local playback must not need a network request',
              ),
            ),
          ),
        ],
      );
      final router = GoRouter(
        routes: [
          GoRoute(path: '/', builder: (_, _) => const LocalVideoPage()),
          GoRoute(
            path: AppRoutes.player,
            builder: (_, state) => PlayerPage(
              key: ObjectKey(state.extra),
              args: state.extra! as PlayerArgs,
            ),
          ),
          GoRoute(
            path: AppRoutes.history,
            builder: (_, _) => const HistoryPage(type: MediaType.anime),
          ),
        ],
      );
      Future<void> until(
        bool Function() ready,
        String label, {
        int seconds = 18,
      }) async {
        final deadline = DateTime.now().add(Duration(seconds: seconds));
        while (!ready() && DateTime.now().isBefore(deadline)) {
          await tester.pump(const Duration(milliseconds: 50));
        }
        expect(ready(), isTrue, reason: label);
      }

      final work = find.text(title);
      final surface = find.byType(PlayerInteractionSurface);
      Duration position() => surface.evaluate().isEmpty
          ? Duration.zero
          : tester.widget<PlayerInteractionSurface>(surface).position;
      try {
        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: scope,
            child: MaterialApp.router(routerConfig: router),
          ),
        );
        if (!Platform.isIOS) {
          final picker = find.byWidgetPredicate(
            (widget) => widget is IconButton && widget.tooltip == '选择文件夹',
          );
          await until(
            () =>
                picker.evaluate().isNotEmpty &&
                tester.widget<IconButton>(picker).onPressed != null,
            'directory picker ready',
          );
          await tester.tap(picker);
        }
        await until(
          () => work.evaluate().isNotEmpty,
          'chosen source directory scanned',
          seconds: 55,
        );
        if (capture != null) await capture('local-video-directory');
        await tester.tap(work);
        await until(
          () => find.text('E2').hitTestable().evaluate().isNotEmpty,
          'episode picker visible',
        );
        expect(
          tester.getTopLeft(find.text('E2')).dx,
          lessThan(tester.getTopLeft(find.text('E10')).dx),
        );
        await tester.tap(find.text('E2'));
        await until(
          () => position() >= const Duration(seconds: 2),
          'native decoder playback clock advances',
        );
        expect(find.byKey(const ValueKey('player-comments-tab')), findsNothing);
        expect(find.byTooltip('更换来源'), findsNothing);
        final playback = tester.widget<PlayerInteractionSurface>(surface);
        playback.onPause!();
        playback.onSeek(const Duration(seconds: 20));
        await until(
          () => position() >= const Duration(seconds: 20),
          'seek to resume point',
        );
        if (capture != null) await capture('local-video-playback');
        router.pop();
        await until(() => surface.evaluate().isEmpty, 'player closed');
        final repository = LibraryRepository(db);
        final catalog = await scope.read(localVideoLibraryProvider).scan();
        final item = catalog.singleWhere((row) => row.item.title == title).item;
        var saved = await repository.lastReadOf(item.sourceId, item.remoteId);
        for (var i = 0; i < 40 && (saved?.position ?? 0) < 19; i++) {
          await tester.pump(const Duration(milliseconds: 50));
          saved = await repository.lastReadOf(item.sourceId, item.remoteId);
        }
        expect(saved?.position, inInclusiveRange(19, 23));
        final savedPosition = Duration(seconds: saved!.position.floor());
        unawaited(router.push<void>(AppRoutes.history));
        final resume = find.byTooltip('继续观看');
        await until(
          () => resume.evaluate().isNotEmpty,
          'history entry visible',
        );
        await tester.tap(resume);
        await until(
          () =>
              surface.evaluate().isNotEmpty &&
              tester.widget<PlayerInteractionSurface>(surface).enabled &&
              position() >= savedPosition,
          'history reopens original at saved position',
          seconds: 12,
        );
        expect(
          tester
              .widget<PlayerPage>(find.byType(PlayerPage))
              .args
              .chapters
              .length,
          2,
        );
      } finally {
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
        router.dispose();
        scope.dispose();
        await db.close();
      }
    },
  );
}
