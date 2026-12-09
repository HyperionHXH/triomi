import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:triomi/features/player/player_interaction_surface.dart';

class _PlayerHarness extends StatefulWidget {
  const _PlayerHarness({super.key, this.topToolbar = false});
  final bool topToolbar;

  @override
  State<_PlayerHarness> createState() => _PlayerHarnessState();
}

class _PlayerHarnessState extends State<_PlayerHarness> {
  Duration position = const Duration(seconds: 120);
  Duration duration = const Duration(minutes: 10);
  Duration? previewOrigin;
  double volume = .5;
  double brightness = .5;
  bool enabled = true;
  bool deviceVolume = false;
  bool volumeEnabled = true;
  bool mediaActionsEnabled = true;
  bool doubleTapSeek = false;
  final mediaActions = <String>[];
  double? requestedVolume;
  int session = 0;
  final seeks = <Duration>[];
  final holds = <bool>[];
  int saves = 0;
  int toggles = 0;
  int fullscreenToggles = 0;
  int controlActivations = 0;
  final sliderFocus = FocusNode();
  final buttonFocus = FocusNode();
  final textFocus = FocusNode();

  void update(VoidCallback action) => setState(action);

  @override
  void dispose() {
    sliderFocus.dispose();
    buttonFocus.dispose();
    textFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    home: Scaffold(
      body: Center(
        child: SizedBox(
          width: 600,
          height: 400,
          child: PlayerInteractionSurface(
            enabled: enabled,
            session: session,
            position: position,
            duration: duration,
            volume: volume,
            volumeFollowsDevice: deviceVolume,
            volumeEnabled: volumeEnabled,
            brightness: brightness,
            brightnessEnabled: true,
            holdSpeed: 2.5,
            doubleTapSeek: doubleTapSeek,
            seekHudTop: widget.topToolbar ? 58 : 25,
            onTap: () {},
            onTogglePlay: () => toggles++,
            onToggleFullscreen: () => fullscreenToggles++,
            onPlay: mediaActionsEnabled ? () => mediaActions.add('play') : null,
            onPause: mediaActionsEnabled
                ? () => mediaActions.add('pause')
                : null,
            onStop: mediaActionsEnabled ? () => mediaActions.add('stop') : null,
            onNext: mediaActionsEnabled ? () => mediaActions.add('next') : null,
            onPrevious: mediaActionsEnabled
                ? () => mediaActions.add('previous')
                : null,
            onSeek: (target) => setState(() {
              seeks.add(target);
              position = target;
            }),
            onScrubStart: () => previewOrigin = position,
            onScrubUpdate: (target) => setState(() => position = target),
            onScrubEnd: (target) => setState(() {
              if (target == null) {
                position = previewOrigin ?? position;
              } else {
                seeks.add(target);
                position = target;
              }
              previewOrigin = null;
            }),
            onVolumeChanged: (value) => setState(() {
              requestedVolume = value;
              if (!deviceVolume) volume = value;
            }),
            onVolumeEnd: () => saves++,
            onBrightnessChanged: (value) => setState(() => brightness = value),
            onHoldChanged: holds.add,
            controls: Stack(
              children: [
                if (widget.topToolbar)
                  const Align(
                    alignment: Alignment.topCenter,
                    child: SizedBox(
                      key: ValueKey('player-test-toolbar'),
                      height: 48,
                      width: double.infinity,
                      child: ColoredBox(color: Colors.red),
                    ),
                  ),
                Align(
                  alignment: Alignment.bottomCenter,
                  child: SizedBox(
                    height: 90,
                    child: Column(
                      children: [
                        Slider(
                          focusNode: sliderFocus,
                          value: position.inSeconds.toDouble(),
                          max: duration.inSeconds.toDouble(),
                          onChanged: (_) =>
                              throw StateError('Slider consumed arrow'),
                        ),
                        SizedBox(
                          height: 40,
                          child: Row(
                            children: [
                              TextButton(
                                focusNode: buttonFocus,
                                onPressed: () => controlActivations++,
                                child: const Text('Control'),
                              ),
                              Expanded(child: TextField(focusNode: textFocus)),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            child: const ColoredBox(color: Colors.black),
          ),
        ),
      ),
    ),
  );
}

Future<bool> _mediaEvent(
  WidgetTester tester,
  LogicalKeyboardKey key, {
  bool repeat = false,
  bool up = false,
}) {
  // Explicit play/pause have logical events but no Windows VK mapping in the
  // Flutter simulator. Android's mapping emits the same production KeyEvent.
  if (up) {
    return tester.sendKeyUpEvent(
      key,
      platform: 'android',
      physicalKey: PhysicalKeyboardKey.mediaPlayPause,
    );
  }
  if (repeat) {
    return tester.sendKeyRepeatEvent(
      key,
      platform: 'android',
      physicalKey: PhysicalKeyboardKey.mediaPlayPause,
    );
  }
  return tester.sendKeyDownEvent(
    key,
    platform: 'android',
    physicalKey: PhysicalKeyboardKey.mediaPlayPause,
  );
}

void main() {
  testWidgets('Windows media keys dispatch supported actions exactly once', (
    tester,
  ) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    final key = GlobalKey<_PlayerHarnessState>();
    await tester.pumpWidget(_PlayerHarness(key: key));
    key.currentState!.buttonFocus.requestFocus();
    await tester.pump();
    for (final mediaKey in [
      LogicalKeyboardKey.mediaPlayPause,
      LogicalKeyboardKey.mediaPlay,
      LogicalKeyboardKey.mediaPause,
      LogicalKeyboardKey.mediaStop,
      LogicalKeyboardKey.mediaTrackNext,
      LogicalKeyboardKey.mediaTrackPrevious,
    ]) {
      expect(await _mediaEvent(tester, mediaKey), isTrue);
      expect(await _mediaEvent(tester, mediaKey, repeat: true), isTrue);
      expect(await _mediaEvent(tester, mediaKey, up: true), isTrue);
    }
    expect(key.currentState!.toggles, 1);
    expect(key.currentState!.mediaActions, [
      'play',
      'pause',
      'stop',
      'next',
      'previous',
    ]);
    expect(key.currentState!.controlActivations, 0);
    key.currentState!.update(
      () => key.currentState!.mediaActionsEnabled = false,
    );
    await tester.pump();
    for (final mediaKey in [
      LogicalKeyboardKey.mediaPlay,
      LogicalKeyboardKey.mediaPause,
      LogicalKeyboardKey.mediaStop,
      LogicalKeyboardKey.mediaTrackNext,
      LogicalKeyboardKey.mediaTrackPrevious,
    ]) {
      expect(await _mediaEvent(tester, mediaKey), isFalse);
      expect(await _mediaEvent(tester, mediaKey, up: true), isFalse);
    }
    expect(key.currentState!.mediaActions.length, 5);
    await tester.pumpWidget(const SizedBox());
    debugDefaultTargetPlatformOverride = null;
  });

  testWidgets('media keys respect editor, modifiers, route and lifecycle', (
    tester,
  ) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    final key = GlobalKey<_PlayerHarnessState>();
    await tester.pumpWidget(_PlayerHarness(key: key));
    final state = key.currentState!;
    state.textFocus.requestFocus();
    await tester.pump();
    expect(
      await tester.sendKeyEvent(LogicalKeyboardKey.mediaPlayPause),
      isFalse,
    );
    state.buttonFocus.requestFocus();
    await tester.pump();
    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    expect(
      await tester.sendKeyEvent(LogicalKeyboardKey.mediaPlayPause),
      isFalse,
    );
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    final context = tester.element(find.byType(PlayerInteractionSurface));
    unawaited(
      showDialog<void>(
        context: context,
        builder: (_) => const AlertDialog(content: Text('Media dialog')),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      await tester.sendKeyEvent(LogicalKeyboardKey.mediaPlayPause),
      isFalse,
    );
    Navigator.of(context, rootNavigator: true).pop();
    await tester.pumpAndSettle();
    state.buttonFocus.requestFocus();
    await tester.pump();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    await tester.pump();
    expect(
      await tester.sendKeyEvent(LogicalKeyboardKey.mediaPlayPause),
      isFalse,
    );
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    state.update(() => state.enabled = false);
    await tester.pump();
    expect(
      await tester.sendKeyEvent(LogicalKeyboardKey.mediaPlayPause),
      isFalse,
    );
    expect(state.toggles, 0);
    expect(state.mediaActions, isEmpty);
    await tester.pumpWidget(const SizedBox());
    debugDefaultTargetPlatformOverride = null;
  });

  testWidgets('Android media keys retain the native playback boundary', (
    tester,
  ) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    final key = GlobalKey<_PlayerHarnessState>();
    await tester.pumpWidget(_PlayerHarness(key: key));
    key.currentState!.buttonFocus.requestFocus();
    await tester.pump();
    expect(
      await tester.sendKeyEvent(LogicalKeyboardKey.mediaPlayPause),
      isFalse,
    );
    expect(await _mediaEvent(tester, LogicalKeyboardKey.mediaPlay), isFalse);
    expect(
      await _mediaEvent(tester, LogicalKeyboardKey.mediaPlay, up: true),
      isFalse,
    );
    expect(key.currentState!.toggles, 0);
    expect(key.currentState!.mediaActions, isEmpty);
    await tester.pumpWidget(const SizedBox());
    debugDefaultTargetPlatformOverride = null;
  });

  testWidgets('space toggles playback once from video and focused controls', (
    tester,
  ) async {
    final key = GlobalKey<_PlayerHarnessState>();
    await tester.pumpWidget(_PlayerHarness(key: key));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('player-blank-input')));
    await tester.pump(kDoubleTapTimeout);
    await tester.sendKeyDownEvent(LogicalKeyboardKey.space);
    await tester.sendKeyRepeatEvent(LogicalKeyboardKey.space);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.space);
    expect(key.currentState!.toggles, 1);
    key.currentState!.buttonFocus.requestFocus();
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    expect(key.currentState!.toggles, 2);
    key.currentState!.sliderFocus.requestFocus();
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    expect(key.currentState!.toggles, 3);
    expect(key.currentState!.controlActivations, 0);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('space does not control playback while editing or covered', (
    tester,
  ) async {
    final key = GlobalKey<_PlayerHarnessState>();
    await tester.pumpWidget(_PlayerHarness(key: key));
    await tester.pump();
    key.currentState!.textFocus.requestFocus();
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    expect(key.currentState!.toggles, 0);
    key.currentState!.buttonFocus.requestFocus();
    await tester.pump();
    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    expect(key.currentState!.toggles, 0);
    final context = tester.element(find.byType(PlayerInteractionSurface));
    unawaited(
      showDialog<void>(
        context: context,
        builder: (_) => const AlertDialog(content: Text('Dialog')),
      ),
    );
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    expect(key.currentState!.toggles, 0);
    Navigator.of(context, rootNavigator: true).pop();
    await tester.pumpAndSettle();
    key.currentState!.buttonFocus.requestFocus();
    key.currentState!.update(() => key.currentState!.enabled = false);
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    expect(key.currentState!.toggles, 0);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets(
    'device HUD follows snapped readback and external keys; unavailable volume has no writes',
    (tester) async {
      final key = GlobalKey<_PlayerHarnessState>();
      await tester.pumpWidget(_PlayerHarness(key: key));
      final state = key.currentState!;
      state.update(() => state.deviceVolume = true);
      state.sliderFocus.requestFocus();
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
      await tester.pump();
      expect(state.requestedVolume, closeTo(.6, .001));
      expect(
        find.text('音量 50%'),
        findsOneWidget,
        reason: 'A pending device request must not invent a level',
      );
      state.update(() => state.volume = 8 / 15);
      await tester.pump();
      expect(find.text('音量 53%'), findsOneWidget);
      state.update(() => state.volume = .4);
      await tester.pump();
      expect(
        find.text('音量 40%'),
        findsOneWidget,
        reason: 'Physical keys may update the same visible HUD',
      );
      state.update(() {
        state.volumeEnabled = false;
        state.requestedVolume = null;
      });
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
      await tester.pump();
      expect(state.requestedVolume, isNull);
      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets(
    'blank drag previews full-width 180s and commits once on release',
    (tester) async {
      final key = GlobalKey<_PlayerHarnessState>();
      await tester.pumpWidget(_PlayerHarness(key: key));
      await tester.pump();
      final area = tester.getRect(
        find.byKey(const ValueKey('player-blank-input')),
      );
      final drag = await tester.startGesture(
        area.center - const Offset(180, 0),
      );
      await drag.moveBy(const Offset(120, 0));
      await tester.pump();
      expect(key.currentState!.seeks, isEmpty);
      expect(find.byKey(const ValueKey('player-seek-hud')), findsOneWidget);
      expect(find.textContaining('+36 秒'), findsOneWidget);
      expect(key.currentState!.position, const Duration(seconds: 156));
      await drag.up();
      await tester.pump();
      expect(key.currentState!.seeks, [const Duration(seconds: 156)]);
      expect(key.currentState!.toggles, 0);
      await tester.pump(const Duration(seconds: 2));
    },
  );
  testWidgets(
    'drag cancellation rolls back and both bounds clamp without a seek',
    (tester) async {
      final key = GlobalKey<_PlayerHarnessState>();
      await tester.pumpWidget(_PlayerHarness(key: key));
      await tester.pump();
      final area = tester.getRect(
        find.byKey(const ValueKey('player-blank-input')),
      );
      var drag = await tester.startGesture(area.center);
      await drag.moveBy(const Offset(-600, 0));
      await tester.pump();
      expect(key.currentState!.position, Duration.zero);
      expect(key.currentState!.seeks, isEmpty);
      await drag.cancel();
      await tester.pump();
      expect(key.currentState!.position, const Duration(seconds: 120));
      expect(key.currentState!.seeks, isEmpty);
      key.currentState!.update(
        () => key.currentState!.position = const Duration(seconds: 590),
      );
      await tester.pump();
      drag = await tester.startGesture(area.center);
      await drag.moveBy(const Offset(120, 0));
      await tester.pump();
      expect(key.currentState!.position, const Duration(minutes: 10));
      await drag.up();
      await tester.pump();
      expect(key.currentState!.seeks, [const Duration(minutes: 10)]);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(milliseconds: 50));
    },
  );

  for (final size in [const Size(360, 640), const Size(1280, 720)]) {
    testWidgets('scrubbing keeps progress in a compact top capsule at $size', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(size);
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final key = GlobalKey<_PlayerHarnessState>();
      await tester.pumpWidget(_PlayerHarness(key: key));
      await tester.pump();
      final area = tester.getRect(
        find.byKey(const ValueKey('player-blank-input')),
      );
      final drag = await tester.startGesture(area.center - const Offset(80, 0));
      await drag.moveBy(const Offset(60, 0));
      await tester.pump();
      final hud = tester.getRect(find.byKey(const ValueKey('player-seek-hud')));
      expect(hud.width, lessThanOrEqualTo(200));
      expect(hud.height, lessThanOrEqualTo(48));
      expect(hud.center.dx, closeTo(area.center.dx, 1));
      expect(hud.top, inInclusiveRange(area.top + 16, area.top + 32));
      expect(hud.bottom, lessThan(area.center.dy));
      expect(key.currentState!.seeks, isEmpty);
      expect(find.textContaining('2:'), findsWidgets);
      await drag.up();
      await tester.pump();
      expect(key.currentState!.seeks.single, key.currentState!.position);
      expect(tester.takeException(), isNull);
      await tester.pump(const Duration(seconds: 2));
    });
    testWidgets('seek feedback stays below visible top controls at $size', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(size);
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final key = GlobalKey<_PlayerHarnessState>();
      await tester.pumpWidget(_PlayerHarness(key: key, topToolbar: true));
      await tester.pump();
      final area = tester.getRect(
        find.byKey(const ValueKey('player-blank-input')),
      );
      final gesture = await tester.startGesture(
        area.center - const Offset(80, 0),
      );
      await gesture.moveBy(const Offset(60, 0));
      await tester.pump();
      final hud = tester.getRect(find.byKey(const ValueKey('player-seek-hud')));
      expect(hud.width, lessThanOrEqualTo(200));
      final toolbar = tester.getRect(
        find.byKey(const ValueKey('player-test-toolbar')),
      );
      expect(hud.top, greaterThanOrEqualTo(toolbar.bottom + 8));
      expect(hud.height, lessThanOrEqualTo(48));
      expect(hud.center.dx, closeTo(area.center.dx, 1));
      expect(hud.bottom, lessThan(area.center.dy));
      await gesture.up();
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
    testWidgets(
      'both halves keep a compact top HUD and persist actual levels at $size',
      (tester) async {
        await tester.binding.setSurfaceSize(size);
        addTearDown(() => tester.binding.setSurfaceSize(null));
        final key = GlobalKey<_PlayerHarnessState>();
        await tester.pumpWidget(_PlayerHarness(key: key));
        await tester.pump();
        final area = tester.getRect(
          find.byKey(const ValueKey('player-blank-input')),
        );
        void expectCompactLevelHud() {
          final hud = tester.getRect(
            find.byKey(const ValueKey('player-level-hud')),
          );
          expect(hud.width, lessThanOrEqualTo(200));
          expect(hud.height, lessThanOrEqualTo(48));
          expect(hud.center.dx, closeTo(area.center.dx, 1));
          expect(hud.top, inInclusiveRange(area.top + 16, area.top + 32));
          expect(hud.bottom, lessThan(area.center.dy));
          expect(tester.takeException(), isNull);
        }

        var drag = await tester.startGesture(area.center - const Offset(60, 0));
        await drag.moveBy(const Offset(0, -80));
        await tester.pump();
        expect(key.currentState!.brightness, closeTo(.7, .001));
        expect(find.text('亮度 70%'), findsOneWidget);
        expectCompactLevelHud();
        expect(
          tester
              .widget<LinearProgressIndicator>(
                find.byType(LinearProgressIndicator),
              )
              .value,
          closeTo(.7, .001),
        );
        await drag.up();
        await tester.pump(const Duration(milliseconds: 500));
        expect(find.text('亮度 70%'), findsOneWidget);
        await tester.pump(const Duration(seconds: 1));
        expect(find.byKey(const ValueKey('player-level-hud')), findsNothing);
        drag = await tester.startGesture(area.center + const Offset(60, 0));
        await drag.moveBy(const Offset(0, 80));
        await tester.pump();
        expect(key.currentState!.volume, closeTo(.3, .001));
        expect(find.text('音量 30%'), findsOneWidget);
        expectCompactLevelHud();
        await drag.up();
        await tester.pump();
        expect(key.currentState!.saves, 1);
        expect(key.currentState!.seeks, isEmpty);
        await tester.pumpWidget(const SizedBox());
        await tester.pump(const Duration(milliseconds: 50));
      },
    );
  }

  for (final direction in [
    LogicalKeyboardKey.arrowLeft,
    LogicalKeyboardKey.arrowRight,
  ]) {
    testWidgets(
      '${direction.keyLabel} wins over focused slider, ramps and resets',
      (tester) async {
        final key = GlobalKey<_PlayerHarnessState>();
        await tester.pumpWidget(_PlayerHarness(key: key));
        await tester.pump();
        key.currentState!.update(
          () => key.currentState!.position = const Duration(seconds: 300),
        );
        key.currentState!.sliderFocus.requestFocus();
        await tester.pump();
        final sign = direction == LogicalKeyboardKey.arrowLeft ? -1 : 1;
        await tester.sendKeyDownEvent(direction);
        await tester.pump();
        expect(key.currentState!.position, Duration(seconds: 300 + sign * 15));
        await tester.sendKeyRepeatEvent(direction); // Throttled native repeat.
        expect(key.currentState!.seeks, hasLength(1));
        var expected = 300 + sign * 15;
        for (final step in [20, 25, 30, 30]) {
          await tester.pump(const Duration(milliseconds: 200));
          await tester.sendKeyRepeatEvent(direction);
          await tester.pump();
          expected += sign * step;
          expect(key.currentState!.position, Duration(seconds: expected));
        }
        await tester.sendKeyUpEvent(direction);
        await tester.pump();
        key.currentState!.buttonFocus.requestFocus();
        await tester.pump();
        await tester.sendKeyEvent(direction);
        await tester.pump();
        expect(
          key.currentState!.position,
          Duration(seconds: expected + sign * 15),
        );
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox());
      },
    );
  }

  testWidgets(
    'volume arrows are app steps with HUD and text fields keep their keys',
    (tester) async {
      final key = GlobalKey<_PlayerHarnessState>();
      await tester.pumpWidget(_PlayerHarness(key: key));
      await tester.pump();
      key.currentState!.sliderFocus.requestFocus();
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
      await tester.pump();
      expect(key.currentState!.volume, closeTo(.6, .001));
      expect(find.text('音量 60%'), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.pump();
      expect(key.currentState!.volume, closeTo(.5, .001));
      expect(key.currentState!.saves, 2);
      key.currentState!.textFocus.requestFocus();
      await tester.pump();
      await tester.enterText(find.byType(TextField), 'text');
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      expect(key.currentState!.seeks, isEmpty);
      expect(key.currentState!.saves, 2);
      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets(
    'controls intercept drags and disabled surface ignores player keys',
    (tester) async {
      final key = GlobalKey<_PlayerHarnessState>();
      await tester.pumpWidget(_PlayerHarness(key: key));
      await tester.pump();
      await tester.drag(find.text('Control'), const Offset(90, 0));
      expect(key.currentState!.seeks, isEmpty);
      expect(key.currentState!.previewOrigin, isNull);
      key.currentState!.buttonFocus.requestFocus();
      key.currentState!.update(() => key.currentState!.enabled = false);
      await tester.pump();
      expect(find.byKey(const ValueKey('player-blank-input')), findsNothing);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      expect(key.currentState!.seeks, isEmpty);
      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets(
    'mouse hold restores on release, pointer cancel and route loss without playback',
    (tester) async {
      final key = GlobalKey<_PlayerHarnessState>();
      await tester.pumpWidget(_PlayerHarness(key: key));
      await tester.pump();
      final area = tester.getRect(
        find.byKey(const ValueKey('player-blank-input')),
      );
      var mouse = await tester.startGesture(
        area.center,
        kind: PointerDeviceKind.mouse,
      );
      await tester.pump(kLongPressTimeout + const Duration(milliseconds: 10));
      expect(key.currentState!.holds, [true]);
      final speedHud = tester.getRect(
        find.byKey(const ValueKey('player-speed-hud')),
      );
      expect(speedHud.width, lessThan(150));
      expect(speedHud.height, lessThan(40));
      expect(speedHud.center.dx, closeTo(area.center.dx, 1));
      expect(speedHud.top, lessThan(area.top + 48));
      expect(find.text('2.5x'), findsOneWidget);
      await mouse.up();
      await tester.pump();
      expect(key.currentState!.holds, [true, false]);
      mouse = await tester.startGesture(
        area.center,
        kind: PointerDeviceKind.mouse,
      );
      await tester.pump(kLongPressTimeout + const Duration(milliseconds: 10));
      await mouse.cancel();
      await tester.pump();
      expect(key.currentState!.holds, [true, false, true, false]);
      mouse = await tester.startGesture(
        area.center,
        kind: PointerDeviceKind.mouse,
      );
      await tester.pump(kLongPressTimeout + const Duration(milliseconds: 10));
      final context = tester.element(find.byType(PlayerInteractionSurface));
      unawaited(
        showDialog<void>(
          context: context,
          builder: (_) => const AlertDialog(content: Text('Dialog')),
        ),
      );
      await tester.pumpAndSettle();
      expect(key.currentState!.holds, [true, false, true, false, true, false]);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      expect(key.currentState!.seeks, isEmpty);
      expect(key.currentState!.toggles, 0);
      await mouse.up();
      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets('volume keys cannot discard an active seek preview', (
    tester,
  ) async {
    final key = GlobalKey<_PlayerHarnessState>();
    await tester.pumpWidget(_PlayerHarness(key: key));
    await tester.pump();
    final area = tester.getRect(
      find.byKey(const ValueKey('player-blank-input')),
    );
    final drag = await tester.startGesture(area.center);
    await drag.moveBy(const Offset(120, 0));
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.pump();
    await drag.up();
    await tester.pump();
    expect(key.currentState!.seeks, [const Duration(seconds: 156)]);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 50));
  });

  testWidgets(
    'session and lifecycle loss cancel preview and held repeat state',
    (tester) async {
      final key = GlobalKey<_PlayerHarnessState>();
      await tester.pumpWidget(_PlayerHarness(key: key));
      await tester.pump();
      final area = tester.getRect(
        find.byKey(const ValueKey('player-blank-input')),
      );
      final drag = await tester.startGesture(area.center);
      await drag.moveBy(const Offset(90, 0));
      await tester.pump();
      key.currentState!.update(() => key.currentState!.session++);
      await tester.pump();
      await tester.pump();
      expect(key.currentState!.position, const Duration(seconds: 120));
      expect(find.byKey(const ValueKey('player-seek-hud')), findsNothing);
      await drag.up();
      await tester.sendKeyDownEvent(LogicalKeyboardKey.arrowRight);
      await tester.pump();
      expect(key.currentState!.seeks, [const Duration(seconds: 135)]);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      await tester.pump();
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump(const Duration(milliseconds: 250));
      await tester.sendKeyRepeatEvent(LogicalKeyboardKey.arrowRight);
      expect(key.currentState!.seeks, hasLength(1));
      await tester.sendKeyUpEvent(LogicalKeyboardKey.arrowRight);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pump();
      expect(key.currentState!.seeks.last, const Duration(seconds: 150));
      await tester.pumpWidget(const SizedBox());
    },
  );
  testWidgets(
    'double taps toggle playback across the full surface without seeking',
    (tester) async {
      final key = GlobalKey<_PlayerHarnessState>();
      await tester.pumpWidget(_PlayerHarness(key: key));
      await tester.pump();
      final area = tester.getRect(
        find.byKey(const ValueKey('player-blank-input')),
      );
      for (final offset in [-240.0, 240.0, 0.0]) {
        final point = area.center + Offset(offset, 0);
        await tester.tapAt(point);
        await tester.pump(const Duration(milliseconds: 80));
        await tester.tapAt(point);
        await tester.pump(const Duration(milliseconds: 350));
      }
      expect(key.currentState!.seeks, isEmpty);
      expect(key.currentState!.position, const Duration(seconds: 120));
      expect(key.currentState!.toggles, 3);
      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets(
    'enabled side taps seek with directional feedback only on mobile touch',
    (tester) async {
      final key = GlobalKey<_PlayerHarnessState>();
      await tester.pumpWidget(_PlayerHarness(key: key, topToolbar: true));
      final state = key.currentState!;
      state.update(() => state.doubleTapSeek = true);
      await tester.pump();
      final area = tester.getRect(
        find.byKey(const ValueKey('player-blank-input')),
      );
      Future<void> doubleTap(
        double fraction, {
        PointerDeviceKind kind = PointerDeviceKind.touch,
      }) async {
        final point = Offset(area.left + area.width * fraction, area.center.dy);
        await tester.tapAt(point, kind: kind);
        await tester.pump(const Duration(milliseconds: 60));
        await tester.tapAt(point, kind: kind);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 130));
      }

      final arrows = find.byKey(const ValueKey('player-double-tap-arrows'));
      if (defaultTargetPlatform == TargetPlatform.windows) {
        await doubleTap(.9, kind: PointerDeviceKind.mouse);
        await doubleTap(.1);
        expect(state.toggles, 2);
        expect(state.seeks, isEmpty);
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
        expect(state.seeks.single, const Duration(seconds: 135));
        expect(arrows, findsNothing);
      } else {
        final hud = find.byKey(const ValueKey('player-seek-hud'));
        await doubleTap(.249);
        expect(state.seeks.single, const Duration(seconds: 105));
        expect(find.text('1:45 / 10:00\n-15 秒'), findsOneWidget);
        expect(
          tester.getCenter(arrows).dx,
          lessThan(area.left + area.width / 4),
        );
        List<double> opacities() => tester
            .widgetList<Opacity>(
              find.descendant(of: arrows, matching: find.byType(Opacity)),
            )
            .map((w) => w.opacity)
            .toList();
        final first = opacities();
        expect(first, hasLength(2));
        expect(first.first, greaterThan(first.last));
        await tester.pump(const Duration(milliseconds: 120));
        final second = opacities();
        expect(second.first, lessThan(second.last));
        final seekTop = tester.getTopLeft(hud).dy;

        await doubleTap(.751);
        expect(state.seeks.last, const Duration(seconds: 120));
        expect(find.text('2:00 / 10:00\n+15 秒'), findsOneWidget);
        expect(
          tester.getCenter(arrows).dx,
          greaterThan(area.left + area.width * .75),
        );
        await tester.pump(const Duration(milliseconds: 1200));
        expect(hud, findsNothing);
        expect(arrows, findsNothing);

        for (final fraction in [.25, .5, .75]) {
          await doubleTap(fraction);
        }
        await doubleTap(.9, kind: PointerDeviceKind.mouse);
        expect(state.toggles, 4);
        expect(state.seeks, hasLength(2));

        for (final (position, fraction, target) in [
          (4, .1, 0),
          (594, .9, 600),
        ]) {
          state.update(() => state.position = Duration(seconds: position));
          await tester.pump();
          await doubleTap(fraction);
          expect(state.seeks.last, Duration(seconds: target));
          final count = state.seeks.length;
          await doubleTap(fraction);
          expect(state.seeks, hasLength(count));
        }
        final drag = await tester.startGesture(
          area.center + const Offset(70, 0),
        );
        await drag.moveBy(const Offset(0, 60));
        await tester.pump();
        expect(hud, findsNothing);
        expect(arrows, findsNothing);
        expect(
          tester.getTopLeft(find.byKey(const ValueKey('player-level-hud'))).dy,
          seekTop,
        );
        await drag.up();
      }
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(milliseconds: 50));
    },
    variant: TargetPlatformVariant({
      TargetPlatform.android,
      TargetPlatform.iOS,
      TargetPlatform.windows,
    }),
  );

  testWidgets('focus loss stops repeats and hold without waiting for key-up', (
    tester,
  ) async {
    final key = GlobalKey<_PlayerHarnessState>();
    await tester.pumpWidget(_PlayerHarness(key: key));
    await tester.pump();
    await tester.sendKeyDownEvent(LogicalKeyboardKey.arrowRight);
    await tester.pump();
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    await tester.sendKeyRepeatEvent(LogicalKeyboardKey.arrowRight);
    expect(key.currentState!.seeks, [const Duration(seconds: 135)]);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.arrowRight);
    key.currentState!.buttonFocus.requestFocus();
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pump();
    expect(key.currentState!.seeks.last, const Duration(seconds: 150));
    final area = tester.getRect(
      find.byKey(const ValueKey('player-blank-input')),
    );
    final pointer = await tester.startGesture(area.center);
    await tester.pump(kLongPressTimeout + const Duration(milliseconds: 10));
    expect(key.currentState!.holds, [true]);
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pump();
    expect(key.currentState!.holds, [true, false]);
    await pointer.up();
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets(
    'Windows F/M and unobstructed wheel adjust fullscreen/mute/volume while ignoring editing, overlays and controls',
    (tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.windows;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);
      final key = GlobalKey<_PlayerHarnessState>();
      await tester.pumpWidget(_PlayerHarness(key: key));
      await tester.pump();
      final state = key.currentState!;
      final area = tester.getRect(
        find.byKey(const ValueKey('player-blank-input')),
      );

      // F toggles fullscreen once per press (not on repeat) and respects text/overlays.
      await tester.sendKeyDownEvent(LogicalKeyboardKey.keyF);
      await tester.sendKeyRepeatEvent(LogicalKeyboardKey.keyF);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.keyF);
      await tester.pump();
      expect(state.fullscreenToggles, 1);

      // M mutes from 0.5 -> 0.0 and restores 0.5, showing HUD.
      await tester.sendKeyDownEvent(LogicalKeyboardKey.keyM);
      await tester.sendKeyRepeatEvent(LogicalKeyboardKey.keyM);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.keyM);
      await tester.pump();
      expect(state.volume, 0.0);
      expect(state.saves, 1);
      expect(find.text('音量 0%'), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyM);
      await tester.pump();
      expect(state.volume, closeTo(0.5, 0.001));
      expect(state.saves, 2);
      expect(find.text('音量 50%'), findsOneWidget);

      // Unobstructed surface wheel changes volume; obstructed control does not.
      await tester.sendEventToBinding(
        PointerScrollEvent(
          position: area.center,
          scrollDelta: const Offset(0, -120),
        ),
      );
      await tester.pump();
      expect(state.volume, closeTo(0.55, 0.001));
      expect(find.text('音量 55%'), findsOneWidget);
      await tester.sendEventToBinding(
        PointerScrollEvent(
          position: tester.getCenter(find.text('Control')),
          scrollDelta: const Offset(0, 120),
        ),
      );
      await tester.pump();
      expect(state.volume, closeTo(0.55, 0.001));

      // Text input and modal overlays keep F/M/wheel untouched.
      state.textFocus.requestFocus();
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.keyF);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyM);
      expect(state.fullscreenToggles, 1);
      expect(state.volume, closeTo(0.55, 0.001));

      state.buttonFocus.requestFocus();
      await tester.pump();
      final context = tester.element(find.byType(PlayerInteractionSurface));
      unawaited(
        showDialog<void>(
          context: context,
          builder: (_) => const AlertDialog(content: Text('Overlay')),
        ),
      );
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.keyF);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyM);
      await tester.sendEventToBinding(
        PointerScrollEvent(
          position: area.center,
          scrollDelta: const Offset(0, -120),
        ),
      );
      expect(state.fullscreenToggles, 1);
      expect(state.volume, closeTo(0.55, 0.001));
      Navigator.of(context, rootNavigator: true).pop();
      await tester.pumpAndSettle();

      // Android ignores Windows F/M/wheel.
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      state.buttonFocus.requestFocus();
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.keyF);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyM);
      await tester.sendEventToBinding(
        PointerScrollEvent(
          position: area.center,
          scrollDelta: const Offset(0, -120),
        ),
      );
      expect(state.fullscreenToggles, 1);
      expect(state.volume, closeTo(0.55, 0.001));
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpWidget(const SizedBox());
      debugDefaultTargetPlatformOverride = null;
    },
  );
}
