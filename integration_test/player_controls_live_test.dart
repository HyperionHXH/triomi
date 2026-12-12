import 'dart:convert';
import 'dart:io';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:media_kit/media_kit.dart';
import 'package:media_kit_video/media_kit_video.dart';
import 'package:triomi/core/db/database_provider.dart';
import 'package:triomi/core/models/chapter.dart';
import 'package:triomi/core/models/media_item.dart';
import 'package:triomi/core/models/media_type.dart';
import 'package:triomi/core/storage/preferences.dart';
import 'package:triomi/core/storage/secure_store.dart';
import 'package:triomi/features/downloads/data/download_providers.dart';
import 'package:triomi/features/downloads/data/download_repository.dart';
import 'package:triomi/features/player/data/player_settings.dart';
import 'package:triomi/features/player/player_page.dart';
import 'package:triomi/features/settings/settings_page.dart';

import '../test/fixtures/fake_preferences.dart';
import '../test/fixtures/test_database.dart';

class _LocalVideo extends DownloadRepository {
  _LocalVideo(super.db);

  @override
  Future<String?> localVideoPath(
    String sourceId,
    String remoteId,
    String chapterRemoteId, {
    String? chapterSourceId,
  }) async => File('tools/fixture_media/sample.mp4').absolute.path;
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('Windows native playback keeps one route per control', (
    tester,
  ) async {
    MediaKit.ensureInitialized();
    final db = openTestDatabase();
    final prefs = memoryPreferences();
    final scope = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(db),
        preferencesProvider.overrideWithValue(prefs),
        secureStoreProvider.overrideWithValue(MemorySecureStore()),
        downloadRepositoryProvider.overrideWithValue(_LocalVideo(db)),
      ],
    );
    const args = PlayerArgs(
      item: MediaItem(
        sourceId: 'local-test',
        remoteId: 'video',
        type: MediaType.anime,
        title: 'Playback acceptance',
      ),
      chapters: [
        Chapter(
          sourceId: 'local-test',
          remoteId: '1',
          title: 'Episode 1',
          number: 1,
        ),
      ],
      initialIndex: 0,
    );
    Future<void> frames() async {
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
    }

    Widget home(Widget child) => UncontrolledProviderScope(
      container: scope,
      child: MaterialApp(home: child),
    );
    const platform = MethodChannel('triomi/platform');
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMessageHandler(platform.name, (message) async {
      const codec = StandardMethodCodec();
      if (codec.decodeMethodCall(message!).method != 'pickDanmakuXml') {
        return messenger.delegate.send(platform.name, message);
      }
      return codec.encodeSuccessEnvelope(
        utf8.encode(
          '<i><d p="0.2,1,25,16777215,0,0,0,0">one</d>'
          '<d p="1.1,1,25,16777215,0,0,0,0">two</d></i>',
        ),
      );
    });
    try {
      await tester.pumpWidget(home(const PlayerPage(args: args)));
      final video = tester.widget<Video>(find.byType(Video));
      final player = video.controller.player;
      for (
        var i = 0;
        i < 80 && player.state.position < const Duration(milliseconds: 100);
        i++
      ) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      expect(
        player.state.position,
        greaterThanOrEqualTo(const Duration(milliseconds: 100)),
      );
      await player.pause();
      await frames();
      await tester.tap(find.byTooltip('关闭自动连播'));
      await frames();
      expect(PlayerSettings.load(prefs).autoNext, isFalse);
      await tester.tap(find.byTooltip('播放设置'));
      await frames();
      final menu = find.byKey(const ValueKey('player-menu-panel'));
      expect(menu, findsOneWidget);
      expect(find.descendant(of: menu, matching: find.text('音量')), findsOneWidget);
      for (final label in ['弹幕切换', '播放偏好', '播放倍速', '画面比例', '选集']) {
        expect(
          find.descendant(of: menu, matching: find.text(label)),
          findsNothing,
        );
      }
      await tester.binding.handlePopRoute();
      await frames();
      await tester.tap(find.byTooltip('倍速 · 1.0x'));
      await frames();
      await tester.tap(find.text('1.5x'));
      await frames();
      expect(player.state.rate, 1.5);
      await tester.tap(find.byTooltip('弹幕设置'));
      await frames();
      expect(find.text('屏蔽类型'), findsOneWidget);
      expect(find.byType(TextField), findsNothing);
      expect(find.text('来源匹配'), findsNothing);
      await tester.tap(find.byTooltip('更多弹幕选项'));
      await frames();
      expect(find.text('时间校准'), findsOneWidget);
      expect(find.text('来源匹配'), findsOneWidget);
      expect(find.text('弹幕切换'), findsNothing);
      await tester.tap(find.text('本地弹幕'));
      await frames();
      await tester.tap(find.text('导入本地弹幕'));
      await frames();
      await tester.binding.handlePopRoute();
      await frames();
      final profile = find.byKey(const ValueKey('player-danmaku-density'));
      final seek = find.byType(Slider);
      expect(profile, findsOneWidget);
      expect(
        tester.getRect(profile).bottom,
        closeTo(tester.getRect(seek).center.dy - 2, .1),
      );
      // Focus video surface, test M mute/restore, wheel volume, F fullscreen, and Esc priority.
      await tester.tap(find.byKey(const ValueKey('player-blank-input')));
      await frames();
      await tester.sendKeyEvent(LogicalKeyboardKey.keyM);
      await frames();
      expect(player.state.volume, closeTo(0, 0.5));
      await tester.sendKeyEvent(LogicalKeyboardKey.keyM);
      await frames();
      expect(player.state.volume, closeTo(100, 0.5));
      final area = tester.getRect(
        find.byKey(const ValueKey('player-blank-input')),
      );
      await tester.sendEventToBinding(
        PointerScrollEvent(
          position: area.center,
          scrollDelta: const Offset(0, 120),
        ),
      );
      await frames();
      expect(player.state.volume, closeTo(95, 0.5));

      // F enters fullscreen; reveal chrome before opening drawer/menu, then verify Esc priority.
      await tester.sendKeyEvent(LogicalKeyboardKey.keyF);
      await frames();
      expect(find.byTooltip('退出全屏'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('player-blank-input')));
      await frames();
      await tester.tap(find.byTooltip('剧集'));
      await frames();
      expect(find.byTooltip('关闭选集'), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await frames();
      expect(find.byTooltip('关闭选集'), findsNothing);
      expect(find.byTooltip('退出全屏'), findsOneWidget);
      await tester.tap(find.byTooltip('播放设置'));
      await frames();
      expect(find.text('音量'), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await frames();
      expect(find.text('音量'), findsNothing);
      expect(find.byTooltip('退出全屏'), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await frames();
      expect(find.byTooltip('全屏'), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await frames();
      expect(find.byType(PlayerPage), findsOneWidget);
      expect(
        identical(
          tester.widget<Video>(find.byType(Video)).controller.player,
          player,
        ),
        isTrue,
      );
      await tester.pumpWidget(home(const PlaybackPreferencesPage()));
      await frames();
      await tester.tap(find.text('后台音频'));
      await frames();
      expect(PlayerSettings.load(prefs).backgroundAudio, isTrue);
      expect(PlayerSettings.load(prefs).autoNext, isFalse);
    } finally {
      messenger.setMockMessageHandler(platform.name, null);
      await tester.pumpWidget(const SizedBox.shrink());
      await frames();
      scope.dispose();
      await db.close();
    }
  }, skip: !Platform.isWindows);
}
