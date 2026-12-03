import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:triomi/features/reader/windows_reader_fullscreen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('triomi/platform');

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
    debugDefaultTargetPlatformOverride = null;
  });

  test('non-Windows platforms are no-ops and never invoke channel', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    final calls = <Object?>[];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          calls.add(call.arguments);
          return true;
        });

    var changes = 0;
    final controller = WindowsReaderFullscreen(onChanged: () => changes++);
    expect(controller.isSupported, isFalse);
    expect(await controller.toggle(), isFalse);
    await controller.restore();
    controller.dispose();
    expect(calls, isEmpty);
    expect(changes, 0);
  });

  test(
    'Windows failure reports error without flipping fullscreen state',
    () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.windows;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (_) async => false);

      var errors = 0;
      var changes = 0;
      final controller = WindowsReaderFullscreen(
        onChanged: () => changes++,
        onError: () => errors++,
      );
      expect(await controller.setFullscreen(true), isFalse);
      expect(controller.isFullscreen, isFalse);
      expect(changes, 0);
      expect(errors, 1);
      controller.dispose();
    },
  );

  test('disposing while entering fullscreen restores windowed mode', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    final calls = <bool>[];
    final firstEnter = Completer<bool>();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          final enabled = (call.arguments as Map)['enabled'] as bool;
          calls.add(enabled);
          if (enabled && !firstEnter.isCompleted) {
            return firstEnter.future;
          }
          return enabled;
        });

    final controller = WindowsReaderFullscreen(onChanged: () {});
    final pending = controller.setFullscreen(true);
    await Future<void>.delayed(Duration.zero);
    expect(calls, [true]);

    controller.dispose();
    firstEnter.complete(true);
    await pending;
    await Future<void>.delayed(Duration.zero);
    expect(calls, [true, false, false]);
  });
}
