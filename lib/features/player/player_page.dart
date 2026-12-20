import 'dart:async';
import 'dart:math' show min;

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:media_kit/media_kit.dart';
import 'package:media_kit_video/media_kit_video.dart';

import '../../core/db/app_database.dart' show DownloadRow;
import '../../core/models/chapter.dart';
import '../../core/models/media_item.dart';
import '../../core/models/media_type.dart';
import '../../core/models/source_descriptor.dart';
import '../../core/models/source_exception.dart';
import '../../core/models/video_resolve_cancellation.dart';
import '../../core/platform/platform_channel.dart';
import '../../core/router/app_router.dart';
import '../../core/source/hls_manifest_client.dart';
import '../../core/source/hls_playlist.dart';
import '../../core/source/http_client.dart';
import '../../core/source/source_api.dart';
import '../../core/source/source_providers.dart';
import '../../core/source/source_registry.dart';
import '../../core/storage/preferences.dart';
import '../../core/storage/storage_paths.dart';
import '../anime/local_video_library.dart';
import '../detail/anime_source_sheet.dart';
import '../detail/chapter_download_picker.dart';
import '../diagnostics/failure_diagnostic.dart';
import '../downloads/data/download_providers.dart';
import '../library/data/anime_identity_repository.dart';
import '../library/data/library_providers.dart';
import '../library/data/library_repository.dart';
import '../tracking/data/tracking_providers.dart';
import 'danmaku_settings_page.dart';
import 'danmaku_sources_panel.dart';
import 'data/anime_playback_catalog.dart';
import 'data/danmaku_density.dart';
import 'data/danmaku_overlay.dart';
import 'data/danmaku_session.dart';
import 'data/danmaku_settings.dart';
import 'data/desktop_playback_session.dart';
import 'data/episode_handoff.dart';
import 'data/hybrid_danmaku_client.dart';
import 'data/hybrid_danmaku_models.dart';
import 'data/playback_buffer_policy.dart';
import 'data/player_settings.dart';
import 'data/windows_system_media.dart';
import 'episode_comments_panel.dart';
import 'episode_selector.dart';
import 'player_interaction_surface.dart';
import 'player_menu.dart';
import 'windows_video_resolver.dart';

/// Playback input: an existing catalog, or a site work whose catalog is pending.
class PlayerArgs {
  const PlayerArgs({
    required this.item,
    required this.chapters,
    required this.initialIndex,
    this.catalogSource,
    this.offlineOnly = false,
  }) : _needsCatalog = false,
       _subject = null,
       _handoff = null;

  const PlayerArgs.site({required this.item, this._subject})
    : chapters = const [],
      initialIndex = -1,
      catalogSource = null,
      offlineOnly = false,
      _needsCatalog = true,
      _handoff = null;

  PlayerArgs._switchSource(PlayerArgs target, this._handoff)
    : item = target.item,
      chapters = target.chapters,
      initialIndex = target.initialIndex,
      catalogSource = target.catalogSource,
      offlineOnly = target.offlineOnly,
      _needsCatalog = target._needsCatalog,
      _subject = target._subject;

  final MediaItem item;
  final List<Chapter> chapters;
  final int initialIndex;
  final SourceEntry? catalogSource;
  final bool offlineOnly;
  final bool _needsCatalog;
  final MediaItem? _subject;
  final EpisodeHandoff? _handoff;
}

/// 番剧播放器：media_kit（libmpv）内核 + 自绘弹幕层。
class PlayerPage extends ConsumerStatefulWidget {
  const PlayerPage({super.key, required this.args});

  final PlayerArgs args;

  @override
  ConsumerState<PlayerPage> createState() => _PlayerPageState();
}

class _PlayerPageState extends ConsumerState<PlayerPage>
    with WidgetsBindingObserver, SingleTickerProviderStateMixin {
  late final Player _player;
  VideoController? _videoController;
  late final _NativeAndroidVideoController _nativeVideoController;

  bool get _useNativeAndroidVideo =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  /// initState 里从 ref 取出保存；dispose 里写最后一次进度时用。
  LibraryRepository? _libraryRepository;

  /// 同上：dispose 里不能用 ref，进度上报器也提前握住。
  ProgressReporter? _trackingReporter;
  AnimeIdentityRepository? _animeIdentity;
  bool _progressSaveFailureShown = false;

  late final Preferences _preferences;
  late final DanmakuController _danmaku;
  late DanmakuSettings _danmakuSettings;
  late final DanmakuSession _danmakuSession;
  ProviderSubscription<AsyncValue<MediaItem>>? _danmakuAssociation;
  ProviderSubscription<HybridDanmakuClient>? _danmakuClient;
  ProviderSubscription<DanmakuSettings>? _danmakuDisplay;
  StreamSubscription<Object?>? _danmakuSources;
  MediaItem? _danmakuSubject;
  String? _danmakuAssociationError;

  StreamSubscription<Duration>? _positionSub;
  StreamSubscription<Duration>? _durationSub;
  StreamSubscription<Duration>? _bufferSub;
  StreamSubscription<bool>? _playingSub;
  Timer? _progressTimer;
  DesktopPlaybackSession? _desktopErrors;
  Future<void>? _desktopErrorReady;
  Timer? _prepareTimer;
  StreamSubscription<bool>? _completedSub;
  late PlayerSettings _settings;
  bool _advancing = false;
  bool _inPip = false;
  double _brightness = .5;
  bool _holdingSpeed = false;
  bool _brightnessReady = false;
  int _brightnessRevision = 0;
  _MediaVolumeState _mediaVolume = const _MediaVolumeState();

  PlayerSettings get _displaySettings => _useNativeAndroidVideo
      ? _settings.copyWith(volume: _mediaVolume.volume ?? 0)
      : _settings;

  late int _chapterIndex;

  int _loadSeq = 0;
  int _resolveSeq = 0;
  final String _resolverOwner = UniqueKey().toString();
  VideoResolveCancellation? _desktopResolve;
  bool _loading = true;
  String? _error;
  FailureDiagnostic? _errorDiagnostic;
  bool _sourceUnavailable = false;
  late PlayerArgs _args = widget.args;
  late SourceEntry? _catalogSource = _args.catalogSource;
  SourceRequestCancellation? _catalogOwner;
  bool _episodeDownloadOpen = false;
  bool _sourcePickerOpen = false;
  bool _awaitingPlaybackStart = true;
  EpisodeHandoff? _pendingEpisodeChoice;
  (EpisodeHandoff, int)? _handoffStart;
  OpenedEpisodeMedia? _openedMedia;

  List<PlaySource> _lines = const <PlaySource>[];
  int _lineIndex = 0;
  SourceRequestCancellation? _qualityProbe;
  PlaySource? _qualityMaster;
  Map<int, HlsVariant> _qualities = const {};
  DownloadRow? _localVideoRow;
  int _qualityHeight = 0;

  bool _chromeVisible = true;
  bool _danmakuOn = true;
  bool _fullscreen = false;
  bool _fullscreenBusy = false;
  bool _episodesOpen = false;
  bool _menuOpen = false;
  bool _menuActionActive = false;
  final _menuController = MenuController();
  bool _scrubbing = false;
  Duration? _scrubOrigin;
  int _scrubRevision = 0;
  Timer? _chromeTimer;
  final _scaffoldKey = GlobalKey<ScaffoldState>();
  late final TabController _contentTabs;
  int _panelSection = 0;
  bool _commentsVisited = false;
  bool _sidePanelLayout = false;

  /// 播放倍速（0.5~3.0）。
  double _speed = 1.0;

  Duration _position = Duration.zero;
  Duration _duration = Duration.zero;
  Duration _bufferedPosition = Duration.zero;
  bool _chapterCompleted = false;
  Duration _resumeStart = Duration.zero;
  bool _playing = false;
  bool _windowsVisible = true;
  bool _routeCurrent = true;
  bool _readyForSetState = false;
  List<DanmakuComment> _loadedDanmakuComments = const [];
  Duration _densityDuration = Duration.zero;
  bool _densityEnabled = false;
  List<double> _danmakuDensity = const [];
  WindowsSystemMediaSession? _windowsSystemMedia;
  bool _windowsMediaStopped = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    FocusManager.instance.addEarlyKeyEventHandler(_onWindowsKey);
    _contentTabs = TabController(length: 2, vsync: this);
    _contentTabs.addListener(() {
      if (_contentTabs.index == _panelSection) return;
      setState(() {
        _panelSection = _contentTabs.index;
        if (_panelSection == 1) _commentsVisited = true;
      });
    });
    _chapterIndex = _args.initialIndex;

    // dispose() 里不能用 ref（Riverpod 3 会在卸载时封禁），
    // 退出播放器时还要写最后一次进度，所以提前把仓储握在手里。
    _libraryRepository = ref.read(libraryRepositoryProvider);
    _animeIdentity = ref.read(animeIdentityRepositoryProvider);
    _preferences = ref.read(preferencesProvider);
    _settings = PlayerSettings.load(_preferences);
    _speed = _settings.speed;
    _trackingReporter = ref.read(progressReporterProvider);
    _danmakuSettings = ref.read(danmakuSettingsProvider);
    _danmaku = DanmakuController(settings: _danmakuSettings);
    _danmakuOn = _danmakuSettings.enabled;
    _danmakuSession = DanmakuSession(
      client: ref.read(hybridDanmakuClientProvider),
      preferences: _preferences,
    );
    _danmakuSession.addListener(_refreshDanmaku);
    _danmakuSession.setEnabled(_danmakuOn);
    _danmakuSources = _preferences.watch(DanmakuSession.selectionKey).listen((
      _,
    ) {
      _danmakuSession.applySources(readDanmakuSources(_preferences));
    });
    _danmakuDisplay = ref.listenManual(danmakuSettingsProvider, (_, settings) {
      if (!mounted) return;
      setState(() {
        _danmakuSettings = settings;
        _danmakuOn = settings.enabled;
        _syncDanmakuDensity();
      });
      _danmaku.applySettings(settings);
      _danmakuSession.setEnabled(settings.enabled);
    });
    _danmakuClient = ref.listenManual(hybridDanmakuClientProvider, (_, client) {
      _danmakuSession.replaceClient(client);
    });
    _danmakuAssociation = ref.listenManual(animeSubjectProvider(_item), (
      _,
      next,
    ) {
      if (_args._needsCatalog &&
          widget.args._subject?.sourceId == 'bangumi-anime') {
        _danmakuSubject = widget.args._subject;
        return;
      }
      _danmakuSubject = next.asData?.value;
      _danmakuAssociationError = next.hasError
          ? 'Bangumi 条目关联读取失败，请重新查找关联'
          : null;
      _configureDanmaku();
    }, fireImmediately: true);

    _nativeVideoController = _NativeAndroidVideoController(
      onState: _onNativeVideoState,
      onMediaVolume: _onMediaVolume,
      onPrepared: (state) {
        _prepareTimer?.cancel();
        _awaitingPlaybackStart = false;
        _handoffStart = null;
        _onNativeVideoState(state);
        unawaited(_applyControls());
        _scheduleChromeHide();
      },
      onError: _onNativeVideoError,
      onCompleted: () => unawaited(_onCompleted()),
      onPip: (enabled) {
        if (enabled) _clearTransientInput();
        if (mounted) setState(() => _inPip = enabled);
      },
    );
    if (!_useNativeAndroidVideo) {
      _player = Player(
        configuration: const PlayerConfiguration(
          bufferSize: playbackForwardBufferBytes,
        ),
      );
      _videoController = VideoController(
        _player,
        configuration: const VideoControllerConfiguration(
          enableHardwareAcceleration: true,
        ),
      );
      if (!kIsWeb && defaultTargetPlatform == TargetPlatform.windows) {
        _windowsSystemMedia = WindowsSystemMediaSession(
          onCommand: _onWindowsSystemMediaCommand,
        );
      }

      _positionSub = _player.stream.position.listen(_onPosition);
      _durationSub = _player.stream.duration.listen((duration) {
        if (!mounted) return;
        setState(() {
          _duration = duration;
          _syncDanmakuDensity();
        });
      });
      _bufferSub = _player.stream.buffer.listen((buffer) {
        if (mounted) setState(() => _bufferedPosition = buffer);
      });
      _playingSub = _player.stream.playing.listen((playing) {
        if (mounted) {
          setState(() => _playing = playing);
          unawaited(_setWindowsKeepAwake(_playing && _windowsVisible));
          if (playing) _windowsMediaStopped = false;
          _updateWindowsSystemMedia();
          _updateDanmakuClock();
          _scheduleChromeHide();
        }
      });
      _completedSub = _player.stream.completed.listen((completed) {
        if (completed) unawaited(_onCompleted());
      });
      _desktopErrors = DesktopPlaybackSession(
        _player,
        onFailure: _onNativeVideoError,
      );
      _desktopErrorReady = _desktopErrors!.initialize();
    }

    _progressTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      unawaited(_persistProgress());
    });

    if (_useNativeAndroidVideo) unawaited(_readBrightness());

    _readyForSetState = true;
    unawaited(_startPlayback());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _routeCurrent = ModalRoute.isCurrentOf(context) ?? true;
  }

  KeyEventResult _onWindowsKey(KeyEvent event) {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.windows) {
      return KeyEventResult.ignored;
    }
    if (event.logicalKey != LogicalKeyboardKey.escape) {
      return KeyEventResult.ignored;
    }
    if (!mounted || !_routeCurrent) return KeyEventResult.ignored;
    if (event is! KeyDownEvent) return KeyEventResult.handled;
    if (_menuOpen) {
      _menuController.close();
      return KeyEventResult.handled;
    }
    if (_episodesOpen) {
      _scaffoldKey.currentState?.closeEndDrawer();
      return KeyEventResult.handled;
    }
    if (_fullscreen) {
      unawaited(_setFullscreen(false));
      return KeyEventResult.handled;
    }
    return KeyEventResult.handled;
  }

  MediaItem get _item => _args.item;
  bool get _localVideo => _item.sourceId == localVideoSourceId;
  List<Chapter> get _chapters => _args.chapters;
  Chapter get _chapter => _chapters[_chapterIndex];
  bool get _validSelection =>
      _item.type == MediaType.anime &&
      _chapterIndex >= 0 &&
      _chapterIndex < _chapters.length &&
      !_chapters[_chapterIndex].locked &&
      _chapters[_chapterIndex].sourceId == _item.sourceId;

  void _onPosition(Duration position) {
    if (_awaitingPlaybackStart || _scrubbing) return;
    if (_localVideoRow != null) _recordLocalHeight(_player.state.videoParams.h);
    _position = position;
    if (_chapterCompleted &&
        _playing &&
        _duration > Duration.zero &&
        position < _duration - const Duration(seconds: 1)) {
      _chapterCompleted = false;
    }
    _danmaku.update(
      position,
      playing: _playing,
      rate: _holdingSpeed ? _settings.holdSpeed : _speed,
    );
    if (mounted) setState(() {});
  }

  void _recordLocalHeight(int? height) {
    final row = _localVideoRow;
    if (row == null || height == null || height <= 0 || height > 16384) return;
    _localVideoRow = null;
    unawaited(
      ref
          .read(downloadRepositoryProvider)
          .recordLocalVideoHeight(row.id, height)
          .catchError((Object error, StackTrace stack) {
            FlutterError.reportError(
              FlutterErrorDetails(
                exception: error,
                stack: stack,
                library: 'offline video metadata',
              ),
            );
          }),
    );
  }

  void _onMediaVolume(_MediaVolumeState state) {
    if (!mounted) return;
    setState(() => _mediaVolume = state);
  }

  void _onNativeVideoState(_NativeVideoState state) {
    final volume = state.mediaVolume;
    if (volume != null) _onMediaVolume(volume);
    if (_awaitingPlaybackStart || _scrubbing) return;
    final playingChanged = _playing != state.playing;
    _position = state.position;
    _duration = state.duration;
    _bufferedPosition = state.bufferedPosition;
    _playing = state.playing;
    _recordLocalHeight(state.videoHeight);
    _syncDanmakuDensity();
    // Notification/Bluetooth replay seeks the native player without using the
    // in-app seek controls. Resume normal progress once replay actually starts.
    if (_chapterCompleted &&
        _playing &&
        _duration > Duration.zero &&
        _position < _duration - const Duration(seconds: 1)) {
      _chapterCompleted = false;
    }
    // Keep the danmaku clock driven by the same position source as the
    // Android native player.  Desktop receives this through media_kit's
    // position stream; the TextureView path reports it over the method
    // channel instead. Without this update, Android danmaku would remain
    // frozen at the position where the stream was initially loaded.
    _danmaku.update(
      state.position,
      playing: state.playing,
      rate: _holdingSpeed ? _settings.holdSpeed : _speed,
    );
    if (mounted) setState(() {});
    if (playingChanged) _scheduleChromeHide();
  }

  String _diagnosticSourceName() {
    if (_localVideo) return '本地番剧';
    final catalogName = _catalogSource?.descriptor.name;
    if (catalogName != null && catalogName.trim().isNotEmpty) {
      return catalogName;
    }
    try {
      final entry = ref
          .read(sourcesProvider)
          .asData
          ?.value
          .entries
          .where((e) => e.descriptor.id == _item.sourceId)
          .firstOrNull;
      if (entry != null) return entry.descriptor.name;
    } catch (_) {}
    try {
      final label = ref.read(librarySourceLabelsProvider)[_item.sourceId];
      if (label != null && label.trim().isNotEmpty) {
        return label.split(' · ').first;
      }
    } catch (_) {}
    return 'unknown';
  }

  Future<void> _copyErrorDiagnostic() async {
    final diagnostic = _errorDiagnostic;
    if (diagnostic == null) return;
    await Clipboard.setData(ClipboardData(text: diagnostic.format()));
    if (mounted) _toast('已复制诊断信息');
  }

  void _onNativeVideoError(String message) {
    if (!mounted) return;
    _prepareTimer?.cancel();
    _clearTransientInput();
    setState(() {
      _loading = false;
      _error = SourceException.sanitizeMessage(message);
      _errorDiagnostic = FailureDiagnostic.fromPlaybackMessage(
        sourceName: _diagnosticSourceName(),
        message: message,
        sourceUnavailable: _sourceUnavailable,
      );
    });
    _updateWindowsSystemMedia();
  }

  // ---------------------------------------------------------------- 加载

  Future<void> _startPlayback() async {
    if (!_args._needsCatalog) return _load();
    if (_catalogOwner != null) return;
    final owner = _catalogOwner = SourceRequestCancellation();
    setState(() {
      _loading = true;
      _error = null;
      _errorDiagnostic = null;
    });
    try {
      final args = await loadAnimePlayback(
        ref,
        _item,
        owner: owner,
        subject: widget.args._subject,
      );
      if (!mounted || !identical(_catalogOwner, owner) || owner.cancelled) {
        return;
      }
      final handoff = widget.args._handoff;
      final matched = handoff?.match(args.chapters);
      setState(() {
        _args = args;
        _catalogSource = args.catalogSource;
        _chapterIndex = handoff == null ? args.initialIndex : matched ?? -1;
        if (handoff != null && matched != null) {
          _handoffStart = (handoff, matched);
        } else if (handoff != null) {
          _pendingEpisodeChoice = handoff;
          _loading = false;
        }
      });
    } catch (error) {
      if (mounted && identical(_catalogOwner, owner)) {
        setState(() {
          _loading = false;
          _error = error is SourceException
              ? error.userMessage
              : SourceException.sanitizeMessage('$error')
                    .replaceFirst('Bad state: ', '');
          _errorDiagnostic = FailureDiagnostic.fromError(
            phase: DiagnosticPhase.playerCatalog,
            sourceName: _diagnosticSourceName(),
            error: error,
            sourceUnavailable: _sourceUnavailable,
          );
        });
      }
      return;
    } finally {
      _catalogOwner = null;
    }
    if (_pendingEpisodeChoice == null) await _load();
  }

  Future<void> _load() async {
    _openedMedia = null;
    final handoff = _handoffStart?.$2 == _chapterIndex
        ? _handoffStart?.$1
        : null;
    if (handoff == null) _handoffStart = null;
    _clearTransientInput();
    _windowsSystemMedia?.replace();
    _windowsMediaStopped = false;
    _configureDanmaku(force: true);
    if (!_validSelection) {
      setState(() {
        _loading = false;
        _error = '尚未选择有效的本站剧集，请返回选择播放来源和剧集';
        _errorDiagnostic = FailureDiagnostic(
          phase: DiagnosticPhase.playerPlayback,
          sourceName: _diagnosticSourceName(),
          category: FailureDiagnosticCategory.notFound,
          retryability: DiagnosticRetryability.nonRetryable,
        );
      });
      return;
    }
    if (!_localVideo) {
      final recordedItem = _item;
      final recordedChapter = _chapter;
      final recordedChapters = _chapters;
      unawaited(
        Future<void>.microtask(() {
          if (!mounted) return;
          ref
              .read(recentDanmakuEpisodeProvider.notifier)
              .record(
                RecentDanmakuEpisode(
                  item: recordedItem,
                  chapter: recordedChapter,
                  chapters: recordedChapters,
                ),
              );
        }),
      );
    }
    final seq = ++_loadSeq;
    ++_resolveSeq;
    _desktopResolve?.cancel('已切换剧集或重新加载');
    _clearQualities();
    _localVideoRow = null;
    _desktopErrors?.reset();
    final chapter = _chapter;
    _awaitingPlaybackStart = true;
    setState(() {
      _loading = true;
      _error = null;
      _errorDiagnostic = null;
      _sourceUnavailable = false;
      _lines = const <PlaySource>[];
      _lineIndex = 0;
    });

    try {
      if (_useNativeAndroidVideo) {
        await _nativeVideoController.pause();
      } else {
        await _player.pause();
      }
      if (!mounted || seq != _loadSeq) return;
      final savedSeconds = await _libraryRepository?.chapterPositionOf(
        _item.sourceId,
        _item.remoteId,
        chapter.remoteId,
      );
      if (!mounted || seq != _loadSeq) return;
      final startPosition =
          savedSeconds != null && savedSeconds.isFinite && savedSeconds > 0
          ? Duration(milliseconds: (savedSeconds * 1000).round())
          : Duration.zero;
      if (_localVideo) {
        final line = chapter.content?.playSources.singleOrNull;
        if (line == null || !isLocalVideoUri(line.url)) {
          throw StateError('视频已移动，请重新选择文件夹');
        }
        await _openLine(line.url, startPosition: startPosition);
        if (mounted && seq == _loadSeq) {
          setState(() {
            _loading = false;
            _chromeVisible = true;
          });
          _scheduleChromeHide();
        }
        return;
      }
      // 离线优先：已下载到本地就直接播文件，不依赖来源与网络。
      final localPath = await ref
          .read(downloadRepositoryProvider)
          .localVideoPath(_item.sourceId, _item.remoteId, chapter.remoteId);
      if (!mounted || seq != _loadSeq) return;
      if (localPath != null) {
        final row = await ref
            .read(downloadRepositoryProvider)
            .findRow(
              sourceId: _item.sourceId,
              remoteId: _item.remoteId,
              chapterRemoteId: chapter.remoteId,
            );
        if (!mounted || seq != _loadSeq) return;
        if (row != null &&
            row.status == 'done' &&
            row.videoHeight == null &&
            row.path == localPath) {
          _localVideoRow = row;
        }
        _lines = const <PlaySource>[];
        await _openLine(
          Uri.file(storagePathIdentity(localPath)).toString(),
          startPosition: startPosition,
        );
        if (mounted && seq == _loadSeq) {
          if (!_useNativeAndroidVideo) {
            _recordLocalHeight(_player.state.videoParams.h);
          }
          setState(() {
            _loading = false;
            _chromeVisible = true;
          });
          _scheduleChromeHide();
        }
        return;
      }
      if (_args.offlineOnly) {
        throw StateError('本地视频已移除');
      }

      final snapshot = await ref.read(sourcesProvider.future);
      final entry = snapshot.enabledEntries
          .where(
            (candidate) =>
                candidate.descriptor.id == _item.sourceId &&
                candidate.descriptor.type == MediaType.anime &&
                candidate.supports(SourceCapability.content),
          )
          .firstOrNull;
      if (!mounted || seq != _loadSeq) return;
      final catalog = _catalogSource;
      if (entry == null ||
          (catalog != null && !matchesPlaybackSource(entry, catalog))) {
        _sourceUnavailable = true;
        throw SourceException(
          sourceId: _item.sourceId,
          type: SourceErrorType.permission,
          message: '播放来源已停用、移除或更新，请更换来源',
        );
      }
      final provider = entry.source;
      if (provider is! ContentProvider) {
        throw SourceException(
          sourceId: _item.sourceId,
          type: SourceErrorType.parse,
          message: '来源没有提供正文能力，无法取播放地址',
        );
      }

      _catalogSource ??= entry;
      final content = await provider.content(chapter);
      if (!mounted || seq != _loadSeq) return;
      if (content.playSources.isEmpty) {
        throw SourceException(
          sourceId: _item.sourceId,
          type: SourceErrorType.parse,
          message: '这一集没有解析到播放地址：请检查规则的 content.playSources',
        );
      }

      _lines = content.playSources;
      await _openLine(
        _lines.first.url,
        line: _lines.first,
        startPosition: startPosition,
        handoff: handoff,
      );

      if (mounted && seq == _loadSeq) {
        setState(() {
          _loading = false;
          _chromeVisible = true;
        });
        _scheduleChromeHide();
      }
    } on SourceException catch (error) {
      if (mounted && seq == _loadSeq) {
        setState(() {
          _loading = false;
          _error = SourceRegistry.describeError(error, _item.sourceId);
          _errorDiagnostic = FailureDiagnostic.fromError(
            phase: _lines.isEmpty
                ? DiagnosticPhase.playerResolve
                : DiagnosticPhase.playerPlayback,
            sourceName: _diagnosticSourceName(),
            error: error,
            sourceUnavailable: _sourceUnavailable,
          );
        });
      }
    } catch (error) {
      if (mounted && seq == _loadSeq) {
        setState(() {
          _loading = false;
          _error = SourceException.sanitizeMessage(
            error is PlatformException
                ? (error.message ?? '播放暂不可用，请重试或更换播放来源')
                : '$error'.replaceFirst('Bad state: ', ''),
          );
          _errorDiagnostic = FailureDiagnostic.fromError(
            phase: _lines.isEmpty
                ? DiagnosticPhase.playerResolve
                : DiagnosticPhase.playerPlayback,
            sourceName: _diagnosticSourceName(),
            error: error,
            sourceUnavailable: _sourceUnavailable,
          );
        });
      }
    } finally {
      if (mounted && seq == _loadSeq) _updateWindowsSystemMedia();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Losing focus is not minimizing: Windows may keep playing background audio.
    _windowsVisible =
        state == AppLifecycleState.resumed ||
        state == AppLifecycleState.inactive;
    unawaited(_setWindowsKeepAwake(_playing && _windowsVisible));
    _updateWindowsSystemMedia();
    if (state != AppLifecycleState.resumed) {
      if (mounted) setState(_clearTransientInput);
      unawaited(_persistProgress());
    } else if (_useNativeAndroidVideo) {
      unawaited(_readBrightness());
    }
  }

  Future<void> _setWindowsKeepAwake(bool enabled) async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.windows) return;
    try {
      await const MethodChannel('triomi/platform').invokeMethod<bool>(
        'keepScreenOn',
        {'enabled': enabled, 'owner': 'player:$_resolverOwner'},
      );
    } on PlatformException catch (error) {
      debugPrint('Windows player keep-awake failed: ${error.message}');
    } on MissingPluginException {
      // Older desktop hosts do not implement keep-awake.
    }
  }

  void _updateWindowsSystemMedia() {
    final session = _windowsSystemMedia;
    if (session == null) return;
    final ready =
        mounted &&
        _validSelection &&
        !_loading &&
        !_awaitingPlaybackStart &&
        _error == null &&
        (_windowsVisible || _settings.backgroundAudio);
    unawaited(
      session.update(
        enabled: ready,
        state: _playing
            ? 'playing'
            : (_windowsMediaStopped || _chapterCompleted
                  ? 'stopped'
                  : 'paused'),
        title: _validSelection ? '${_item.title} · ${_chapter.title}' : '',
        artist: _item.title,
        canNext:
            ready && adjacentEpisodeIndex(_chapters, _chapterIndex, 1) != null,
        canPrevious:
            ready && adjacentEpisodeIndex(_chapters, _chapterIndex, -1) != null,
      ),
    );
  }

  Future<void> _onWindowsSystemMediaCommand(String command) async {
    if (!mounted ||
        !_validSelection ||
        _loading ||
        _awaitingPlaybackStart ||
        _error != null ||
        (!_windowsVisible && !_settings.backgroundAudio)) {
      return;
    }
    switch (command) {
      case 'play':
        await _setPlayback(true);
      case 'pause':
        await _setPlayback(false);
      case 'stop':
        await _stopPlayback();
      case 'next':
        await _switchChapter(1);
      case 'previous':
        await _switchChapter(-1);
    }
  }

  @override
  void didChangeMetrics() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _usesSidePanel || !_episodesOpen) return;
      _scaffoldKey.currentState?.closeEndDrawer();
      setState(() => _episodesOpen = false);
    });
  }

  Future<void> _onCompleted() async {
    if (!_validSelection ||
        _loading ||
        _error != null ||
        _awaitingPlaybackStart ||
        _advancing) {
      return;
    }
    _advancing = true;
    final generation = _loadSeq;
    try {
      // Older builds stored EOF as the resume anchor. Replaying such a chapter
      // must restart it rather than immediately interpreting EOF as a new watch.
      if (_duration > Duration.zero &&
          _resumeStart > Duration.zero &&
          _resumeStart >= _duration - const Duration(seconds: 1)) {
        _resumeStart = Duration.zero;
        await _seekTo(Duration.zero);
        if (!mounted || generation != _loadSeq) return;
        if (_useNativeAndroidVideo) {
          await _nativeVideoController.play();
        } else {
          await _player.play();
        }
        return;
      }
      _chapterCompleted = true;
      if (_duration > Duration.zero) _position = _duration;
      _updateWindowsSystemMedia();
      await _persistProgress();
      if (!mounted || generation != _loadSeq || !_settings.autoNext) return;
      final target = adjacentEpisodeIndex(_chapters, _chapterIndex, 1);
      if (target == null) return;
      setState(() => _chapterIndex = target);
      await _load();
    } finally {
      _advancing = false;
    }
  }

  Future<void> _applyControls() async {
    if (!mounted) return;
    _updateDanmakuClock();
    _updateWindowsSystemMedia();
    if (_useNativeAndroidVideo) {
      await _nativeVideoController.setRate(_speed);
      await _nativeVideoController.setAspectRatio(_settings.aspectRatio.ratio);
      await _nativeVideoController.setBackgroundAudio(
        _settings.backgroundAudio,
      );
      if (!mounted) return;
      await const MethodChannel('triomi/platform')
          .invokeMethod<void>('videoPolicy', {
            'owner': _resolverOwner,
            'active': true,
            'pip': _settings.autoPip,
            'backgroundAudio': _settings.backgroundAudio,
          });
    } else {
      await _player.setRate(_speed);
      if (!mounted) return;
      await _player.setVolume(_settings.volume * 100);
    }
  }

  Future<void> _openLine(
    String url, {
    PlaySource? line,
    Duration startPosition = Duration.zero,
    bool play = true,
    bool qualitySwitch = false,
    EpisodeHandoff? handoff,
  }) async {
    _openedMedia = null;
    _clearTransientInput();
    if (!qualitySwitch) _clearQualities();
    _windowsSystemMedia?.replace();
    _windowsMediaStopped = false;
    _prepareTimer?.cancel();
    _desktopErrors?.reset();
    _awaitingPlaybackStart = true;
    final seq = ++_resolveSeq;
    _desktopResolve?.cancel('已切换播放线路');
    _desktopResolve = null;
    var headers = line?.headers ?? const <String, String>{};
    String? mimeType = line?.mimeType;
    if (line?.webPage == true) {
      if (!kIsWeb && defaultTargetPlatform == TargetPlatform.windows) {
        final owner = _desktopResolve = VideoResolveCancellation();
        late final ResolvedDesktopVideo result;
        try {
          final registry = await ref.read(sourcesProvider.future);
          final selectedSource = registry.enabledEntries
              .where((entry) => entry.descriptor.id == _item.sourceId)
              .firstOrNull;
          if (selectedSource == null ||
              selectedSource.descriptor.baseUrl == null) {
            throw StateError('播放来源已不可用或缺少明确站点身份');
          }
          if (!mounted || seq != _resolveSeq) return;
          result = await resolveWindowsVideo(
            context,
            line!,
            sourceId: selectedSource.descriptor.id,
            sourceUrl: selectedSource.descriptor.baseUrl!,
            cancellation: owner,
          );
        } finally {
          if (identical(_desktopResolve, owner)) _desktopResolve = null;
          owner.dispose();
        }
        if (!mounted || seq != _resolveSeq) return;
        url = result.url;
        headers = result.headers;
        mimeType = result.mimeType;
      } else if (!_useNativeAndroidVideo) {
        throw StateError('此来源的网页播放解析目前支持 Android，请选择直链来源');
      } else {
        final result = await const MethodChannel('triomi/platform')
            .invokeMapMethod<String, Object?>('resolveVideo', {
              'url': url,
              'requestId': _resolverOwner,
              'headers': headers,
              'unavailableVideoUrls': line!.unavailableVideoUrls,
              'useLegacyParser': line.useLegacyParser,
            });
        if (!mounted || seq != _resolveSeq) return;
        final resolved = result?['url']?.toString();
        if (resolved == null || resolved.isEmpty) {
          throw StateError('播放页未解析到视频地址');
        }
        url = resolved;
        if (result?['mimeType'] == 'application/vnd.apple.mpegurl') {
          mimeType = 'application/vnd.apple.mpegurl';
        }
        final rawHeaders = result?['headers'];
        headers = {
          if (rawHeaders is Map)
            for (final e in rawHeaders.entries)
              e.key.toString(): e.value.toString(),
        };
      }
    }
    if (!mounted || seq != _resolveSeq) return;
    final mediaUri = Uri.tryParse(url);
    if (mediaUri == null ||
        !const {'https', 'http', 'file', 'content'}.contains(mediaUri.scheme) ||
        ((mediaUri.scheme == 'http' || mediaUri.scheme == 'https') &&
            mediaUri.host.isEmpty)) {
      throw StateError('播放来源没有返回有效的视频地址，请更换来源或剧集');
    }
    final hls = isHlsUri(mediaUri) || isHlsMime(mimeType);
    if (hls) mimeType = 'application/vnd.apple.mpegurl';
    if (!qualitySwitch &&
        (mediaUri.scheme == 'http' || mediaUri.scheme == 'https') &&
        mediaUri.userInfo.isEmpty &&
        hls) {
      final master = PlaySource(
        name: line?.name ?? '',
        url: url,
        headers: headers,
        mimeType: 'application/vnd.apple.mpegurl',
      );
      unawaited(_probeQualities(master, mediaUri, seq));
    }
    final opened = hls ? null : (uri: mediaUri, headers: headers);
    final crossSourcePosition = opened == null
        ? Duration.zero
        : handoff?.resumeAt(opened) ?? Duration.zero;
    final initialPosition = crossSourcePosition > Duration.zero
        ? crossSourcePosition
        : startPosition;
    _openedMedia = opened;
    _position = initialPosition;
    _chapterCompleted = false;
    _resumeStart = initialPosition;
    _duration = Duration.zero;
    _bufferedPosition = initialPosition;
    _syncDanmakuDensity();
    _danmaku.seek(initialPosition);
    if (_useNativeAndroidVideo) {
      _prepareTimer?.cancel();
      _prepareTimer = Timer(const Duration(seconds: 30), () {
        if (mounted && seq == _resolveSeq && _awaitingPlaybackStart) {
          _onNativeVideoError('视频准备超时，请重试或更换播放来源');
        }
      });
      await _nativeVideoController.setUrl(
        url,
        headers: headers,
        mimeType: mimeType,
        startPosition: initialPosition,
        play: play,
        title: '${_item.title} · ${_chapter.title}',
      );
    } else {
      await _desktopErrorReady;
      await applyDesktopPlaybackBufferPolicy(_player.platform as NativePlayer);
      if (!mounted || seq != _resolveSeq) return;
      await _desktopErrors!.open(
        Media(url, httpHeaders: headers, start: initialPosition),
        mimeType: mimeType,
        play: play,
      );
      if (!mounted || seq != _resolveSeq) return;
      _awaitingPlaybackStart = false;
      _handoffStart = null;
    }
    await _applyControls();
  }

  void _clearQualities() {
    _qualityProbe?.cancel();
    _qualityProbe = null;
    _qualityMaster = null;
    _qualities = const {};
    _qualityHeight = 0;
  }

  Future<void> _probeQualities(PlaySource master, Uri uri, int seq) async {
    final owner = _qualityProbe = SourceRequestCancellation();
    try {
      final playlist =
          await fetchHlsManifest(
            http: ref.read(sourceHttpClientProvider),
            sourceId: _item.sourceId,
            uri: uri,
            cancellation: owner,
            headersFor: (target) async =>
                mediaHeadersForOrigin(master.headers, uri, target),
          ).timeout(
            const Duration(seconds: 5),
            onTimeout: () {
              owner.cancel();
              throw TimeoutException('读取画质超时');
            },
          );
      if (!mounted || seq != _resolveSeq || owner.cancelled) return;
      final variants = playlist.independentVideoVariants;
      if (variants.length < 2) return;
      setState(() {
        _qualityMaster = master;
        _qualities = variants;
      });
    } on SourceException {
      // Stream playback remains independent of optional manifest discovery.
    } on FormatException {
      // The decoder may accept playlists that are outside our offline parser.
    } on TimeoutException {
      // Never block playback while discovering optional quality choices.
    } finally {
      if (identical(_qualityProbe, owner)) _qualityProbe = null;
    }
  }

  void _configureDanmaku({bool force = false}) {
    if (!_validSelection || _localVideo) return;
    final subject = _danmakuSubject;
    final id =
        subject?.sourceId == 'bangumi-anime' &&
            subject?.type == MediaType.anime &&
            (int.tryParse(subject?.remoteId ?? '') ?? 0) > 0
        ? subject!.remoteId
        : null;
    final unique = DanmakuSession.canMatchAutomatically(_chapter, _chapters);
    _danmakuSession.configure(
      item: _item,
      chapter: _chapter,
      canonicalSubjectId: id,
      allowAutomatic: unique,
      error: _danmakuAssociationError,
      force: force,
    );
  }

  void _updateDanmakuClock() => _danmaku.update(
    _position,
    playing: _playing,
    rate: _holdingSpeed ? _settings.holdSpeed : _speed,
  );

  Duration get _effectiveDuration =>
      _duration == Duration.zero &&
          !_useNativeAndroidVideo &&
          _videoController != null
      ? _player.state.duration
      : _duration;

  void _syncDanmakuDensity({bool commentsChanged = false}) {
    final duration = _effectiveDuration;
    final enabled = danmakuFeatureEnabled && _danmakuOn;
    if (!commentsChanged &&
        duration == _densityDuration &&
        enabled == _densityEnabled) {
      return;
    }
    _densityDuration = duration;
    _densityEnabled = enabled;
    _danmakuDensity = !enabled || duration <= Duration.zero
        ? const []
        : buildDanmakuDensityBuckets(_loadedDanmakuComments, duration);
  }

  void _refreshDanmaku() {
    // Anchor before loading: late responses may not replay already passed text.
    _danmaku.seek(_position);
    final comments = _danmakuSession.comments;
    _danmaku.load(comments);
    _loadedDanmakuComments = comments;
    _syncDanmakuDensity(commentsChanged: true);
    if (mounted && _readyForSetState) setState(() {});
  }

  Future<void> _setDanmakuEnabled(bool enabled) async {
    if (!mounted) return;
    await ref
        .read(danmakuSettingsProvider.notifier)
        .update(_danmakuSettings.copyWith(enabled: enabled));
  }

  Future<T?> _showPlayerSheet<T>(WidgetBuilder builder) {
    final size = MediaQuery.sizeOf(context);
    final landscape = size.width > size.height;
    return showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      constraints: BoxConstraints(
        maxWidth: landscape ? min(size.width * .72, 520) : 520,
        maxHeight: size.height * (landscape ? .86 : .72),
      ),
      builder: (context) => SafeArea(top: false, child: builder(context)),
    );
  }

  Future<T?> _pickPlayerOption<T>(
    String title,
    T current,
    Iterable<T> values,
    String Function(T) label,
  ) => _showPlayerSheet<T>(
    (context) => ListView(
      shrinkWrap: true,
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
      children: [
        ListTile(
          dense: true,
          contentPadding: EdgeInsets.zero,
          title: Text(title),
        ),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            for (final value in values)
              ChoiceChip(
                label: Text(label(value)),
                selected: current == value,
                onSelected: (_) => Navigator.pop(context, value),
              ),
          ],
        ),
      ],
    ),
  );

  // ---------------------------------------------------------------- 进度

  Future<void> _persistProgress() async {
    if (!_validSelection ||
        _loading ||
        _scrubbing ||
        _error != null ||
        _awaitingPlaybackStart) {
      return;
    }
    final repository = _libraryRepository;
    final identity = _animeIdentity;
    if (repository == null || identity == null) return;
    final chapter = _chapter;
    final position = _chapterCompleted ? Duration.zero : _position;
    try {
      final subject = await identity.db.transaction(() async {
        if (!_localVideo) await identity.recordSelection(_item, chapter);
        final subject = _localVideo ? null : await identity.subjectFor(_item);
        if (subject != null && subject.sourceId != _item.sourceId) {
          await repository.updateProgress(
            sourceId: subject.sourceId,
            remoteId: subject.remoteId,
            chapterNumber: chapter.number ?? (chapter.sortIndex + 1).toDouble(),
          );
        }
        await repository.updateProgress(
          sourceId: _item.sourceId,
          remoteId: _item.remoteId,
          chapterNumber: chapter.number ?? (chapter.sortIndex + 1).toDouble(),
        );
        await repository.recordHistory(
          sourceId: _item.sourceId,
          remoteId: _item.remoteId,
          chapter: chapter,
          position: position.inSeconds.toDouble(),
          isComplete: _chapterCompleted,
          totalUnits: _duration > Duration.zero
              ? _duration.inSeconds.toDouble()
              : null,
        );
        return subject;
      });
      _progressSaveFailureShown = false;
      // 进度上报（追踪服务）：尽力而为，失败不影响播放。
      if (!_localVideo) {
        unawaited(
          _trackingReporter?.report(
                sourceId: subject?.sourceId ?? _item.sourceId,
                remoteId: subject?.remoteId ?? _item.remoteId,
                chapterNumber:
                    chapter.number ?? (chapter.sortIndex + 1).toDouble(),
                type: MediaType.anime,
              ) ??
              Future<void>.value(),
        );
      }
      // dispose 时 mounted 已为 false，ref 不可用；书架与历史页
      // 会在下次进入时自动取最新数据。
      if (mounted) {
        ref.invalidate(libraryByTypeProvider);
        ref.invalidate(historyProvider);
        ref.invalidate(historyByTypeProvider);
      }
    } catch (_) {
      if (mounted && !_progressSaveFailureShown) {
        _progressSaveFailureShown = true;
        _toast('观看进度暂未保存，将在播放中自动重试；请检查可用空间');
      }
    }
  }

  // ---------------------------------------------------------------- 章节切换

  Future<void> _switchChapter(int delta) async {
    final generation = _loadSeq;
    final target = adjacentEpisodeIndex(_chapters, _chapterIndex, delta);
    if (target == null) {
      _toast(delta > 0 ? '已经是最后一集' : '已经是第一集');
      return;
    }
    _danmakuSession.restart(fetch: false);
    await _persistProgress();
    if (!mounted || generation != _loadSeq) return;
    setState(() => _chapterIndex = target);
    await _load();
  }

  void _toast(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), duration: const Duration(seconds: 1)),
    );
  }

  // ---------------------------------------------------------------- 全屏

  Future<void> _setFullscreen(bool value) async {
    if (!mounted || _fullscreenBusy || value == _fullscreen) return;
    final windows = !kIsWeb && defaultTargetPlatform == TargetPlatform.windows;
    _fullscreenBusy = true;
    try {
      if (windows) {
        await platformChannel.setWindowFullscreen(value);
        if (!mounted) {
          if (value) await platformChannel.setWindowFullscreen(false);
          return;
        }
      }
      _scaffoldKey.currentState?.closeEndDrawer();
      setState(() {
        _fullscreen = value;
        _episodesOpen = false;
      });
      if (windows) return;
      if (value) {
        await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
        await SystemChrome.setPreferredOrientations(<DeviceOrientation>[
          DeviceOrientation.landscapeLeft,
          DeviceOrientation.landscapeRight,
        ]);
      } else {
        await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
        await SystemChrome.setPreferredOrientations(<DeviceOrientation>[
          DeviceOrientation.portraitUp,
        ]);
      }
    } catch (error) {
      if (mounted) {
        _toast('全屏切换失败，请重试');
      } else {
        debugPrint('Windows fullscreen restore failed: $error');
      }
    } finally {
      _fullscreenBusy = false;
    }
  }

  // ---------------------------------------------------------------- UI

  @override
  Widget build(BuildContext context) {
    if (_pendingEpisodeChoice case final pending?) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('选择剧集'),
          actions: [
            IconButton(
              tooltip: '更换来源',
              onPressed: _changeSource,
              icon: const Icon(Icons.travel_explore),
            ),
          ],
        ),
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(_item.title),
                  subtitle: Text('原剧集：${pending.previousTitle}'),
                ),
                EpisodeSelector(
                  chapters: _chapters,
                  onSelected: _selectEpisode,
                ),
              ],
            ),
          ),
        ),
      );
    }
    if (!_validSelection && !_args._needsCatalog) {
      return Scaffold(
        appBar: AppBar(title: const Text('选择剧集')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('尚未选择有效的本站剧集'),
                TextButton.icon(
                  onPressed: _changeSource,
                  icon: const Icon(Icons.travel_explore),
                  label: const Text('选择播放来源'),
                ),
              ],
            ),
          ),
        ),
      );
    }
    final video = PlayerInteractionSurface(
      enabled:
          !_loading &&
          !_awaitingPlaybackStart &&
          _error == null &&
          !_inPip &&
          !_episodesOpen &&
          !_menuOpen,
      session: _loadSeq,
      position: _position,
      duration: _effectiveDuration,
      volume: _displaySettings.volume,
      volumeEnabled: !_useNativeAndroidVideo || _mediaVolume.canSet,
      volumeFollowsDevice: _useNativeAndroidVideo,
      brightness: _brightness,
      brightnessEnabled: _useNativeAndroidVideo && _brightnessReady,
      holdSpeed: _settings.holdSpeed,
      doubleTapSeek: _settings.doubleTapSeek,
      onTap: _toggleChrome,
      onTogglePlay: () => unawaited(_togglePlay()),
      onPlay: () => unawaited(_setPlayback(true)),
      onPause: () => unawaited(_setPlayback(false)),
      onStop: () => unawaited(_stopPlayback()),
      onNext: adjacentEpisodeIndex(_chapters, _chapterIndex, 1) == null
          ? null
          : () => unawaited(_switchChapter(1)),
      onPrevious: adjacentEpisodeIndex(_chapters, _chapterIndex, -1) == null
          ? null
          : () => unawaited(_switchChapter(-1)),
      onToggleFullscreen:
          !kIsWeb && defaultTargetPlatform == TargetPlatform.windows
          ? () => unawaited(_setFullscreen(!_fullscreen))
          : null,
      onSeek: (target) => unawaited(_seekTo(target)),
      onScrubStart: _beginScrub,
      onScrubUpdate: _previewScrub,
      onScrubEnd: (target) => unawaited(_endScrub(target)),
      onVolumeChanged: (value) => unawaited(_setAppVolume(value)),
      onVolumeEnd: () {
        if (!_useNativeAndroidVideo) unawaited(_settings.save(_preferences));
      },
      onBrightnessChanged: (value) => unawaited(_setBrightness(value)),
      seekHudTop: _chromeVisible ? 58 : 25,
      onHoldChanged: (enabled) => unawaited(_holdSpeed(enabled)),
      controls: !_inPip ? _buildChrome() : null,
      child: Stack(
        fit: StackFit.expand,
        children: <Widget>[
          _VideoArea(
            controller: _videoController,
            nativeController: _nativeVideoController,
            aspectRatio: _settings.aspectRatio.ratio,
            backgroundAudio: _settings.backgroundAudio,
            loading: _loading || _awaitingPlaybackStart,
            error: _error,
            onRetry: _startPlayback,
            onEpisodes: _showEpisodes,
            onChangeSource: _args.offlineOnly ? null : _changeSource,
            onCopyDiagnostic: _errorDiagnostic == null
                ? null
                : () => unawaited(_copyErrorDiagnostic()),
            errorTitle: _args._needsCatalog ? '暂时无法获取剧集' : '这一集暂时无法播放',
          ),
          if (danmakuFeatureEnabled &&
              !_loading &&
              !_awaitingPlaybackStart &&
              _error == null)
            DanmakuOverlay(controller: _danmaku),
        ],
      ),
    );
    final episodes = Material(
      color: Theme.of(context).colorScheme.surface,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    _item.title,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                if (!_args.offlineOnly)
                  IconButton(
                    tooltip: '更换来源',
                    onPressed: _changeSource,
                    icon: const Icon(Icons.travel_explore),
                  ),
              ],
            ),
            if (_validSelection && !_sourceUnavailable) ...[
              EpisodeSelector(
                chapters: _chapters,
                currentIndex: _chapterIndex,
                onSelected: _selectEpisode,
                onDownload: !_args.offlineOnly && _catalogSource != null
                    ? _downloadEpisodes
                    : null,
              ),
            ],
          ],
        ),
      ),
    );
    return LayoutBuilder(
      builder: (context, layout) {
        _sidePanelLayout = _fullscreen || layout.maxWidth > layout.maxHeight;
        return PopScope(
          canPop: !_fullscreen && !_episodesOpen && !_menuOpen,
          onPopInvokedWithResult: (didPop, _) async {
            if (didPop) {
              final owner = _catalogOwner;
              _catalogOwner = null;
              owner?.cancel('播放器已关闭');
              return;
            }
            if (_menuOpen) {
              _menuController.close();
              return;
            }
            if (_episodesOpen) {
              _scaffoldKey.currentState?.closeEndDrawer();
            } else if (_fullscreen) {
              await _setFullscreen(false);
            }
          },
          child: Scaffold(
            key: _scaffoldKey,
            endDrawerEnableOpenDragGesture: false,
            onEndDrawerChanged: (open) {
              if (open) _clearTransientInput();
              setState(() => _episodesOpen = open);
              if (!open) _scheduleChromeHide();
            },
            endDrawer: _usesSidePanel
                ? Drawer(
                    width: (MediaQuery.sizeOf(context).width * .85).clamp(
                      0,
                      380,
                    ),
                    child: SafeArea(
                      child: Column(
                        children: [
                          ListTile(
                            title: const Text('选集 / 评论'),
                            trailing: IconButton(
                              tooltip: '关闭选集',
                              onPressed: () =>
                                  _scaffoldKey.currentState?.closeEndDrawer(),
                              icon: const Icon(Icons.close),
                            ),
                          ),
                          const Divider(height: 1),
                          Expanded(child: _buildContentPanel(episodes)),
                        ],
                      ),
                    ),
                  )
                : null,
            backgroundColor: Colors.black,
            body: LayoutBuilder(
              builder: (context, constraints) {
                final fillsWindow =
                    _fullscreen ||
                    _inPip ||
                    constraints.maxWidth > constraints.maxHeight;
                return SafeArea(
                  top: !_fullscreen && !_inPip,
                  bottom: !_fullscreen && !_inPip,
                  left: !_fullscreen && !_inPip,
                  right: !_fullscreen && !_inPip,
                  child: Column(
                    children: [
                      Flexible(
                        flex: fillsWindow ? 1 : 0,
                        child: SizedBox(
                          width: double.infinity,
                          height: fillsWindow
                              ? double.infinity
                              : (constraints.maxWidth * 9 / 16).clamp(
                                  0.0,
                                  constraints.maxHeight * .6,
                                ),
                          child: MouseRegion(
                            onHover: (_) => _revealChrome(),
                            child: video,
                          ),
                        ),
                      ),
                      if (!fillsWindow)
                        Expanded(child: _buildContentPanel(episodes)),
                    ],
                  ),
                );
              },
            ),
          ),
        );
      },
    );
  }

  Widget _buildContentPanel(Widget episodes) => _localVideo
      ? episodes
      : Material(
          color: Theme.of(context).colorScheme.surface,
          child: Column(
            children: [
              TabBar(
                controller: _contentTabs,
                tabs: const [
                  Tab(key: ValueKey('player-episodes-tab'), text: '选集'),
                  Tab(key: ValueKey('player-comments-tab'), text: '评论'),
                ],
              ),
              Expanded(
                child: IndexedStack(
                  index: _panelSection,
                  children: [
                    episodes,
                    if (_commentsVisited && _validSelection)
                      EpisodeCommentsPanel(item: _item, chapter: _chapter)
                    else
                      const SizedBox.shrink(),
                  ],
                ),
              ),
            ],
          ),
        );

  Future<void> _selectEpisode(int index) async {
    _scaffoldKey.currentState?.closeEndDrawer();
    if (_sourceUnavailable ||
        index == _chapterIndex ||
        index < 0 ||
        index >= _chapters.length ||
        _chapters[index].locked ||
        _chapters[index].sourceId != _item.sourceId) {
      return;
    }
    final generation = _loadSeq;
    _danmakuSession.restart(fetch: false);
    await _persistProgress();
    if (!mounted || generation != _loadSeq) return;
    setState(() {
      _chapterIndex = index;
      _pendingEpisodeChoice = null;
    });
    await _load();
  }

  Future<void> _changeSource() async {
    if (_sourcePickerOpen) return;
    _sourcePickerOpen = true;
    try {
      await _persistProgress();
      if (!mounted) return;
      final selected = await showAnimeSources(
        context,
        _danmakuSubject ?? widget.args._subject ?? _item,
      );
      if (!mounted || selected == null) return;
      if (_validSelection &&
          !_sourceUnavailable &&
          _error == null &&
          selected.item.sourceId == _item.sourceId &&
          selected.item.remoteId == _item.remoteId) {
        return;
      }
      if (_useNativeAndroidVideo) {
        await _nativeVideoController.pause();
      } else {
        await _player.pause();
      }
      if (!mounted) return;
      final current =
          _pendingEpisodeChoice ??
          _handoffStart?.$1 ??
          (_validSelection
              ? EpisodeHandoff(
                  chapter: _chapter,
                  catalog: _chapters,
                  position: _chapterCompleted ? Duration.zero : _position,
                  media: _awaitingPlaybackStart ? null : _openedMedia,
                )
              : widget.args._handoff);
      await _persistProgress();
      if (!mounted) return;
      _scaffoldKey.currentState?.closeEndDrawer();
      if (_fullscreen) await _setFullscreen(false);
      if (!mounted) return;
      _danmakuSession.restart(fetch: false);
      context.pushReplacement(
        AppRoutes.player,
        extra: current == null
            ? selected
            : PlayerArgs._switchSource(selected, current),
      );
    } finally {
      _sourcePickerOpen = false;
    }
  }

  Future<void> _downloadEpisodes(String road) async {
    final catalog = _catalogSource;
    if (_episodeDownloadOpen || _sourceUnavailable || catalog == null) return;
    _episodeDownloadOpen = true;
    try {
      SourceEntry? activeSource() => ref
          .read(sourcesProvider)
          .asData
          ?.value
          .enabledEntries
          .where((entry) => matchesPlaybackSource(entry, catalog))
          .firstOrNull;
      final source = activeSource()?.source;
      if (source is! ContentProvider) {
        _toast('播放来源已停用或更新，请更换来源');
        return;
      }
      final probe = ref.read(downloadQualityProbeProvider);
      const key = 'downloads.animeQuality';
      final picked = await showChapterDownloadPicker(
        context,
        item: _item,
        chapters: _chapters,
        initialPlaybackList: road,
        preferredHeight: _preferences.get<int>(key) ?? 1080,
        probeQuality: (chapter, owner) => probe(source, chapter, owner),
      );
      if (!mounted || picked == null) return;
      if (activeSource() == null) {
        _toast('播放来源已停用或更新，请更换来源');
        return;
      }
      final queued = await ref
          .read(downloadsProvider.notifier)
          .enqueue(
            item: _item,
            chapters: _chapters,
            selectedChapterIds: picked.ids,
            preferredHeight: picked.height == 0 ? null : picked.height,
          );
      if (picked.height case final height?) await _preferences.set(key, height);
      if (mounted) {
        _toast(queued == 0 ? '所选剧集已下载或已在队列中' : '已加入下载队列：$queued 集');
      }
    } catch (error) {
      if (mounted) {
        _toast('无法加入下载队列：${SourceException.sanitizeMessage('$error')}');
      }
    } finally {
      _episodeDownloadOpen = false;
    }
  }

  void _beginScrub() {
    if (_loading || _awaitingPlaybackStart || _error != null) return;
    _chromeTimer?.cancel();
    ++_scrubRevision;
    setState(() {
      _scrubOrigin = _position;
      _scrubbing = true;
    });
  }

  void _previewScrub(Duration target) {
    if (_scrubbing) setState(() => _position = target);
  }

  void _cancelScrub() {
    if (!_scrubbing) return;
    ++_scrubRevision;
    _position = _scrubOrigin ?? _position;
    _scrubOrigin = null;
    _scrubbing = false;
  }

  void _clearTransientInput() {
    _cancelScrub();
    if (_holdingSpeed) unawaited(_holdSpeed(false));
  }

  Future<void> _endScrub(Duration? target) async {
    if (!_scrubbing) return;
    if (target == null) {
      setState(_cancelScrub);
      _scheduleChromeHide();
      return;
    }
    final sequence = _loadSeq;
    final revision = _scrubRevision;
    try {
      await _seekTo(target);
    } finally {
      if (mounted && sequence == _loadSeq && revision == _scrubRevision) {
        setState(() {
          _scrubbing = false;
          _scrubOrigin = null;
        });
        _scheduleChromeHide();
      }
    }
  }

  Future<void> _seekBy(Duration delta) => _seekTo(_position + delta);

  Future<void> _seekTo(Duration position) async {
    if (_loading ||
        _awaitingPlaybackStart ||
        _error != null ||
        _sliderMax <= 1) {
      return;
    }
    final sequence = _loadSeq;
    final target = Duration(
      milliseconds: position.inMilliseconds.clamp(0, _sliderMax.toInt()),
    );
    _revealChrome();
    setState(() => _position = target);
    try {
      if (_useNativeAndroidVideo) {
        await _nativeVideoController.seek(target);
      } else {
        await _player.seek(target);
      }
      if (mounted && sequence == _loadSeq) {
        _chapterCompleted = false;
        _resumeStart = Duration.zero;
      }
      if (mounted && sequence == _loadSeq) _danmaku.seek(target);
    } catch (_) {
      if (mounted && sequence == _loadSeq) _toast('跳转未成功，请重试');
    }
  }

  Future<void> _togglePlay() => _setPlayback(!_playing);

  Future<void> _setPlayback(bool playing) async {
    if (_loading || _awaitingPlaybackStart || _error != null) return;
    _revealChrome();
    if (_chapterCompleted && playing) {
      await _seekTo(Duration.zero);
      if (!mounted) return;
    }
    if (playing) _windowsMediaStopped = false;
    if (_useNativeAndroidVideo) {
      playing
          ? await _nativeVideoController.play()
          : await _nativeVideoController.pause();
    } else {
      playing ? await _player.play() : await _player.pause();
    }
  }

  Future<void> _stopPlayback() async {
    if (_loading || _awaitingPlaybackStart || _error != null) return;
    _windowsMediaStopped = true;
    final sequence = _loadSeq;
    await _setPlayback(false);
    if (!mounted || sequence != _loadSeq) return;
    await _seekTo(Duration.zero);
    _updateWindowsSystemMedia();
  }

  void _toggleChrome() {
    if (_menuOpen || _menuActionActive) return;
    _chromeTimer?.cancel();
    setState(() => _chromeVisible = !_chromeVisible);
    if (_chromeVisible) _scheduleChromeHide();
  }

  void _revealChrome() {
    if (!_chromeVisible) setState(() => _chromeVisible = true);
    _scheduleChromeHide();
  }

  void _scheduleChromeHide() {
    _chromeTimer?.cancel();
    if (!_playing ||
        _loading ||
        _awaitingPlaybackStart ||
        _error != null ||
        _episodesOpen ||
        _menuOpen ||
        _menuActionActive ||
        _scrubbing) {
      return;
    }
    _chromeTimer = Timer(const Duration(seconds: 4), () {
      if (mounted &&
          !_episodesOpen &&
          !_scrubbing &&
          !_menuOpen &&
          !_menuActionActive) {
        setState(() => _chromeVisible = false);
      }
    });
  }

  Widget _buildChrome() {
    final theme = Theme.of(context);
    final positionText = _format(_position);
    final durationText = _format(
      _duration == Duration.zero && !_useNativeAndroidVideo
          ? _player.state.duration
          : _duration,
    );
    final previous = adjacentEpisodeIndex(_chapters, _chapterIndex, -1);
    final next = adjacentEpisodeIndex(_chapters, _chapterIndex, 1);

    return Positioned.fill(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final wide =
              constraints.maxWidth >= 680 &&
              MediaQuery.textScalerOf(context).scale(14) <= 20;
          final timeLabel = Text(
            '$positionText / $durationText',
            style: theme.textTheme.bodySmall?.copyWith(
              color: Colors.white,
              fontSize: 12,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          );
          final buttonSize = ((constraints.maxWidth - 24) / 9).clamp(
            24.0,
            44.0,
          );
          Widget button(
            String label,
            IconData icon,
            VoidCallback? onPressed, {
            bool prominent = false,
          }) => IconButton(
            tooltip: label,
            style: IconButton.styleFrom(
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              backgroundColor: prominent
                  ? Colors.white.withValues(alpha: .16)
                  : null,
              shape: const StadiumBorder(),
            ),
            onPressed: onPressed,
            constraints: BoxConstraints.tightFor(width: buttonSize, height: 44),
            padding: EdgeInsets.zero,
            color: Colors.white,
            disabledColor: Colors.white38,
            iconSize: prominent ? 27 : 22,
            icon: Icon(icon),
          );

          final visible =
              _chromeVisible ||
              _loading ||
              _awaitingPlaybackStart ||
              _error != null;
          return IgnorePointer(
            ignoring: !visible,
            child: AnimatedOpacity(
              opacity: visible ? 1 : 0,
              duration: const Duration(milliseconds: 180),
              child: Column(
                children: [
                  Listener(
                    behavior: HitTestBehavior.opaque,
                    onPointerDown: (_) => _revealChrome(),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [Colors.black54, Colors.transparent],
                        ),
                      ),
                      child: Row(
                        children: [
                          BackButton(
                            color: Colors.white,
                            onPressed: () async {
                              if (_fullscreen) {
                                await _setFullscreen(false);
                              } else if (context.mounted) {
                                Navigator.of(context).maybePop();
                              }
                            },
                          ),
                          Expanded(
                            child: Text(
                              _validSelection
                                  ? '${_item.title} · ${_chapter.title}'
                                  : _item.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.titleSmall?.copyWith(
                                color: Colors.white,
                              ),
                            ),
                          ),
                          Tooltip(
                            message: '跳过 ${_settings.skipSeconds} 秒（长按设置）',
                            child: GestureDetector(
                              onLongPress: _pickSkipSeconds,
                              onSecondaryTap: _pickSkipSeconds,
                              child: SizedBox(
                                width: buttonSize,
                                height: 44,
                                child: TextButton(
                                  key: const ValueKey('player-skip'),
                                  style: TextButton.styleFrom(
                                    padding: EdgeInsets.zero,
                                    minimumSize: Size.zero,
                                    foregroundColor: Colors.white,
                                    shape: const StadiumBorder(),
                                  ),
                                  onPressed:
                                      _loading ||
                                          _awaitingPlaybackStart ||
                                          _error != null ||
                                          _sliderMax <= 1
                                      ? null
                                      : () => _seekBy(
                                          Duration(
                                            seconds: _settings.skipSeconds,
                                          ),
                                        ),
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Text(
                                      '+${_settings.skipSeconds}s',
                                      style: const TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          if (_qualities.isNotEmpty &&
                              !_loading &&
                              !_awaitingPlaybackStart &&
                              _error == null)
                            TextButton(
                              key: const ValueKey('player-quality'),
                              style: TextButton.styleFrom(
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                ),
                                minimumSize: const Size(0, 44),
                              ),
                              onPressed: () => unawaited(
                                _runMenuAction(PlayerMenuAction.quality),
                              ),
                              child: Text(
                                _qualityHeight == 0
                                    ? '画质'
                                    : '${_qualityHeight}p',
                              ),
                            ),
                          button(
                            _settings.autoNext ? '关闭自动连播' : '开启自动连播',
                            _settings.autoNext
                                ? Icons.repeat_on_rounded
                                : Icons.repeat_rounded,
                            _toggleAutoNext,
                          ),
                          PlayerMenu(
                            controller: _menuController,
                            settings: _displaySettings,
                            volumeEnabled:
                                !_useNativeAndroidVideo || _mediaVolume.canSet,
                            volumeStatus: _useNativeAndroidVideo
                                ? _mediaVolume.status
                                : null,
                            onVolumeChanged: _useNativeAndroidVideo
                                ? _changeMenuVolume
                                : null,
                            nativeAndroid: _useNativeAndroidVideo,
                            lineName: _lines.length > 1
                                ? _lines[_lineIndex].name
                                : null,
                            onSettingsChanged: _changeMenuSettings,
                            onAction: _runMenuAction,
                            onVisibilityChanged: _menuVisibilityChanged,
                            builder: (context, toggle) =>
                                button('播放设置', Icons.more_vert_rounded, toggle),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const Spacer(),
                  if (_error == null)
                    Listener(
                      behavior: HitTestBehavior.opaque,
                      onPointerDown: (_) => _revealChrome(),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        decoration: const BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.bottomCenter,
                            end: Alignment.topCenter,
                            colors: [
                              Colors.black87,
                              Colors.black54,
                              Colors.transparent,
                            ],
                            stops: [0, .57, 1],
                          ),
                        ),
                        child: SafeArea(
                          top: false,
                          bottom: _fullscreen,
                          left: false,
                          right: false,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Expanded(
                                    child: Stack(
                                      alignment: Alignment.bottomCenter,
                                      clipBehavior: Clip.none,
                                      children: [
                                        if (danmakuFeatureEnabled &&
                                            _danmakuOn &&
                                            _effectiveDuration >
                                                Duration.zero &&
                                            _danmakuDensity.isNotEmpty)
                                          Positioned(
                                            left: 8,
                                            right: 8,
                                            bottom: 18,
                                            height: wide ? 27 : 20,
                                            child: DanmakuDensityProfile(
                                              key: const ValueKey(
                                                'player-danmaku-density',
                                              ),
                                              buckets: _danmakuDensity,
                                            ),
                                          ),
                                        SizedBox(
                                          width: double.infinity,
                                          height: 32,
                                          child: SliderTheme(
                                            data: SliderTheme.of(context).copyWith(
                                              trackHeight: 4,
                                              trackShape:
                                                  const RoundedRectSliderTrackShape(),
                                              activeTrackColor: const Color(
                                                0xFF30B5E9,
                                              ),
                                              secondaryActiveTrackColor:
                                                  Colors.white54,
                                              inactiveTrackColor:
                                                  Colors.white30,
                                              thumbColor: Colors.white,
                                              overlayColor: Colors.white12,
                                              overlayShape:
                                                  const RoundSliderOverlayShape(
                                                    overlayRadius: 18,
                                                  ),
                                              thumbShape:
                                                  const RoundSliderThumbShape(
                                                    enabledThumbRadius: 8,
                                                  ),
                                            ),
                                            child: Slider(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 8,
                                                  ),
                                              value: _sliderValue,
                                              secondaryTrackValue:
                                                  _bufferedSliderValue,
                                              max: _sliderMax,
                                              onChangeStart:
                                                  _loading ||
                                                      _awaitingPlaybackStart ||
                                                      _error != null
                                                  ? null
                                                  : (_) => _beginScrub(),
                                              onChanged:
                                                  _loading ||
                                                      _awaitingPlaybackStart ||
                                                      _error != null
                                                  ? null
                                                  : (value) => _previewScrub(
                                                      Duration(
                                                        milliseconds: value
                                                            .round(),
                                                      ),
                                                    ),
                                              onChangeEnd: (value) => _endScrub(
                                                Duration(
                                                  milliseconds: value.round(),
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  if (!wide)
                                    Padding(
                                      padding: const EdgeInsets.only(bottom: 8),
                                      child: timeLabel,
                                    ),
                                ],
                              ),
                              Row(
                                children: [
                                  button(
                                    '上一集',
                                    Icons.skip_previous_rounded,
                                    previous == null
                                        ? null
                                        : () => _switchChapter(-1),
                                  ),
                                  button(
                                    _playing ? '暂停' : '播放',
                                    _playing
                                        ? Icons.pause_rounded
                                        : Icons.play_arrow_rounded,
                                    _togglePlay,
                                    prominent: true,
                                  ),
                                  button(
                                    '下一集',
                                    Icons.skip_next_rounded,
                                    next == null
                                        ? null
                                        : () => _switchChapter(1),
                                  ),
                                  if (wide) timeLabel,
                                  const Spacer(),
                                  if (danmakuFeatureEnabled &&
                                      !_localVideo) ...[
                                    button(
                                      _danmakuOn ? '关闭弹幕' : '打开弹幕',
                                      _danmakuOn
                                          ? Icons.speaker_notes_outlined
                                          : Icons.speaker_notes_off_outlined,
                                      () => unawaited(
                                        _runMenuAction(
                                          PlayerMenuAction.toggleDanmaku,
                                        ),
                                      ),
                                    ),
                                    button(
                                      '弹幕设置',
                                      Icons.settings_applications_outlined,
                                      () => unawaited(
                                        _runMenuAction(
                                          PlayerMenuAction.danmakuSettings,
                                        ),
                                      ),
                                    ),
                                  ],
                                  button(
                                    '倍速 · ${_speed}x',
                                    Icons.speed_rounded,
                                    _pickSpeed,
                                  ),
                                  button(
                                    '视频比例',
                                    Icons.aspect_ratio_rounded,
                                    _pickAspectRatio,
                                  ),
                                  button(
                                    '剧集',
                                    Icons.playlist_play_rounded,
                                    _showEpisodes,
                                  ),
                                  button(
                                    _fullscreen ? '退出全屏' : '全屏',
                                    _fullscreen
                                        ? Icons.fullscreen_exit_rounded
                                        : Icons.fullscreen_rounded,
                                    () => _setFullscreen(!_fullscreen),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  double get _sliderValue =>
      _position.inMilliseconds.clamp(0, _sliderMax).toDouble();

  double get _bufferedSliderValue => _bufferedPosition.inMilliseconds
      .clamp(_sliderValue, _sliderMax)
      .toDouble();
  double get _sliderMax {
    final duration = _duration == Duration.zero && !_useNativeAndroidVideo
        ? _player.state.duration
        : _duration;
    return duration.inMilliseconds <= 0
        ? 1
        : duration.inMilliseconds.toDouble();
  }

  Future<void> _pickSkipSeconds() async {
    _chromeTimer?.cancel();
    var input = '${_settings.skipSeconds}';
    String? error;
    final selected = await showDialog<int>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, update) {
          void submit() {
            final seconds = int.tryParse(input);
            if (seconds == null || seconds < 1 || seconds > 3600) {
              update(() => error = '请输入 1–3600 之间的整数');
              return;
            }
            Navigator.pop(context, seconds);
          }

          return AlertDialog(
            title: const Text('跳过秒数'),
            content: TextFormField(
              initialValue: input,
              autofocus: true,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: InputDecoration(
                labelText: '每次跳过',
                suffixText: '秒',
                errorText: error,
              ),
              onChanged: (value) => input = value,
              onFieldSubmitted: (_) => submit(),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('取消'),
              ),
              FilledButton(onPressed: submit, child: const Text('保存')),
            ],
          );
        },
      ),
    );
    if (!mounted) return;
    if (selected != null) {
      setState(() => _settings = _settings.copyWith(skipSeconds: selected));
      await _settings.save(_preferences);
    }
    if (mounted) _scheduleChromeHide();
  }

  Future<void> _pickAspectRatio() async {
    _chromeTimer?.cancel();
    final selected = await _pickPlayerOption(
      '视频比例',
      _settings.aspectRatio,
      VideoAspectRatio.values,
      (ratio) => ratio.label,
    );
    if (!mounted) return;
    if (selected != null) {
      setState(() => _settings = _settings.copyWith(aspectRatio: selected));
      await _settings.save(_preferences);
      if (_useNativeAndroidVideo) {
        await _nativeVideoController.setAspectRatio(selected.ratio);
      }
    }
    if (mounted) _scheduleChromeHide();
  }

  Future<void> _pickLine() async {
    final selectionGeneration = _loadSeq;
    final lines = _lines;
    final selected = await _pickPlayerOption(
      '切换线路',
      _lineIndex,
      Iterable<int>.generate(lines.length),
      (index) => lines[index].name,
    );
    if (!mounted ||
        selectionGeneration != _loadSeq ||
        selected == null ||
        selected == _lineIndex ||
        selected < 0 ||
        selected >= lines.length) {
      return;
    }
    _configureDanmaku(force: true);
    final seq = ++_loadSeq;
    setState(() {
      _lineIndex = selected;
      _loading = true;
      _error = null;
      _errorDiagnostic = null;
    });
    try {
      await _openLine(
        lines[selected].url,
        line: lines[selected],
        startPosition: _position,
      );
      if (mounted && seq == _loadSeq) {
        setState(() => _loading = false);
        _scheduleChromeHide();
      }
    } catch (error) {
      if (mounted && seq == _loadSeq) {
        setState(() {
          _loading = false;
          _error = SourceException.sanitizeMessage('$error');
          _errorDiagnostic = FailureDiagnostic.fromError(
            phase: DiagnosticPhase.playerPlayback,
            sourceName: _diagnosticSourceName(),
            error: error,
          );
        });
      }
    } finally {
      if (mounted && seq == _loadSeq) _updateWindowsSystemMedia();
    }
  }

  Future<void> _pickQuality() async {
    final master = _qualityMaster;
    if (master == null) return;
    final generation = _loadSeq;
    final heights = _qualities.keys.toList()..sort((a, b) => b.compareTo(a));
    final selected = await _pickPlayerOption('画质', _qualityHeight, [
      0,
      ...heights,
    ], (height) => height == 0 ? '自动' : '${height}p');
    if (!mounted ||
        generation != _loadSeq ||
        selected == null ||
        selected == _qualityHeight ||
        _error != null) {
      return;
    }
    final origin = Uri.parse(master.url);
    final target = selected == 0 ? origin : _qualities[selected]!.uri;
    final position = _position;
    final play = _useNativeAndroidVideo
        ? _nativeVideoController.playWhenReady
        : _player.state.playing;
    final seq = ++_loadSeq;
    setState(() {
      _qualityHeight = selected;
      _loading = true;
    });
    try {
      await _openLine(
        target.toString(),
        line: PlaySource(
          name: master.name,
          url: target.toString(),
          mimeType: master.mimeType,
          headers: mediaHeadersForOrigin(master.headers, origin, target),
        ),
        startPosition: position,
        play: play,
        qualitySwitch: true,
      );
    } catch (error) {
      if (mounted && seq == _loadSeq) {
        setState(() {
          _error = SourceException.sanitizeMessage('$error');
          _errorDiagnostic = FailureDiagnostic.fromError(
            phase: DiagnosticPhase.playerPlayback,
            sourceName: _diagnosticSourceName(),
            error: error,
          );
        });
      }
    } finally {
      if (mounted && seq == _loadSeq) {
        setState(() => _loading = false);
        _updateWindowsSystemMedia();
      }
    }
  }

  bool get _usesSidePanel => !_inPip && _sidePanelLayout;

  Future<void> _showEpisodes() async {
    _contentTabs.index = 0;
    if (_usesSidePanel) _openContentDrawer();
  }

  void _openContentDrawer() {
    _chromeTimer?.cancel();
    _clearTransientInput();
    setState(() {
      _chromeVisible = true;
      _episodesOpen = true;
    });
    _scaffoldKey.currentState?.openEndDrawer();
  }

  // ---------------------------------------------------------------- 倍速

  static const List<double> _speedOptions = <double>[
    0.5,
    0.75,
    1.0,
    1.25,
    1.5,
    2.0,
    3.0,
  ];

  Future<void> _pickSpeed() async {
    final selected = await _pickPlayerOption(
      '播放倍速',
      _speed,
      _speedOptions,
      (rate) => '${rate}x',
    );
    if (selected == null || !mounted) return;
    if (_useNativeAndroidVideo) {
      await _nativeVideoController.setRate(selected);
    } else {
      await _player.setRate(selected);
    }
    if (mounted) setState(() => _speed = selected);
    if (mounted) _updateDanmakuClock();
    _settings = _settings.copyWith(speed: selected);
    await _settings.save(_preferences);
  }

  Future<void> _holdSpeed(bool enabled) async {
    if (_holdingSpeed == enabled) return;
    _holdingSpeed = enabled;
    final speed = enabled ? _settings.holdSpeed : _speed;
    _updateDanmakuClock();
    if (_useNativeAndroidVideo) {
      await _nativeVideoController.setRate(speed);
    } else {
      await _player.setRate(speed);
    }
    if (mounted) setState(() {});
  }

  Future<void> _setAppVolume(double value) async {
    if (!mounted) return;
    final volume = value.clamp(0.0, 1.0);
    if (_useNativeAndroidVideo) {
      if (!_mediaVolume.canSet) return;
      try {
        final state = await _nativeVideoController.setMediaVolume(volume);
        if (state == null || !mounted) return;
        _onMediaVolume(state);
        if (state.error != null) _toast(state.status!);
      } on PlatformException {
        if (mounted) _toast('设备音量暂不可用');
      } on MissingPluginException {
        if (mounted) _toast('设备音量暂不可用');
      }
    } else {
      setState(() => _settings = _settings.copyWith(volume: volume));
      await _player.setVolume(volume * 100);
    }
  }

  Future<void> _readBrightness() async {
    final revision = _brightnessRevision;
    try {
      final value = await const MethodChannel('triomi/platform')
          .invokeMethod<double>('getVideoBrightness');
      if (!mounted || revision != _brightnessRevision || value == null) return;
      setState(() {
        _brightness = value.clamp(.05, 1.0);
        _brightnessReady = true;
      });
    } on PlatformException {
      // Brightness remains unavailable rather than displaying an invented value.
    } on MissingPluginException {
      // Unsupported platforms do not mutate system brightness.
    }
  }

  Future<void> _setBrightness(double value) async {
    if (!_useNativeAndroidVideo || !_brightnessReady) return;
    ++_brightnessRevision;
    setState(() => _brightness = value.clamp(.05, 1.0));
    await const MethodChannel('triomi/platform')
        .invokeMethod<void>('videoPolicy', {
          'owner': _resolverOwner,
          'active': true,
          'pip': _settings.autoPip,
          'backgroundAudio': _settings.backgroundAudio,
          'brightness': _brightness,
        });
  }

  Future<void> _enterPip() async {
    final result = await const MethodChannel('triomi/platform')
        .invokeMethod<bool>('enterVideoPip');
    if (result != true) _toast('此设备不支持画中画');
  }

  Future<void> _toggleAutoNext() async {
    final previous = _settings.autoNext;
    setState(() => _settings = _settings.copyWith(autoNext: !previous));
    try {
      await _settings.save(_preferences);
    } catch (_) {
      if (!mounted || _settings.autoNext == previous) return;
      setState(() => _settings = _settings.copyWith(autoNext: previous));
      _toast('连播设置未保存');
    }
    if (mounted) _scheduleChromeHide();
  }

  void _menuVisibilityChanged(bool open) {
    if (!mounted) return;
    _chromeTimer?.cancel();
    setState(() {
      _menuOpen = open;
      _chromeVisible = true;
    });
    if (!open) _scheduleChromeHide();
  }

  Future<double> _changeMenuVolume(double volume) async {
    if (!_mediaVolume.canSet) {
      throw StateError(_mediaVolume.status ?? '设备音量暂不可用');
    }
    final state = await _nativeVideoController.setMediaVolume(volume);
    if (!mounted || state == null) throw StateError('设备音量暂不可用');
    _onMediaVolume(state);
    if (state.volume == null) throw StateError(state.status ?? '设备音量暂不可用');
    return state.volume!;
  }

  Future<void> _changeMenuSettings(PlayerSettings settings) async {
    if (!mounted) return;
    final previous = _settings;
    // Android device volume is transient. Preserve the desktop gain preference
    // when saving speed/aspect/background settings from the same menu.
    final persisted = _useNativeAndroidVideo
        ? settings.copyWith(volume: previous.volume)
        : settings;
    setState(() {
      _settings = persisted;
      _speed = settings.speed;
    });
    try {
      await _applyControls();
      if (!mounted) return;
      await persisted.save(_preferences);
    } catch (_) {
      if (mounted) {
        setState(() {
          _settings = previous;
          _speed = previous.speed;
        });
        _updateWindowsSystemMedia();
      }
      rethrow;
    }
  }

  Future<void> _runMenuAction(PlayerMenuAction action) async {
    if (!mounted || _menuActionActive) return;
    _chromeTimer?.cancel();
    setState(() => _menuActionActive = true);
    try {
      // Let the anchor close and restore focus before presenting another route.
      await Future<void>.value();
      if (!mounted) return;
      switch (action) {
        case PlayerMenuAction.subtitles:
          await _pickSubtitles();
        case PlayerMenuAction.pip:
          await _enterPip();
        case PlayerMenuAction.line:
          await _pickLine();
        case PlayerMenuAction.quality:
          await _pickQuality();
        case PlayerMenuAction.retry:
          await _startPlayback();
        case PlayerMenuAction.danmakuSettings:
          await _showDanmakuSettings();
        case PlayerMenuAction.toggleDanmaku:
          await _setDanmakuEnabled(!_danmakuOn);
      }
    } catch (_) {
      if (mounted) _toast('操作未能完成，请重试');
    } finally {
      if (mounted) {
        setState(() => _menuActionActive = false);
        _scheduleChromeHide();
      }
    }
  }

  Future<void> _pickSubtitles() async {
    final native = _useNativeAndroidVideo
        ? await _nativeVideoController.subtitleTracks()
        : null;
    if (!mounted) return;
    final desktop = _useNativeAndroidVideo
        ? <SubtitleTrack>[]
        : _player.state.tracks.subtitle
              .where((t) => t.id != 'no' && t.id != 'auto')
              .toList();
    final titles = {
      'no': '关闭字幕',
      if (native != null)
        for (final track in native) '${track['id']}': '${track['title']}'
      else
        for (final track in desktop)
          track.id: track.title ?? track.language ?? track.id,
    };
    final selected = await _pickPlayerOption<String>(
      '字幕',
      '',
      titles.keys,
      (id) => titles[id]!,
    );
    if (!mounted || selected == null) return;
    if (_useNativeAndroidVideo) {
      await _nativeVideoController.selectSubtitle(
        selected == 'no' ? null : selected,
      );
    } else {
      await _player.setSubtitleTrack(
        selected == 'no'
            ? SubtitleTrack.no()
            : desktop.firstWhere((t) => t.id == selected),
      );
    }
  }

  // ---------------------------------------------------------------- 弹幕设置

  Future<void> _showDanmakuSettings() async {
    final destination = await _showPlayerSheet<String>(
      (context) => DanmakuSettingsPanel(
        onCalibrate: () => Navigator.pop(context, 'calibrate'),
        onLocal: () => Navigator.pop(context, 'local'),
        onSources: () => Navigator.pop(context, 'sources'),
      ),
    );
    if (!mounted || destination == null) return;
    await _showPlayerSheet<void>(
      (context) => DanmakuSourcesPanel(
        session: _danmakuSession,
        calibrationOnly: destination == 'calibrate',
        onEnabledChanged: destination == 'local' ? _setDanmakuEnabled : null,
      ),
    );
  }

  static String _format(Duration duration) {
    final total = duration.inSeconds;
    final minutes = total ~/ 60;
    final seconds = total % 60;
    final hours = minutes ~/ 60;
    if (hours > 0) {
      return '$hours:${(minutes % 60).toString().padLeft(2, '0')}:'
          '${seconds.toString().padLeft(2, '0')}';
    }
    return '$minutes:${seconds.toString().padLeft(2, '0')}';
  }

  @override
  void dispose() {
    _catalogOwner?.cancel('播放器已关闭');
    _windowsSystemMedia?.dispose();
    _danmakuAssociation?.close();
    _danmakuClient?.close();
    _danmakuDisplay?.close();
    unawaited(_danmakuSources?.cancel());
    _danmakuSession.removeListener(_refreshDanmaku);
    _danmakuSession.dispose();
    _contentTabs.dispose();
    _cancelScrub();
    if (_holdingSpeed) unawaited(_holdSpeed(false));
    ++_brightnessRevision;
    _desktopResolve?.cancel('播放器已关闭');
    _qualityProbe?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    FocusManager.instance.removeEarlyKeyEventHandler(_onWindowsKey);
    unawaited(_setWindowsKeepAwake(false));
    _chromeTimer?.cancel();
    _prepareTimer?.cancel();
    _completedSub?.cancel();
    if (_useNativeAndroidVideo) {
      unawaited(
        const MethodChannel('triomi/platform')
            .invokeMethod<void>('videoPolicy', {
              'owner': _resolverOwner,
              'active': false,
              'pip': false,
              'backgroundAudio': false,
              'brightness': -1,
            }),
      );
    }
    unawaited(_persistProgress());
    _progressTimer?.cancel();
    _positionSub?.cancel();
    _durationSub?.cancel();
    _bufferSub?.cancel();
    _playingSub?.cancel();
    ++_resolveSeq;
    if (_useNativeAndroidVideo) {
      unawaited(
        const MethodChannel('triomi/platform').invokeMethod<void>(
          'cancelVideoResolve',
          {'requestId': _resolverOwner},
        ),
      );
    }
    _nativeVideoController.dispose();
    if (!_useNativeAndroidVideo) {
      unawaited(() async {
        try {
          await _desktopErrorReady;
          await _desktopErrors?.dispose();
        } finally {
          await _player.dispose();
        }
      }());
    }
    _danmaku.dispose();
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.windows) {
      unawaited(
        platformChannel.setWindowFullscreen(false).catchError((Object error) {
          debugPrint('Windows fullscreen restore failed: $error');
        }),
      );
    } else if (_fullscreen) {
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
      SystemChrome.setPreferredOrientations(<DeviceOrientation>[
        DeviceOrientation.portraitUp,
      ]);
    }
    super.dispose();
  }
}

class _VideoArea extends StatelessWidget {
  const _VideoArea({
    required this.controller,
    required this.nativeController,
    required this.aspectRatio,
    required this.backgroundAudio,
    required this.loading,
    required this.error,
    required this.errorTitle,
    required this.onRetry,
    required this.onEpisodes,
    required this.onChangeSource,
    this.onCopyDiagnostic,
  });

  final VideoController? controller;
  final _NativeAndroidVideoController nativeController;
  final bool loading;
  final double? aspectRatio;
  final bool backgroundAudio;
  final String? error;
  final String errorTitle;
  final VoidCallback onRetry;
  final VoidCallback onEpisodes;
  final VoidCallback? onChangeSource;
  final VoidCallback? onCopyDiagnostic;

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: <Widget>[
      LayoutBuilder(
        builder: (context, constraints) {
          // Own frame geometry while retaining the same native view/controller.
          // media_kit_video 2.0.1 cannot clear its cached aspectRatio via null.
          final width = aspectRatio == null
              ? constraints.maxWidth
              : min(constraints.maxWidth, constraints.maxHeight * aspectRatio!);
          return Center(
            child: SizedBox(
              width: width,
              height: aspectRatio == null
                  ? constraints.maxHeight
                  : width / aspectRatio!,
              child: controller == null
                  ? _NativeAndroidVideoView(controller: nativeController)
                  : Video(
                      controller: controller!,
                      controls: null,
                      fit: aspectRatio == null ? BoxFit.contain : BoxFit.fill,
                      pauseUponEnteringBackgroundMode: !backgroundAudio,
                      resumeUponEnteringForegroundMode: !backgroundAudio,
                    ),
            ),
          );
        },
      ),
      if (error != null)
        Positioned.fill(
          top: 48,
          child: ColoredBox(
            color: Colors.black.withValues(alpha: 0.78),
            child: SafeArea(
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 4,
                  ),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 460),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xF21B1D22),
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.12),
                        ),
                        boxShadow: const [
                          BoxShadow(
                            color: Colors.black38,
                            blurRadius: 32,
                            offset: Offset(0, 16),
                          ),
                        ],
                      ),
                      child: SingleChildScrollView(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Text(
                              errorTitle,
                              textAlign: TextAlign.center,
                              style: Theme.of(context).textTheme.titleLarge
                                  ?.copyWith(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w700,
                                  ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              error!,
                              textAlign: TextAlign.center,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.bodySmall
                                  ?.copyWith(color: Colors.white70),
                            ),
                            Wrap(
                              alignment: WrapAlignment.center,
                              spacing: 10,
                              runSpacing: 10,
                              children: [
                                FilledButton.icon(
                                  onPressed: onRetry,
                                  icon: const Icon(Icons.refresh_rounded),
                                  label: const Text('重新加载'),
                                ),
                                IconButton(
                                  onPressed: onChangeSource ?? onEpisodes,
                                  color: Colors.white,
                                  icon: const Icon(
                                    Icons.video_library_outlined,
                                  ),
                                  tooltip: onChangeSource == null
                                      ? '选集 / 线路'
                                      : '更换来源',
                                ),
                                if (onCopyDiagnostic != null)
                                  TextButton.icon(
                                    onPressed: onCopyDiagnostic,
                                    style: TextButton.styleFrom(
                                      foregroundColor: Colors.white70,
                                    ),
                                    icon: const Icon(
                                      Icons.copy_outlined,
                                      size: 18,
                                    ),
                                    label: const Text('复制诊断'),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        )
      else if (loading)
        const ColoredBox(
          color: Colors.black54,
          child: Center(
            child: SizedBox.square(
              dimension: 28,
              child: CircularProgressIndicator(
                color: Colors.white,
                strokeWidth: 2,
              ),
            ),
          ),
        ),
    ],
  );
}

class _MediaVolumeState {
  const _MediaVolumeState({this.volume, this.canSet = false, this.error});

  factory _MediaVolumeState.fromMap(Map<Object?, Object?> args) {
    final raw = args['mediaVolume'];
    final value = raw is num && raw.isFinite
        ? raw.toDouble().clamp(0.0, 1.0)
        : null;
    return _MediaVolumeState(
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

class _NativeVideoState {
  const _NativeVideoState({
    required this.position,
    required this.duration,
    required this.bufferedPosition,
    required this.playing,
    required this.videoHeight,
    this.mediaVolume,
  });

  final Duration position;
  final Duration duration;
  final Duration bufferedPosition;
  final bool playing;
  final int videoHeight;
  final _MediaVolumeState? mediaVolume;
}

class _NativeAndroidVideoController {
  _NativeAndroidVideoController({
    required this.onState,
    required this.onMediaVolume,
    required this.onPrepared,
    required this.onError,
    required this.onCompleted,
    required this.onPip,
  });

  final void Function(_NativeVideoState state) onState;
  final void Function(_MediaVolumeState state) onMediaVolume;
  final void Function(_NativeVideoState state) onPrepared;
  final void Function(String message) onError;
  final VoidCallback onCompleted;
  String _pendingTitle = 'Triomi';
  final void Function(bool enabled) onPip;
  MethodChannel? _channel;
  int? _viewId;
  String? _pendingUrl;
  String? _pendingMimeType;
  Map<String, String> _pendingHeaders = const {};
  Duration _pendingStartPosition = Duration.zero;
  bool _pendingPlay = true;
  bool get playWhenReady => _pendingPlay;
  bool _disposed = false;

  void attach(int id) {
    if (_disposed) return;
    _channel?.setMethodCallHandler(null);
    _viewId = id;
    final channel = MethodChannel('triomi/native-video/$id');
    _channel = channel;
    channel.setMethodCallHandler((call) async {
      if (_disposed || _channel != channel) return;
      final args = call.arguments is Map
          ? Map<Object?, Object?>.from(call.arguments as Map)
          : const <Object?, Object?>{};
      switch (call.method) {
        case 'state' || 'prepared':
          final state = _stateFrom(args);
          _pendingStartPosition = state.position;
          _pendingPlay = args['playWhenReady'] as bool? ?? state.playing;
          if (call.method == 'prepared') {
            onPrepared(state);
          } else {
            onState(state);
          }
        case 'completed':
          onState(_stateFrom(args));
          onCompleted();
        case 'pip':
          onPip(args['enabled'] == true);
        case 'error':
          final details = args['message']?.toString().trim();
          final code = '${args['what'] ?? ''}/${args['extra'] ?? ''}';
          onError(
            details != null && details.isNotEmpty
                ? '原生播放器错误：$details（$code）'
                : '原生播放器错误：$code',
          );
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
      onMediaVolume(_MediaVolumeState.fromMap(raw ?? const {}));
    } on PlatformException {
      if (!_disposed && _channel == channel) {
        onMediaVolume(const _MediaVolumeState());
      }
    } on MissingPluginException {
      if (!_disposed && _channel == channel) {
        onMediaVolume(const _MediaVolumeState());
      }
    }
  }

  _NativeVideoState _stateFrom(Map<Object?, Object?> args) {
    int number(String key) => (args[key] as num?)?.toInt() ?? 0;
    return _NativeVideoState(
      position: Duration(milliseconds: number('position')),
      duration: Duration(milliseconds: number('duration')),
      bufferedPosition: Duration(milliseconds: number('bufferedPosition')),
      playing: args['playing'] == true,
      videoHeight: number('videoHeight'),
      mediaVolume: args.containsKey('mediaVolume')
          ? _MediaVolumeState.fromMap(args)
          : null,
    );
  }

  Future<void> setUrl(
    String url, {
    Map<String, String> headers = const {},
    String? mimeType,
    Duration startPosition = Duration.zero,
    bool play = true,
    String title = 'Triomi',
  }) async {
    if (_disposed) return;
    _pendingUrl = url;
    _pendingHeaders = headers;
    _pendingMimeType = mimeType;
    _pendingStartPosition = startPosition;
    _pendingPlay = play;
    _pendingTitle = title;
    final channel = _channel;
    if (channel == null) return;
    await channel.invokeMethod<void>('setUrl', <String, Object?>{
      'url': url,
      'headers': headers,
      'mimeType': ?mimeType,
      'startMilliseconds': startPosition.inMilliseconds,
      'play': play,
      'title': title,
    });
  }

  Future<void> play() {
    _pendingPlay = true;
    return _invoke('play');
  }

  Future<void> pause() {
    _pendingPlay = false;
    return _invoke('pause');
  }

  Future<void> seek(Duration position) => _invoke('seek', <String, Object?>{
    'milliseconds': position.inMilliseconds,
  });

  Future<void> setRate(double rate) =>
      _invoke('setRate', <String, Object?>{'rate': rate});

  Future<_MediaVolumeState?> setMediaVolume(double volume) async {
    final channel = _channel;
    if (_disposed || channel == null) return null;
    final raw = await channel.invokeMapMethod<Object?, Object?>(
      'setMediaVolume',
      {'volume': volume},
    );
    if (_disposed || _channel != channel) return null;
    return _MediaVolumeState.fromMap(raw ?? const {});
  }

  Future<void> setAspectRatio(double? ratio) =>
      _invoke('setAspectRatio', {'ratio': ratio});
  Future<void> setBackgroundAudio(bool enabled) =>
      _invoke('setBackgroundAudio', {'enabled': enabled});
  Future<List<Map<Object?, Object?>>> subtitleTracks() async {
    final raw =
        await _channel?.invokeListMethod<Object?>('subtitleTracks') ?? [];
    return [
      for (final row in raw)
        if (row is Map) Map<Object?, Object?>.from(row),
    ];
  }

  Future<void> selectSubtitle(String? id) =>
      _invoke('selectSubtitle', {'id': id});

  Future<void> _invoke(String method, [Map<String, Object?>? args]) async {
    final channel = _channel;
    if (_disposed || channel == null) return;
    await channel.invokeMethod<void>(method, args);
  }

  void detach(int id) {
    if (_viewId != id) return;
    _channel?.setMethodCallHandler(null);
    _channel = null;
    _viewId = null;
  }

  void dispose() {
    _disposed = true;
    _channel?.setMethodCallHandler(null);
    _channel = null;
  }
}

class _NativeAndroidVideoView extends StatefulWidget {
  const _NativeAndroidVideoView({required this.controller});

  final _NativeAndroidVideoController controller;

  @override
  State<_NativeAndroidVideoView> createState() =>
      _NativeAndroidVideoViewState();
}

class _NativeAndroidVideoViewState extends State<_NativeAndroidVideoView> {
  int? _viewId;
  @override
  void dispose() {
    final id = _viewId;
    if (id != null) widget.controller.detach(id);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Keep the native TextureView in Android's view hierarchy so Media3 and
    // Flutter controls are composed together without a virtual-display copy.
    return PlatformViewLink(
      viewType: 'triomi/native-video',
      surfaceFactory: (context, controller) {
        return AndroidViewSurface(
          controller: controller as AndroidViewController,
          gestureRecognizers: const <Factory<OneSequenceGestureRecognizer>>{},
          hitTestBehavior: PlatformViewHitTestBehavior.opaque,
        );
      },
      onCreatePlatformView: (params) {
        // Retain the same hybrid-composition controller across layout changes.
        final controller = PlatformViewsService.initExpensiveAndroidView(
          id: params.id,
          viewType: 'triomi/native-video',
          layoutDirection: TextDirection.ltr,
          creationParams: null,
          creationParamsCodec: const StandardMessageCodec(),
        );
        controller.addOnPlatformViewCreatedListener((id) {
          if (!mounted) return;
          _viewId = id;
          widget.controller.attach(id);
          params.onPlatformViewCreated(id);
        });
        controller.create();
        return controller;
      },
    );
  }
}
