import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:triomi/core/db/database_provider.dart';
import 'package:triomi/core/models/chapter.dart';
import 'package:triomi/core/models/media_item.dart';
import 'package:triomi/core/models/media_type.dart';
import 'package:triomi/core/storage/preferences.dart';
import 'package:triomi/core/storage/secure_store.dart';
import 'package:triomi/features/downloads/data/download_providers.dart';
import 'package:triomi/features/downloads/data/download_repository.dart';
import 'package:triomi/features/library/data/library_providers.dart';
import 'package:triomi/features/player/data/danmaku_density.dart';
import 'package:triomi/features/player/data/player_settings.dart';
import 'package:triomi/features/player/episode_comments_panel.dart';
import 'package:triomi/features/player/player_page.dart';

import 'fixtures/fake_preferences.dart';
import 'fixtures/test_database.dart';

class LocalVideo extends DownloadRepository {
  LocalVideo(super.db);
  @override
  Future<String?> localVideoPath(
    String sourceId,
    String remoteId,
    String chapterRemoteId, {
    String? chapterSourceId,
  }) async => 'D:/public-test-video.mp4';
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  testWidgets(
    'reconstructed player restores exact chapter time in its native open request',
    (tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      final db = openTestDatabase();
      final prefs = memoryPreferences();
      await const PlayerSettings(autoPip: false).save(prefs);
      final container = ProviderContainer(
        overrides: [
          databaseProvider.overrideWithValue(db),
          downloadRepositoryProvider.overrideWithValue(LocalVideo(db)),
          preferencesProvider.overrideWithValue(prefs),
          secureStoreProvider.overrideWithValue(MemorySecureStore()),
        ],
      );
      const item = MediaItem(
        sourceId: 'resume',
        remoteId: 'anime',
        title: 'Anime',
        type: MediaType.anime,
      );
      const chapters = [
        Chapter(
          sourceId: 'resume',
          remoteId: 'ep1',
          title: 'Episode 1',
          volumeTitle: 'main',
          sortIndex: 0,
        ),
        Chapter(
          sourceId: 'resume',
          remoteId: 'ep2',
          title: 'Episode 2',
          sortIndex: 1,
          volumeTitle: 'main',
        ),
        Chapter(
          sourceId: 'resume',
          remoteId: 'alt1',
          title: 'Alternate',
          sortIndex: 2,
          volumeTitle: 'alternate',
        ),
      ];
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      final channels = <MethodChannel>[];
      final opens = <Map<Object?, Object?>>[];
      final nativeCalls = <MethodCall>[];
      final policies = <Map<Object?, Object?>>[];
      Completer<void>? pendingPause;
      messenger.setMockMethodCallHandler(SystemChannels.platform_views, (
        call,
      ) async {
        if (call.method == 'create') {
          final id = (call.arguments as Map)['id'];
          final channel = MethodChannel('triomi/native-video/$id');
          channels.add(channel);
          messenger.setMockMethodCallHandler(channel, (call) async {
            nativeCalls.add(call);
            if (call.method == 'pause') await pendingPause?.future;
            if (call.method == 'setUrl') {
              opens.add(Map<Object?, Object?>.from(call.arguments as Map));
            }
            return null;
          });
        }
        return null;
      });
      messenger.setMockMethodCallHandler(
        const MethodChannel('triomi/platform'),
        (call) async {
          if (call.method == 'videoPolicy') {
            policies.add(Map<Object?, Object?>.from(call.arguments as Map));
          }
          return null;
        },
      );
      Future<void> settle() async {
        for (var i = 0; i < 15; i++) {
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 20)),
          );
          await tester.pump();
        }
      }

      // Danmaku keeps scheduling frames during playback. Wait for route
      // transitions without requiring the entire player to become idle.
      Future<void> settleRoute() async {
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
        await tester.pump();
      }

      Future<void> event(String method, Map<String, Object?> args) async {
        final delivered = Completer<void>();
        await messenger.handlePlatformMessage(
          channels.last.name,
          const StandardMethodCodec().encodeMethodCall(
            MethodCall(method, args),
          ),
          (_) => delivered.complete(),
        );
        await delivered.future;
        await settle();
      }

      addTearDown(() async {
        await tester.pumpWidget(const SizedBox());
        await tester.binding.setSurfaceSize(null);
        await settle();
        container.dispose();
        await db.close();
        for (final channel in channels) {
          messenger.setMockMethodCallHandler(channel, null);
        }
        messenger.setMockMethodCallHandler(SystemChannels.platform_views, null);
        messenger.setMockMethodCallHandler(
          const MethodChannel('triomi/platform'),
          null,
        );
        await tester.pump(const Duration(seconds: 6));
        debugDefaultTargetPlatformOverride = null;
      });
      final repo = container.read(libraryRepositoryProvider);
      await tester.runAsync(
        () => repo.recordHistory(
          sourceId: item.sourceId,
          remoteId: item.remoteId,
          chapter: chapters.first,
          position: 71,
        ),
      );
      Widget page(int index) => UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          home: PlayerPage(
            args: PlayerArgs(
              item: item,
              chapters: chapters,
              initialIndex: index,
            ),
          ),
        ),
      );
      await tester.pumpWidget(page(0));
      await settle();
      expect(opens, isNotEmpty);
      expect(opens.last['startMilliseconds'], 71000);
      await tester.pump(const Duration(seconds: 6));
      final unchanged = await tester.runAsync(
        () => repo.chapterPositionOf(item.sourceId, item.remoteId, 'ep1'),
      );
      expect(
        unchanged,
        71,
        reason: 'preparation must not overwrite progress with zero',
      );
      // The selected label must update even if pausing the old, unprepared
      // native player has not answered yet.
      final pause = Completer<void>();
      pendingPause = pause;
      final opensBeforeSelection = opens.length;
      await tester.tap(find.byTooltip('剧集'));
      await settleRoute();
      await tester.tap(find.widgetWithText(OutlinedButton, 'Episode 2'));
      await tester.pump();
      expect(opens.length, opensBeforeSelection);
      pause.complete();
      pendingPause = null;
      await settle();
      await settleRoute();
      expect(opens.last['title'], contains('Episode 2'));
      await tester.tap(find.byTooltip('剧集'));
      await settleRoute();
      await tester.tap(find.widgetWithText(OutlinedButton, 'Episode 1'));
      await settle();
      await settleRoute();
      expect(opens.last['startMilliseconds'], 71000);
      await event('prepared', {
        'position': 71000,
        'duration': 120000,
        'bufferedPosition': 94000,
        'playing': true,
      });
      final progressSlider = tester.widget<Slider>(
        find.byWidgetPredicate(
          (widget) => widget is Slider && widget.max == 120000,
        ),
      );
      expect(
        progressSlider.secondaryTrackValue,
        greaterThan(progressSlider.value),
        reason:
            'the player must show network-buffered progress beyond playback',
      );
      await tester.tap(find.byTooltip('播放设置'));
      await settleRoute();
      expect(policies.last['pip'], isFalse);
      expect(find.text('播放倍速'), findsNothing);
      expect(find.text('画面比例'), findsNothing);
      expect(find.text('弹幕切换'), findsNothing);
      expect(find.text('播放偏好'), findsNothing);
      expect(find.byType(TextField), findsNothing);
      // The native playing event must not re-arm chrome hiding under the menu.
      await event('state', {
        'position': 71000,
        'duration': 120000,
        'playing': true,
      });
      await tester.pump(const Duration(seconds: 5));
      final chrome = find.ancestor(
        of: find.byTooltip('播放设置'),
        matching: find.byType(AnimatedOpacity),
      );
      expect(tester.widget<AnimatedOpacity>(chrome).opacity, 1);
      await tester.binding.handlePopRoute();
      await settleRoute();
      expect(find.byKey(const ValueKey('player-menu-back')), findsNothing);
      await tester.pump(const Duration(seconds: 5));
      expect(tester.widget<AnimatedOpacity>(chrome).opacity, 0);
      // The menu consumes an outside tap without pausing playback.
      await tester.tapAt(tester.getCenter(find.byType(PlatformViewLink)));
      await settleRoute();
      await tester.tap(find.byTooltip('播放设置'));
      await settleRoute();
      final pauses = nativeCalls.where((call) => call.method == 'pause').length;
      await tester.tapAt(const Offset(12, 80));
      await settleRoute();
      expect(find.byKey(const ValueKey('player-menu-back')), findsNothing);
      expect(
        nativeCalls.where((call) => call.method == 'pause').length,
        pauses,
      );
      expect(tester.widget<AnimatedOpacity>(chrome).opacity, 1);
      await tester.tap(find.byTooltip('关闭自动连播'));
      await settleRoute();
      expect(PlayerSettings.load(prefs).autoNext, isFalse);
      await tester.tap(find.byTooltip('开启自动连播'));
      await settleRoute();
      expect(PlayerSettings.load(prefs).autoNext, isTrue);
      expect(PlayerSettings.load(prefs).autoPip, isFalse);
      await tester.tap(find.byTooltip('视频比例'));
      await settleRoute();
      await tester.tap(find.text('4:3'));
      await settleRoute();
      expect(PlayerSettings.load(prefs).aspectRatio, VideoAspectRatio.ratio4x3);
      await tester.tap(find.byTooltip('视频比例'));
      await settleRoute();
      await tester.tap(find.text('原始比例'));
      await settleRoute();
      final previous = find.widgetWithIcon(
        IconButton,
        Icons.skip_previous_rounded,
      );
      final next = find.widgetWithIcon(IconButton, Icons.skip_next_rounded);
      expect(tester.widget<IconButton>(previous).onPressed, isNull);
      expect(tester.widget<IconButton>(next).onPressed, isNotNull);
      final playbackOpens = opens.length;
      final playbackViews = channels.length;
      for (final size in [
        const Size(280, 640),
        const Size(320, 700),
        const Size(720, 400),
        const Size(1280, 800),
      ]) {
        await tester.binding.setSurfaceSize(size);
        await tester.pump();
        expect(
          channels.length,
          playbackViews,
          reason: 'rotation/resizing must retain the playing native surface',
        );
        expect(
          opens.length,
          playbackOpens,
          reason: 'rotation/resizing must not reload or seek the media',
        );
      }
      await tester.binding.setSurfaceSize(const Size(320, 700));
      await tester.pump();
      int getSeekTarget() =>
          (nativeCalls.lastWhere((call) => call.method == 'seek').arguments
                  as Map)['milliseconds']
              as int;
      final seeksBeforeTap = nativeCalls
          .where((call) => call.method == 'seek')
          .length;
      final surface = find.byType(PlatformViewLink);
      final surfaceRect = tester.getRect(surface);
      final leftPoint = Offset(
        surfaceRect.left + surfaceRect.width * .125,
        surfaceRect.center.dy,
      );
      final rightPoint = Offset(
        surfaceRect.left + surfaceRect.width * .875,
        surfaceRect.center.dy,
      );
      Future<void> doubleTapAt(Offset point) async {
        await tester.tapAt(point);
        await tester.pump(const Duration(milliseconds: 50));
        await tester.tapAt(point);
        await tester.pump(const Duration(milliseconds: 350));
      }

      await tester.tapAt(leftPoint);
      await tester.pump(const Duration(milliseconds: 350));
      expect(
        nativeCalls.where((call) => call.method == 'seek').length,
        seeksBeforeTap,
        reason: 'a single tap at the edge must not change playback position',
      );
      for (final point in [leftPoint, rightPoint]) {
        await doubleTapAt(point);
        expect(nativeCalls.last.method, 'pause');
        expect(
          nativeCalls.where((call) => call.method == 'seek').length,
          seeksBeforeTap,
          reason:
              'edge double taps toggle playback without a fifteen-second seek',
        );
        await event('state', {
          'position': 71000,
          'duration': 120000,
          'playing': true,
        });
      }
      expect(opens.length, playbackOpens);
      await event('state', {
        'position': 71000,
        'duration': 120000,
        'playing': true,
      });
      await tester.tap(find.byKey(const ValueKey('player-skip')));
      await tester.pump();
      expect(
        getSeekTarget(),
        120000,
        reason: '80-second skip also clamps to duration',
      );
      await tester.longPress(find.byKey(const ValueKey('player-skip')));
      await settleRoute();
      await tester.enterText(find.byType(TextFormField), '30');
      await tester.tap(find.text('保存'));
      await settleRoute();
      expect(
        PlayerSettings.load(container.read(preferencesProvider)).skipSeconds,
        30,
      );
      await event('state', {
        'position': 71000,
        'duration': 120000,
        'playing': true,
      });
      await tester.tap(find.byKey(const ValueKey('player-skip')));
      await tester.pump();
      expect(getSeekTarget(), 101000);
      await event('state', {
        'position': 71000,
        'duration': 120000,
        'playing': true,
      });
      final seekCountBeforeDoubleTap = nativeCalls
          .where((call) => call.method == 'seek')
          .length;
      await doubleTapAt(rightPoint);
      expect(nativeCalls.last.method, 'pause');
      expect(
        nativeCalls.where((call) => call.method == 'seek').length,
        seekCountBeforeDoubleTap,
        reason: 'configured skip does not turn double taps into seeking',
      );
      await doubleTapAt(
        Offset(
          surfaceRect.left + surfaceRect.width * .28,
          surfaceRect.center.dy,
        ),
      );
      expect(nativeCalls.last.method, 'pause');
      await event('state', {
        'position': 71000,
        'duration': 120000,
        'playing': false,
      });
      // A preview is not played progress: the timer must not persist it, and
      // cancellation must leave both the decoder and the stored resume intact.
      await tester.pump(const Duration(seconds: 6));
      await settle();
      final storedBeforePreview = await tester.runAsync(
        () => repo.chapterPositionOf(item.sourceId, item.remoteId, 'ep1'),
      );
      expect(storedBeforePreview, 71);
      final seekCountBeforePreview = nativeCalls
          .where((call) => call.method == 'seek')
          .length;
      final preview = await tester.startGesture(surfaceRect.center);
      await preview.moveBy(const Offset(60, 0));
      await tester.pump();
      expect(find.byKey(const ValueKey('player-seek-hud')), findsOneWidget);
      await tester.pump(const Duration(seconds: 6));
      await settle();
      expect(
        await tester.runAsync(
          () => repo.chapterPositionOf(item.sourceId, item.remoteId, 'ep1'),
        ),
        storedBeforePreview,
        reason: 'uncommitted video drag must not overwrite stored resume',
      );
      await preview.cancel();
      await tester.pump(const Duration(seconds: 6));
      await settle();
      expect(
        await tester.runAsync(
          () => repo.chapterPositionOf(item.sourceId, item.remoteId, 'ep1'),
        ),
        storedBeforePreview,
        reason: 'cancelled preview must persist the original played position',
      );
      expect(
        nativeCalls.where((call) => call.method == 'seek').length,
        seekCountBeforePreview,
      );
      expect(opens.length, playbackOpens);
      expect(channels.length, playbackViews);
      await tester.drag(find.byType(Slider), const Offset(30, 0));
      await tester.pump();
      expect(nativeCalls.any((call) => call.method == 'seek'), isTrue);
      await tester.tap(find.byTooltip('播放设置'));
      await settleRoute();
      await tester.tap(find.text('字幕'));
      await settleRoute();
      await tester.tap(find.text('关闭字幕'));
      await settleRoute();
      expect(
        nativeCalls.any((call) => call.method == 'selectSubtitle'),
        isTrue,
      );
      await tester.tap(find.byTooltip('倍速 · 1.0x'));
      await settleRoute();
      expect(find.text('1.5x'), findsOneWidget);
      await tester.tap(find.text('1.5x'));
      await settleRoute();
      expect(
        nativeCalls.any(
          (call) =>
              call.method == 'setRate' &&
              (call.arguments as Map)['rate'] == 1.5,
        ),
        isTrue,
      );
      // In-page discussion must remain parallel to the same live decoder.
      await tester.binding.setSurfaceSize(const Size(400, 800));
      await settleRoute();
      final beforeDiscussion = nativeCalls.length;
      await tester.tap(find.byKey(const ValueKey('player-comments-tab')));
      await settle();
      expect(
        find.byKey(const ValueKey('player-comments-tab')).hitTestable(),
        findsOneWidget,
      );
      await tester.tap(find.byTooltip('剧集'));
      await settleRoute();
      expect(
        find.byType(EpisodeCommentsPanel, skipOffstage: false),
        findsOneWidget,
        reason: 'portrait controls must reuse the below-video panel',
      );
      expect(find.byTooltip('关闭选集'), findsNothing);
      await tester.tap(find.byKey(const ValueKey('player-episodes-tab')));
      await settleRoute();
      await tester.binding.setSurfaceSize(const Size(900, 600));
      await settleRoute();
      expect(find.byTooltip('分集评论'), findsNothing);
      await tester.tap(find.byTooltip('剧集'));
      await settleRoute();
      await tester.tap(find.byKey(const ValueKey('player-comments-tab')));
      await settleRoute();
      expect(
        find.byKey(const ValueKey('player-comments-tab')).hitTestable(),
        findsOneWidget,
      );
      await tester.tap(find.byTooltip('关闭选集'));
      await settleRoute();
      expect(
        opens.length,
        playbackOpens,
        reason: 'comment tabs and overlay must not reopen media',
      );
      expect(
        channels.length,
        playbackViews,
        reason: 'comment layouts must retain the native video view',
      );
      expect(
        nativeCalls
            .skip(beforeDiscussion)
            .where(
              (call) =>
                  const {'open', 'seek', 'pause', 'play'}.contains(call.method),
            ),
        isEmpty,
        reason: 'discussion navigation must not interrupt playback',
      );
      await tester.binding.setSurfaceSize(null);
      await settleRoute();
      await tester.tap(find.byTooltip('全屏'));
      await tester.binding.setSurfaceSize(const Size(720, 320));
      await settleRoute();
      expect(find.byTooltip('退出全屏'), findsOneWidget);
      await tester.tap(find.byTooltip('视频比例'));
      await settleRoute();
      await tester.ensureVisible(find.text('16:10'));
      await tester.tap(find.text('16:10'));
      await settleRoute();
      expect(
        PlayerSettings.load(container.read(preferencesProvider)).aspectRatio,
        VideoAspectRatio.ratio16x10,
      );
      final videoFrame = tester.getSize(find.byType(AndroidViewSurface));
      expect(
        videoFrame.width / videoFrame.height,
        closeTo(1.6, .001),
        reason: 'forced aspect must constrain the actual native surface',
      );
      expect(
        channels.length,
        playbackViews,
        reason: 'aspect changes must retain the active native view',
      );
      expect(
        opens.length,
        playbackOpens,
        reason: 'aspect changes must not reload media',
      );
      await tester.tap(find.byTooltip('退出全屏'));
      await tester.binding.setSurfaceSize(null);
      await settleRoute();
      await event('completed', {
        'position': 120000,
        'duration': 120000,
        'playing': false,
      });
      expect(find.textContaining('Episode 2'), findsWidgets);
      expect(
        await tester.runAsync(
          () => repo.chapterPositionOf(item.sourceId, item.remoteId, 'ep1'),
        ),
        0,
      );
      // A completed episode remains in history but resumes as a replay, never
      // at EOF where the decoder would immediately advance again.
      final opensAtLastEpisode = opens.length;
      await event('prepared', {
        'position': 0,
        'duration': 100000,
        'playing': true,
      });
      expect(
        tester.widget<IconButton>(next).onPressed,
        isNull,
        reason: 'manual next must also stop at the playlist boundary',
      );
      expect(tester.widget<IconButton>(previous).onPressed, isNotNull);
      await event('completed', {
        'position': 100000,
        'duration': 100000,
        'playing': false,
      });
      expect(opens.length, opensAtLastEpisode, reason: '末集不得自动串入另一播放列表');
      await tester.tap(previous);
      await settle();
      expect(opens.last['startMilliseconds'], 0);
      await event('prepared', {
        'position': 0,
        'duration': 180000,
        'playing': true,
      });
      expect(opens.last['title'], contains('Episode 1'));
      await tester.tap(next);
      await settle();
      await event('prepared', {
        'position': 0,
        'duration': 180000,
        'playing': true,
      });
      expect(opens.last['title'], contains('Episode 2'));
      await tester.pumpWidget(const SizedBox());
      await settle();
      await tester.pumpWidget(page(2));
      await settle();
      expect(
        opens.last['startMilliseconds'],
        0,
        reason: 'another episode must not inherit time',
      );
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      await settle();
      await tester.pumpWidget(page(0));
      await settle();
      await event('prepared', {
        'position': 120000,
        'duration': 180000,
        'bufferedPosition': 160000,
        'playing': true,
      });
      await event('state', {
        'position': 150000,
        'duration': 180000,
        'playing': true,
      });
      await tester.runAsync(
        () => db.customStatement(
          "CREATE TRIGGER fail_player_history BEFORE INSERT ON histories BEGIN SELECT RAISE(ABORT, 'simulated disk write failure'); END",
        ),
      );
      await tester.pump(const Duration(seconds: 6));
      await settle();
      expect(find.textContaining('观看进度暂未保存'), findsOneWidget);
      expect(find.text('这一集暂时无法播放'), findsNothing);
      await tester.runAsync(
        () => db.customStatement('DROP TRIGGER fail_player_history'),
      );
      await tester.pump(const Duration(seconds: 6));
      await tester.pumpWidget(const SizedBox());
      await settle();
      expect(
        await tester.runAsync(
          () => repo.chapterPositionOf(item.sourceId, item.remoteId, 'ep1'),
        ),
        150,
        reason: '正常播放和退出持续保存实际播放位置',
      );
      await const PlayerSettings(autoNext: false)
          .save(container.read(preferencesProvider));
      await tester.pumpWidget(page(1));
      await settle();
      await event('prepared', {
        'position': 0,
        'duration': 100000,
        'playing': true,
      });
      await event('completed', {
        'position': 100000,
        'duration': 100000,
        'playing': false,
      });
      await tester.pump(const Duration(seconds: 6));
      await settle();
      expect(
        await tester.runAsync(
          () => repo.chapterPositionOf(item.sourceId, item.remoteId, 'ep2'),
        ),
        0,
        reason: 'timer writes after completion must not restore the EOF anchor',
      );
      await event('state', {
        'position': 12000,
        'duration': 100000,
        'playing': true,
      });
      await tester.pump(const Duration(seconds: 6));
      await settle();
      expect(
        await tester.runAsync(
          () => repo.chapterPositionOf(item.sourceId, item.remoteId, 'ep2'),
        ),
        12,
        reason:
            'notification/Bluetooth replay must resume saving actual progress',
      );
      await event('completed', {
        'position': 100000,
        'duration': 100000,
        'playing': false,
      });
      await tester.pumpWidget(const SizedBox());
      await settle();
      expect(
        await tester.runAsync(
          () => repo.chapterPositionOf(item.sourceId, item.remoteId, 'ep2'),
        ),
        0,
        reason: 'disposal must preserve the completed replay anchor',
      );
      await const PlayerSettings().save(container.read(preferencesProvider));
      await tester.runAsync(
        () => repo.recordHistory(
          sourceId: item.sourceId,
          remoteId: item.remoteId,
          chapter: chapters.first,
          position: 119,
        ),
      );
      await tester.pumpWidget(page(0));
      await settle();
      final legacyOpens = opens.length;
      await event('prepared', {
        'position': 119000,
        'duration': 120000,
        'playing': true,
      });
      await event('completed', {
        'position': 120000,
        'duration': 120000,
        'playing': false,
      });
      expect(
        opens.length,
        legacyOpens,
        reason: 'legacy last-second anchors replay instead of auto-skipping',
      );
      expect(getSeekTarget(), 0);
      await tester.pumpWidget(const SizedBox());
      await settle();
      final openCount = opens.length;
      await tester.pumpWidget(page(-1));
      await settle();
      expect(opens.length, openCount, reason: '无效的未选剧集不得自动播放第一集');
      expect(find.textContaining('尚未选择有效的本站剧集'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
      await settle();
      await tester.pumpWidget(page(0));
      await settle();
      await tester.pump(const Duration(seconds: 31));
      expect(find.textContaining('视频准备超时'), findsOneWidget);
      expect(find.text('这一集暂时无法播放'), findsOneWidget);
      expect(find.text('重新加载'), findsOneWidget);
      final failedOpens = opens.length;
      await tester.tap(find.text('重新加载'));
      await settle();
      expect(opens.length, failedOpens + 1);
      expect(find.text('这一集暂时无法播放'), findsNothing);
      expect(
        find.byType(BackButton),
        findsOneWidget,
        reason: 'failure must retain an immediately usable exit',
      );
      debugDefaultTargetPlatformOverride = null;
    },
  );

  testWidgets(
    'Android landscape keeps its wide controls and density tracks XML, toggles, and episode changes',
    (tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      final db = openTestDatabase();
      final prefs = memoryPreferences();
      final container = ProviderContainer(
        overrides: [
          databaseProvider.overrideWithValue(db),
          downloadRepositoryProvider.overrideWithValue(LocalVideo(db)),
          preferencesProvider.overrideWithValue(prefs),
          secureStoreProvider.overrideWithValue(MemorySecureStore()),
        ],
      );
      const item = MediaItem(
        sourceId: 'resume-2',
        remoteId: 'anime-2',
        title: 'Anime 2',
        type: MediaType.anime,
      );
      const chapters = [
        Chapter(
          sourceId: 'resume-2',
          remoteId: 'ep1',
          title: 'Episode 1',
          volumeTitle: 'main',
          sortIndex: 0,
        ),
        Chapter(
          sourceId: 'resume-2',
          remoteId: 'ep2',
          title: 'Episode 2',
          volumeTitle: 'main',
          sortIndex: 1,
        ),
      ];
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      final channels = <MethodChannel>[];
      messenger.setMockMethodCallHandler(SystemChannels.platform_views, (
        call,
      ) async {
        if (call.method == 'create') {
          final id = (call.arguments as Map)['id'];
          final channel = MethodChannel('triomi/native-video/$id');
          channels.add(channel);
          messenger.setMockMethodCallHandler(channel, (_) async => null);
        }
        return null;
      });
      messenger.setMockMethodCallHandler(
        const MethodChannel('triomi/platform'),
        (call) async {
          if (call.method == 'pickDanmakuXml') {
            return Uint8List.fromList(
              utf8.encode(
                '<i><d p="15,1,25,16777215,0,0,0,0">hi</d>'
                '<d p="60,1,25,16777215,0,0,0,0">mid</d></i>',
              ),
            );
          }
          return null;
        },
      );
      Future<void> settle() async {
        for (var i = 0; i < 12; i++) {
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 20)),
          );
          await tester.pump();
        }
      }

      Future<void> event(String method, Map<String, Object?> args) async {
        final delivered = Completer<void>();
        await messenger.handlePlatformMessage(
          channels.last.name,
          const StandardMethodCodec().encodeMethodCall(
            MethodCall(method, args),
          ),
          (_) => delivered.complete(),
        );
        await delivered.future;
        await settle();
      }

      addTearDown(() async {
        await tester.pumpWidget(const SizedBox());
        await settle();
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
        tester.view.resetPadding();
        tester.view.resetViewPadding();
        tester.view.resetSystemGestureInsets();
        container.dispose();
        await db.close();
        for (final channel in channels) {
          messenger.setMockMethodCallHandler(channel, null);
        }
        messenger.setMockMethodCallHandler(SystemChannels.platform_views, null);
        messenger.setMockMethodCallHandler(
          const MethodChannel('triomi/platform'),
          null,
        );
        await tester.pump(const Duration(seconds: 6));
        debugDefaultTargetPlatformOverride = null;
      });

      tester.view.physicalSize = const Size(800, 360);
      tester.view.devicePixelRatio = 1;
      tester.view.padding = const FakeViewPadding(
        left: 44,
        top: 0,
        right: 0,
        bottom: 24,
      );
      tester.view.viewPadding = const FakeViewPadding(
        left: 44,
        top: 0,
        right: 0,
        bottom: 24,
      );
      tester.view.systemGestureInsets = const FakeViewPadding(
        left: 44,
        top: 0,
        right: 24,
        bottom: 24,
      );

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(
            home: PlayerPage(
              args: PlayerArgs(item: item, chapters: chapters, initialIndex: 0),
            ),
          ),
        ),
      );
      await settle();
      await event('prepared', {
        'position': 10000,
        'duration': 120000,
        'bufferedPosition': 30000,
        'playing': false,
      });

      // Enter Android landscape fullscreen.
      await tester.tap(find.byTooltip('全屏'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(
        tester.getRect(find.byType(AndroidViewSurface)),
        const Rect.fromLTWH(0, 0, 800, 360),
      );
      final controls = [
        find.byType(BackButton),
        find.byTooltip('播放设置'),
        find.byTooltip('上一集'),
        find.byTooltip('退出全屏'),
      ];
      final landscapeBounds = controls.map(tester.getRect).toList();
      tester.view.padding = tester.view.viewPadding = const FakeViewPadding(
        bottom: 24,
      );
      tester.view.resetSystemGestureInsets();
      await tester.pump();
      expect(controls.map(tester.getRect), landscapeBounds);
      expect(
        tester.getRect(find.byTooltip('退出全屏')).bottom,
        lessThanOrEqualTo(360 - 24),
      );

      // PiP keeps full-bleed video and hides controls.
      await event('pip', {'enabled': true});
      expect(
        tester.getRect(find.byType(AndroidViewSurface)),
        const Rect.fromLTWH(0, 0, 800, 360),
      );
      expect(find.byTooltip('退出全屏'), findsNothing);
      await event('pip', {'enabled': false});

      // Import local XML danmaku and verify density bar appears above Slider.
      await tester.tap(find.byTooltip('弹幕设置'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      await tester.tap(find.text('播放'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('来源匹配'), findsOneWidget);
      expect(find.text('弹幕切换'), findsNothing);
      await tester.scrollUntilVisible(
        find.text('本地弹幕'),
        120,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.pump(const Duration(milliseconds: 200));
      await tester.tap(find.widgetWithText(ListTile, '本地弹幕'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      await tester.tap(find.widgetWithText(ListTile, '导入本地弹幕'));
      await settle();
      await tester.pump(const Duration(milliseconds: 300));
      Navigator.of(tester.element(find.text('导入本地弹幕'))).pop();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      final densityFinder = find.byKey(
        const ValueKey('player-danmaku-density'),
      );
      expect(densityFinder, findsOneWidget);
      final densityRect = tester.getRect(densityFinder);
      final sliderRect = tester.getRect(
        find.byWidgetPredicate((w) => w is Slider && w.max == 120000),
      );
      expect(densityRect.bottom, lessThanOrEqualTo(sliderRect.top + 4));
      expect(
        tester.widget<DanmakuDensityBar>(densityFinder).buckets,
        hasLength(danmakuDensityBucketCount),
      );

      // Closing danmaku hides density bar; reopening restores it.
      await tester.tap(find.byTooltip('关闭弹幕'));
      await settle();
      expect(densityFinder, findsNothing);
      await tester.tap(find.byTooltip('打开弹幕'));
      await settle();
      expect(densityFinder, findsOneWidget);

      // Switching episode clears old density data immediately.
      await tester.tap(find.byTooltip('下一集'));
      await settle();
      expect(densityFinder, findsNothing);
      expect(tester.takeException(), isNull);
      debugDefaultTargetPlatformOverride = null;
    },
  );
}
