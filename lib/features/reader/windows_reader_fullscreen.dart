import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../core/platform/platform_channel.dart';

/// Coordinates native Windows borderless fullscreen for desktop readers by
/// reusing [PlatformChannel.setWindowFullscreen] without duplicating player
/// orientation/system-UI state.
class WindowsReaderFullscreen {
  WindowsReaderFullscreen({required this.onChanged, this.onError});

  final VoidCallback onChanged;
  final VoidCallback? onError;

  bool _fullscreen = false;
  bool _busy = false;
  bool _disposed = false;

  bool get isSupported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.windows;

  bool get isFullscreen => _fullscreen;

  bool get isBusy => _busy;

  Future<bool> toggle() => setFullscreen(!_fullscreen);

  Future<bool> setFullscreen(bool value) async {
    if (_disposed || !isSupported || _busy || value == _fullscreen) {
      return _fullscreen;
    }
    _busy = true;
    try {
      await platformChannel.setWindowFullscreen(value);
      if (_disposed) {
        if (value) {
          unawaited(
            platformChannel.setWindowFullscreen(false).catchError((
              Object error,
            ) {
              debugPrint('Windows fullscreen restore failed: $error');
            }),
          );
        }
        return false;
      }
      _fullscreen = value;
      onChanged();
      return _fullscreen;
    } catch (error) {
      if (!_disposed) {
        onError?.call();
      } else {
        debugPrint('Windows fullscreen restore failed: $error');
      }
      return _fullscreen;
    } finally {
      _busy = false;
    }
  }

  /// Restores windowed mode before leaving a reader route. Only invokes the
  /// channel on Windows when fullscreen was entered or is in flight.
  Future<void> restore() async {
    if (!isSupported || (!_fullscreen && !_busy)) return;
    _fullscreen = false;
    try {
      await platformChannel.setWindowFullscreen(false);
    } catch (error) {
      debugPrint('Windows fullscreen restore failed: $error');
    }
  }

  void dispose() {
    final shouldRestore = isSupported && (_fullscreen || _busy);
    _disposed = true;
    _fullscreen = false;
    if (shouldRestore) {
      unawaited(
        platformChannel.setWindowFullscreen(false).catchError((Object error) {
          debugPrint('Windows fullscreen restore failed: $error');
        }),
      );
    }
  }
}
