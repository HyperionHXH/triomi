import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Actual media output volume, separate from the desktop app-gain preference.
class MediaVolumeState {
  const MediaVolumeState({this.volume, this.canSet = false, this.error});

  factory MediaVolumeState.fromMap(Map<Object?, Object?> args) {
    final raw = args['mediaVolume'];
    final value = raw is num && raw.isFinite
        ? raw.toDouble().clamp(0.0, 1.0)
        : null;
    return MediaVolumeState(
      volume: value,
      canSet: value != null && args['mediaVolumeCanSet'] == true,
      error: args['mediaVolumeError'] as String?,
    );
  }

  final double? volume;
  final bool canSet;
  final String? error;

  String? get status => switch (error) {
    'media_volume_fixed' => '此设备使用固定音量',
    'media_volume_permission_denied' => '系统不允许调节媒体音量',
    'media_volume_not_applied' => '系统未应用请求音量，已显示实际音量',
    _ => error != null || volume == null || !canSet ? '设备音量暂不可用' : null,
  };
}

/// State emitted by a native video platform view.
class NativeVideoState {
  const NativeVideoState({
    required this.position,
    required this.duration,
    required this.bufferedPosition,
    required this.playing,
    this.videoHeight,
    this.mediaVolume,
    this.autoPip,
  });

  final Duration position;
  final Duration duration;
  final Duration bufferedPosition;
  final bool playing;
  final int? videoHeight;
  final MediaVolumeState? mediaVolume;

  /// Actual inline PiP policy; false without a controller, null on older hosts.
  final bool? autoPip;
}

/// Common Dart seam for native video implementations.
///
/// Android keeps its existing channel contract; iOS uses AVPlayer through
/// `triomi/ios-video/<viewId>`.
abstract class VideoPlatformController {
  Widget buildView();
  bool get playWhenReady;
  Future<void> setUrl(
    String url, {
    Map<String, String> headers,
    String? mimeType,
    bool omitCookies,
    Duration startPosition,
    bool play,
    String title,
  });
  Future<void> play();
  Future<void> pause();
  Future<void> seek(Duration position);
  Future<void> setRate(double rate);
  Future<MediaVolumeState?> setMediaVolume(double volume);
  Future<void> setAspectRatio(double? ratio);
  Future<void> setBackgroundAudio(bool enabled);
  Future<List<Map<Object?, Object?>>> subtitleTracks();
  Future<void> selectSubtitle(String? id);
  void dispose();
}

/// iOS AVPlayer platform-view controller.
class IosVideoController implements VideoPlatformController {
  IosVideoController({
    required this.onState,
    required this.onMediaVolume,
    required this.onPrepared,
    required this.onError,
    required this.onCompleted,
    required this.onPip,
    required this.onMediaCommand,
  });

  final void Function(NativeVideoState state) onState;
  final void Function(MediaVolumeState state) onMediaVolume;
  final void Function(NativeVideoState state) onPrepared;
  final void Function(String message) onError;
  final VoidCallback onCompleted;
  final void Function(bool enabled) onPip;
  final Future<void> Function(String command) onMediaCommand;

  MethodChannel? _channel;
  int? _viewId;
  String? _pendingUrl;
  String? _pendingMimeType;
  bool _pendingOmitCookies = false;
  bool _autoPip = true;
  Map<String, String> _pendingHeaders = const <String, String>{};
  Duration _pendingStartPosition = Duration.zero;
  bool _pendingPlay = true;
  @override
  bool get playWhenReady => _pendingPlay;
  String _pendingTitle = 'Triomi';
  bool _disposed = false;
  int _mediaId = 0;

  void attach(int id) {
    if (_disposed) return;
    _channel?.setMethodCallHandler(null);
    _viewId = id;
    final channel = MethodChannel('triomi/ios-video/$id');
    _channel = channel;
    channel.setMethodCallHandler((call) async {
      if (_disposed || _channel != channel) return;
      final args = call.arguments is Map
          ? Map<Object?, Object?>.from(call.arguments as Map)
          : const <Object?, Object?>{};
      if (args['mediaId'] case final int id when id != _mediaId) return;
      switch (call.method) {
        case 'state':
          final state = _stateFrom(args);
          _pendingStartPosition = state.position;
          _pendingPlay = args['playWhenReady'] as bool? ?? _pendingPlay;
          onState(state);
        case 'prepared':
          final preparedState = _stateFrom(args);
          _pendingStartPosition = preparedState.position;
          _pendingPlay = args['playWhenReady'] as bool? ?? _pendingPlay;
          onPrepared(preparedState);
        case 'completed':
          _pendingPlay = false;
          onState(_stateFrom(args));
          onCompleted();
        case 'pip':
          onPip(args['enabled'] == true);
        case 'error':
          final message = args['message']?.toString().trim();
          onError(message == null || message.isEmpty ? '原生播放器发生错误' : message);
        case 'mediaCommand':
          if (args['mediaId'] == _mediaId && args['command'] is String) {
            await onMediaCommand(args['command'] as String);
          }
      }
    });
    unawaited(_readMediaVolume(channel));
    final url = _pendingUrl;
    if (url != null) {
      unawaited(
        setUrl(
          url,
          headers: _pendingHeaders,
          mimeType: _pendingMimeType,
          omitCookies: _pendingOmitCookies,
          startPosition: _pendingStartPosition,
          play: _pendingPlay,
          title: _pendingTitle,
        ).catchError((Object error) => onError('打开视频失败：$error')),
      );
    }
  }

  Future<void> _readMediaVolume(MethodChannel channel) async {
    try {
      final raw = await channel.invokeMapMethod<Object?, Object?>(
        'getMediaVolume',
      );
      if (_disposed || _channel != channel) return;
      onMediaVolume(MediaVolumeState.fromMap(raw ?? const {}));
    } on PlatformException {
      if (!_disposed && _channel == channel) {
        onMediaVolume(const MediaVolumeState());
      }
    } on MissingPluginException {
      if (!_disposed && _channel == channel) {
        onMediaVolume(const MediaVolumeState());
      }
    }
  }

  NativeVideoState _stateFrom(Map<Object?, Object?> args) {
    int number(String key) => (args[key] as num?)?.toInt() ?? 0;
    return NativeVideoState(
      position: Duration(milliseconds: number('positionMs')),
      duration: Duration(milliseconds: number('durationMs')),
      bufferedPosition: Duration(milliseconds: number('bufferedPositionMs')),
      playing: args['playing'] == true,
      videoHeight: number('videoHeight'),
      mediaVolume: args.containsKey('mediaVolume')
          ? MediaVolumeState.fromMap(args)
          : null,
      autoPip: args['autoPip'] as bool?,
    );
  }

  @override
  Future<void> setUrl(
    String url, {
    Map<String, String> headers = const <String, String>{},
    String? mimeType,
    bool omitCookies = false,
    Duration startPosition = Duration.zero,
    bool play = true,
    String title = 'Triomi',
  }) async {
    if (_disposed) return;
    _mediaId++;
    _pendingUrl = url;
    _pendingHeaders = headers;
    _pendingMimeType = mimeType;
    _pendingOmitCookies = omitCookies;
    _pendingStartPosition = startPosition;
    _pendingPlay = play;
    _pendingTitle = title;
    final channel = _channel;
    if (channel == null) return;
    await channel.invokeMethod<void>('open', <String, Object?>{
      'url': url,
      'headers': headers,
      'mimeType': ?mimeType,
      'omitCookies': omitCookies,
      'autoPip': _autoPip,
      'startMs': startPosition.inMilliseconds,
      'play': play,
      'title': title,
      'mediaId': _mediaId,
    });
  }

  @override
  Future<void> play() {
    _pendingPlay = true;
    return _invoke('play');
  }

  @override
  Future<void> pause() {
    _pendingPlay = false;
    return _invoke('pause');
  }

  @override
  Future<void> seek(Duration position) =>
      _invoke('seek', <String, Object?>{'positionMs': position.inMilliseconds});

  @override
  Future<void> setRate(double rate) =>
      _invoke('setRate', <String, Object?>{'rate': rate});

  @override
  Future<MediaVolumeState?> setMediaVolume(double volume) async {
    final channel = _channel;
    if (_disposed || channel == null) return null;
    final raw = await channel.invokeMapMethod<Object?, Object?>(
      'setMediaVolume',
      {'volume': volume},
    );
    if (_disposed || _channel != channel) return null;
    return MediaVolumeState.fromMap(raw ?? const {});
  }

  @override
  Future<void> setAspectRatio(double? ratio) =>
      _invoke('setAspectRatio', <String, Object?>{'ratio': ratio});

  @override
  Future<void> setBackgroundAudio(bool enabled) =>
      _invoke('setBackgroundAudio', <String, Object?>{'enabled': enabled});

  /// Only controls automatic inline PiP; manual PiP and audio stay independent.
  Future<void> setAutoPip(bool enabled) async {
    _autoPip = enabled;
    await _invoke('setAutoPip', <String, Object?>{'enabled': enabled});
  }

  @override
  Future<List<Map<Object?, Object?>>> subtitleTracks() async {
    final raw =
        await _channel?.invokeListMethod<Object?>('subtitleTracks') ??
        const <Object?>[];
    return <Map<Object?, Object?>>[
      for (final row in raw)
        if (row is Map) Map<Object?, Object?>.from(row),
    ];
  }

  @override
  Future<void> selectSubtitle(String? id) =>
      _invoke('selectSubtitle', <String, Object?>{'id': id});

  Future<void> updateSystemMedia({
    required bool enabled,
    required String title,
    required String artist,
    required bool canNext,
    required bool canPrevious,
  }) => _invoke('setSystemMedia', {
    'mediaId': _mediaId,
    'enabled': enabled,
    'title': title,
    'artist': artist,
    'canNext': canNext,
    'canPrevious': canPrevious,
  });

  Future<bool> enterPip() async {
    final result = await _channel?.invokeMethod<bool>('enterPip');
    return result == true;
  }

  Future<void> _invoke(String method, [Map<String, Object?>? args]) async {
    final channel = _channel;
    if (_disposed || channel == null) return;
    await channel.invokeMethod<void>(method, args);
  }

  @override
  Widget buildView() => IosVideoView(controller: this);

  void detach(int id) {
    if (_viewId != id) return;
    _channel?.setMethodCallHandler(null);
    _channel = null;
    _viewId = null;
  }

  @override
  void dispose() {
    _disposed = true;
    final channel = _channel;
    if (channel != null) {
      unawaited(channel.invokeMethod<void>('dispose'));
      channel.setMethodCallHandler(null);
    }
    _channel = null;
  }
}

class IosVideoView extends StatefulWidget {
  const IosVideoView({required this.controller, super.key});

  final IosVideoController controller;

  @override
  State<IosVideoView> createState() => _IosVideoViewState();
}

class _IosVideoViewState extends State<IosVideoView> {
  int? _viewId;

  @override
  void dispose() {
    final id = _viewId;
    if (id != null) widget.controller.detach(id);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => UiKitView(
    viewType: 'triomi/ios-video',
    onPlatformViewCreated: (id) {
      _viewId = id;
      widget.controller.attach(id);
    },
    layoutDirection: TextDirection.ltr,
    creationParams: const <String, Object?>{},
    creationParamsCodec: const StandardMessageCodec(),
  );
}

/// Exposed for tests and platform adapters that need to identify iOS.
bool get isIosVideoPlatform =>
    !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;
