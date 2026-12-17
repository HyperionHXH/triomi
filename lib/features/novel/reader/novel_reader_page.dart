import 'dart:async';
import 'dart:io' show IOException;
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:scrollable_positioned_list/scrollable_positioned_list.dart';

import '../../../core/models/chapter.dart';
import '../../../core/models/media_item.dart';
import '../../../core/models/media_type.dart';
import '../../../core/platform/platform_channel.dart';
import '../../../core/source/source_api.dart';
import '../../../core/source/source_providers.dart';
import '../../../core/storage/preferences.dart';
import '../../../core/text/zh_converter.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/image_viewer.dart';
import '../../../core/widgets/source_network_image.dart';
import '../../downloads/data/download_providers.dart';
import '../../library/data/library_providers.dart';
import '../../library/data/library_repository.dart';
import '../../reader/windows_reader_fullscreen.dart';
import '../../tracking/data/tracking_providers.dart';
import '../data/lk/lk_source.dart';
import '../local/local_novel_image.dart';
import '../local/local_novel_library.dart';
import 'chapter_font.dart';
import 'novel_blocks.dart';
import 'novel_reader_settings.dart';
import 'novel_search.dart';
import 'user_font_store.dart';

/// 小说阅读器入参：作品 + 目录 + 从第几章开始。
class NovelReaderArgs {
  const NovelReaderArgs({
    required this.item,
    required this.chapters,
    required this.initialIndex,
    this.localBook,
  });

  final MediaItem item;
  final List<Chapter> chapters;
  final int initialIndex;
  final LocalNovelBook? localBook;
}

/// 上一章的正文快照：搜索跳回原章节时无需重新请求来源，离线也能返回。
class _ChapterSnapshot {
  const _ChapterSnapshot({
    required this.index,
    required this.blocks,
    required this.raw,
    required this.sourceFont,
  });

  final int index;
  final List<ReaderBlock> blocks;
  final ({String html, String text}) raw;
  final String? sourceFont;
}

/// 搜索跳转前的阅读位置（章节 + 精确字符锚点）。
class _ReaderSearchOrigin {
  const _ReaderSearchOrigin({
    required this.chapterIndex,
    required this.position,
  });

  final int chapterIndex;
  final double position;
}

/// 小说阅读器：横向、卡片、纵向翻页与连续滚动，共享正文位置。
class NovelReaderPage extends ConsumerStatefulWidget {
  const NovelReaderPage({super.key, required this.args});

  final NovelReaderArgs args;

  @override
  ConsumerState<NovelReaderPage> createState() => _NovelReaderPageState();
}

class _NovelReaderPageState extends ConsumerState<NovelReaderPage>
    with WidgetsBindingObserver, SingleTickerProviderStateMixin {
  late final LibraryRepository _libraryRepository;

  /// dispose 里不能用 ref：进度上报器同样提前取出。
  ProgressReporter? _trackingReporter;
  late NovelReaderSettings _settings;
  late int _chapterIndex;

  bool _loading = true;
  String? _error;
  bool _locked = false;

  List<ReaderBlock> _blocks = const <ReaderBlock>[];

  /// 来源下发的正文必需字体（轻书架 B7）：有它就必须用它渲染，否则字形是错的。
  String? _sourceFont;
  List<ReaderPage> _pages = const <ReaderPage>[];
  String? _layoutKey;

  /// 本章原始正文（繁简切换时重转换用，不重新请求网络）。
  ({String html, String text})? _rawContent;

  int _pageIndex = 0;
  final FocusNode _focusNode = FocusNode(debugLabel: 'Novel reader');
  final ItemScrollController _itemScroll = ItemScrollController();
  final ScrollOffsetController _scrollOffset = ScrollOffsetController();
  final ItemPositionsListener _positions = ItemPositionsListener.create();
  double _scrollViewportHeight = 0;
  bool _routeCurrent = true;
  Timer? _wheelInertiaTimer;
  int _wheelDirection = 0;
  int _requestSeq = 0;
  double? _resumePosition;
  bool _restoring = true;
  bool _disposing = false;
  Future<void> _saveQueue = Future<void>.value();

  bool _chromeVisible = false;
  late final AnimationController _pageMotion;
  double _pageExtent = 1;
  Size _pageViewport = Size.zero;
  bool _tapMoved = false;
  Offset _tapOrigin = Offset.zero;
  Key _scrollChapterKey = UniqueKey();
  double _scrollOvershoot = 0;
  final _localChapters = <int, Future<_LocalChapterBody>>{};
  final _localPositions = <int, double>{};
  bool get _verticalPaging => _settings.mode == NovelReadingMode.vertical;
  double? _lastScrollContentWidth;
  int _scrollResizeToken = 0;
  late final WindowsReaderFullscreen _windowFullscreen;
  bool _pageAnimating = false;
  bool _switchingChapter = false;
  Timer? _saveDebounce;
  bool _keepScreenOn = false;
  final _screenOwner = 'novel-${UniqueKey()}';
  bool _scrollUpdateScheduled = false;
  double? _publishedScrollPosition;
  int? _publishedScrollPercent;

  /// 搜索跳转前的阅读位置；非空时提供「返回原处」。
  _ReaderSearchOrigin? _searchReturn;
  String _lastSearchQuery = '';

  /// 最近几章的正文快照：搜索跳转后返回原章节不必重新取正文（也不联网）。
  final _chapterSnapshots = <int, _ChapterSnapshot>{};

  void _rememberChapter(_ChapterSnapshot snapshot) {
    // Keep the first search origin available even after several more jumps.
    _chapterSnapshots.remove(snapshot.index);
    if (_chapterSnapshots.length >= 3) {
      final origin = _searchReturn?.chapterIndex;
      _chapterSnapshots.remove(
        _chapterSnapshots.keys.firstWhere((i) => i != origin),
      );
    }
    _chapterSnapshots[snapshot.index] = snapshot;
  }

  bool get _isWindows =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.windows;

  bool get _hasReadableContent =>
      !_loading && _error == null && !_locked && _blocks.isNotEmpty;

  MediaItem get _item => widget.args.item;
  List<Chapter> get _chapters => widget.args.chapters;
  Chapter get _chapter => _chapters[_chapterIndex];
  LocalNovelBook? get _localBook => widget.args.localBook;

  @override
  void initState() {
    super.initState();
    _windowFullscreen = WindowsReaderFullscreen(
      onChanged: () {
        if (mounted) setState(() {});
      },
      onError: () => _toast('全屏切换失败，请重试'),
    );
    _pageMotion = AnimationController.unbounded(vsync: this);
    WidgetsBinding.instance.addObserver(this);
    _positions.itemPositions.addListener(_onScrollPositionsChanged);
    _libraryRepository = ref.read(libraryRepositoryProvider);
    if (_localBook == null) {
      _trackingReporter = ref.read(progressReporterProvider);
    }
    _chapterIndex = widget.args.initialIndex.clamp(
      0,
      widget.args.chapters.length - 1,
    );
    _settings = NovelReaderSettings.load(ref.read(preferencesProvider));
    // 屏幕常亮（阅读期间），退出时关闭。
    _keepScreenOn = _settings.keepScreenOn;
    if (_keepScreenOn) {
      unawaited(platformChannel.setKeepScreenOn(true, owner: _screenOwner));
    }
    // 屏幕方向（B4）：进入锁定，退出恢复跟随系统。
    unawaited(_applyOrientation(_settings.orientation));
    // 自定义字体先进引擎（幂等），正文样式才能立刻生效。
    unawaited(
      UserFontStore.instance.ensureLoaded().then((_) {
        if (mounted && _settings.fontFamily != null) setState(() {});
      }),
    );
    unawaited(_load());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final current = ModalRoute.isCurrentOf(context) ?? true;
    final restored = !_routeCurrent && current;
    _routeCurrent = current;
    if (!current) {
      _wheelInertiaTimer?.cancel();
      _wheelDirection = 0;
    } else if (restored) {
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => _restoreReaderFocus(),
      );
    }
  }

  @override
  void dispose() {
    _disposing = true;
    _wheelInertiaTimer?.cancel();
    _windowFullscreen.dispose();
    _focusNode.dispose();
    _pageMotion.dispose();
    WidgetsBinding.instance.removeObserver(this);
    _positions.itemPositions.removeListener(_onScrollPositionsChanged);
    _saveDebounce?.cancel();
    // dispose 里不能用 ref；仓储已在 initState 里取出。
    unawaited(_persistProgress(commit: true));
    if (_keepScreenOn) {
      unawaited(platformChannel.setKeepScreenOn(false, owner: _screenOwner));
    }
    if (!_isWindows) {
      unawaited(SystemChrome.setPreferredOrientations(<DeviceOrientation>[]));
    }
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!kIsWeb &&
        defaultTargetPlatform == TargetPlatform.windows &&
        _keepScreenOn) {
      final visible =
          state == AppLifecycleState.resumed ||
          state == AppLifecycleState.inactive;
      unawaited(platformChannel.setKeepScreenOn(visible, owner: _screenOwner));
    }
    if (state != AppLifecycleState.resumed) {
      unawaited(_persistProgress(commit: true));
    }
  }

  void _onScrollPositionsChanged() {
    if (!mounted ||
        _disposing ||
        _settings.mode != NovelReadingMode.scroll ||
        !_hasReadableContent ||
        _scrollUpdateScheduled) {
      return;
    }
    if (_publishedScrollPosition == _readingPosition &&
        _publishedScrollPercent == _percent) {
      return;
    }
    _scrollUpdateScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scrollUpdateScheduled = false;
      if (!mounted ||
          _disposing ||
          _settings.mode != NovelReadingMode.scroll ||
          !_hasReadableContent) {
        return;
      }
      _publishedScrollPosition = _readingPosition;
      _publishedScrollPercent = _percent;
      if (_chromeVisible) setState(() {});
      _saveDebounce?.cancel();
      _saveDebounce = Timer(const Duration(seconds: 1), () {
        unawaited(_persistProgress(commit: false));
      });
    });
    WidgetsBinding.instance.scheduleFrame();
  }

  /// 应用屏幕方向（B4）；空列表 = 跟随系统。Windows 不锁定屏幕方向。
  Future<void> _applyOrientation(ReaderOrientation orientation) async {
    if (_isWindows) return;
    await SystemChrome.setPreferredOrientations(switch (orientation) {
      ReaderOrientation.system => <DeviceOrientation>[],
      ReaderOrientation.portrait => <DeviceOrientation>[
        DeviceOrientation.portraitUp,
        DeviceOrientation.portraitDown,
      ],
      ReaderOrientation.landscape => <DeviceOrientation>[
        DeviceOrientation.landscapeLeft,
        DeviceOrientation.landscapeRight,
      ],
    });
  }

  // ---------------------------------------------------------------- 加载

  /// 繁简转换器（首次加载章节时初始化）。
  ZhConverter? _zh;

  /// 按当前繁简设置转换文本；转换器未就绪时原样返回。
  String _localized(String text) {
    final zh = _zh;
    if (zh == null) return text;
    return zh.convert(text, _settings.zhMode);
  }

  /// 繁简设置变化后用缓存的原始正文重转换（不重新请求网络）。
  Future<void> _reconvert() async {
    final raw = _rawContent;
    if (raw == null) return;
    if (_settings.zhMode != ZhConversionMode.off) {
      _zh ??= await ZhConverter.instance();
    }
    final blocks = ReaderContentParser.parse(
      bodyHtml: _localized(raw.html),
      bodyText: _localized(raw.text),
      preserveEmphasis: _localBook != null,
    );
    if (mounted) {
      setState(() {
        _blocks = blocks;
        _layoutKey = null;
      });
    }
  }

  Future<_LocalChapterBody> _localChapter(int index) {
    return _localChapters.putIfAbsent(index, () async {
      final mode = _settings.zhMode;
      final converter = mode == ZhConversionMode.off
          ? null
          : _zh ??= await ZhConverter.instance();
      final content = await _localBook!.readChapter(_chapters[index]);
      final raw = (html: content.html ?? '', text: content.text ?? '');
      if (raw.html.trim().isEmpty && raw.text.trim().isEmpty) {
        throw const FormatException('本章没有正文');
      }
      final blocks = await compute(_parseLocalChapter, (raw, converter, mode));
      return (raw: raw, blocks: blocks);
    });
  }

  void _preloadLocalNeighbors(int index) {
    if (_localBook == null) return;
    _localChapters.removeWhere((other, _) => (other - index).abs() > 1);
    // Prefer forward reading. Keep the previous chapter if it was just read.
    final adjacent = index + 1;
    if (adjacent >= _chapters.length) return;
    final pending = _localChapter(adjacent);
    unawaited(
      pending.then<void>(
        (_) {},
        onError: (Object _, StackTrace _) {
          if (identical(_localChapters[adjacent], pending)) {
            _localChapters.remove(adjacent);
          }
        },
      ),
    );
  }

  Future<void> _load({
    int? target,
    bool fromEnd = false,
    double? position,
  }) async {
    _pageMotion.value = 0;
    final seq = ++_requestSeq;
    final index = target ?? _chapterIndex;
    final chapter = _chapters[index];
    final keepBody =
        _localBook != null && target != null && _hasReadableContent;
    _saveDebounce?.cancel();
    final snapshot = position == null ? null : _chapterSnapshots[index];
    if (snapshot != null && !chapter.locked) {
      setState(() {
        _chapterIndex = index;
        _blocks = snapshot.blocks;
        _rawContent = snapshot.raw;
        _sourceFont = snapshot.sourceFont;
        _pages = const <ReaderPage>[];
        _layoutKey = null;
        _loading = false;
        _locked = false;
        _error = null;
        _restoring = true;
        _resumePosition = position;
        _lastScrollContentWidth = null;
        _scrollChapterKey = UniqueKey();
        _scrollOvershoot = 0;
        ++_scrollResizeToken;
        _pageIndex = 0;
      });
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || seq != _requestSeq) return;
        _finishRestore(seq);
        _preloadLocalNeighbors(index);
      });
      return;
    }
    void resetChapter() {
      _chapterIndex = index;
      _restoring = true;
      _resumePosition = null;
      _lastScrollContentWidth = null;
      _scrollChapterKey = UniqueKey();
      _scrollOvershoot = 0;
      ++_scrollResizeToken;
      _error = null;
      _locked = chapter.locked;
      _blocks = const <ReaderBlock>[];
      _pages = const <ReaderPage>[];
      _layoutKey = null;
      _rawContent = null;
      _pageIndex = 0;
    }

    if (!keepBody) {
      setState(() {
        resetChapter();
        _loading = !chapter.locked;
      });
    }
    if (chapter.locked) return;

    try {
      final saved = fromEnd
          ? null
          : position ??
                _localPositions[index] ??
                await _libraryRepository.chapterPositionOf(
                  _item.sourceId,
                  _item.remoteId,
                  chapter.remoteId,
                );
      if (!mounted || seq != _requestSeq) return;
      if (_localBook != null) {
        if (target == null) {
          _localChapters.removeWhere((key, _) => key == index);
        }
        final body = await _localChapter(index);
        if (!mounted || seq != _requestSeq) return;
        setState(() {
          if (keepBody) resetChapter();
          _rawContent = body.raw;
          _blocks = body.blocks;
          _resumePosition =
              saved ?? (fromEnd ? body.blocks.length.toDouble() : 0);
          _loading = false;
        });
        _rememberChapter(
          _ChapterSnapshot(
            index: index,
            blocks: body.blocks,
            raw: body.raw,
            sourceFont: _sourceFont,
          ),
        );
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted || seq != _requestSeq) return;
          _finishRestore(seq);
          _preloadLocalNeighbors(index);
        });
        return;
      }
      final ChapterContent content;
      final downloaded = await ref
          .read(downloadRepositoryProvider)
          .localChapterContent(chapter.sourceId, chapter.remoteId);
      if (!mounted || seq != _requestSeq) return;
      if (downloaded != null && !downloaded.isEmpty) {
        content = downloaded;
      } else {
        final snapshot = await ref.read(sourcesProvider.future);
        if (!mounted || seq != _requestSeq) return;
        final entry = snapshot.entries
            .where((candidate) => candidate.descriptor.id == _item.sourceId)
            .firstOrNull;
        if (entry == null || !entry.enabled) {
          throw StateError('来源已停用或移除，本章没有本地缓存');
        }
        final provider = entry.source;
        if (provider is! ContentProvider) {
          throw StateError('来源没有提供正文能力');
        }
        content = await provider.content(chapter);
      }
      if (!mounted || seq != _requestSeq) return;
      final raw = (html: content.html ?? '', text: content.text ?? '');
      if (raw.html.trim().isEmpty && raw.text.trim().isEmpty) {
        throw StateError('本章没有取到正文，请重试或切换来源');
      }
      _rawContent = raw;
      if (content.fontFamily != null &&
          content.fontData == null &&
          downloaded != null) {
        throw StateError('旧下载缺少章节专用字体，请联网重新下载后阅读');
      }
      _sourceFont = content.fontData == null
          ? content.fontFamily
          : await ChapterFont.register(content.fontData!);
      if (_settings.zhMode != ZhConversionMode.off) {
        _zh ??= await ZhConverter.instance();
      }
      if (!mounted || seq != _requestSeq) return;
      final blocks = ReaderContentParser.parse(
        bodyHtml: _localized(raw.html),
        bodyText: _localized(raw.text),
      );
      if (mounted) {
        setState(() {
          _blocks = blocks;
          _resumePosition = saved ?? (fromEnd ? blocks.length.toDouble() : 0);
          _loading = false;
        });
        _rememberChapter(
          _ChapterSnapshot(
            index: index,
            blocks: blocks,
            raw: raw,
            sourceFont: _sourceFont,
          ),
        );
      }
      // 章节打开即记历史；进度回传（登录来源）尽力而为。
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || seq != _requestSeq) return;
        _finishRestore(seq);
      });
    } catch (error) {
      if (mounted && seq == _requestSeq) {
        _localChapters.removeWhere((key, _) => key == index);
        if (keepBody) {
          _toast('无法打开章节：$error');
        } else {
          setState(() {
            _loading = false;
            _error = '$error';
          });
        }
      }
    }
  }

  void _finishRestore(int seq) {
    if (!mounted || seq != _requestSeq) return;
    if (_settings.mode == NovelReadingMode.scroll &&
        _resumePosition != null &&
        _blocks.isNotEmpty) {
      unawaited(_finishScrollRestore(seq, _resumePosition!));
    } else {
      _restoring = false;
      unawaited(_persistProgress(commit: true));
    }
  }

  Future<void> _finishScrollRestore(int seq, double saved) async {
    final token = ++_scrollResizeToken;
    bool current() =>
        mounted && seq == _requestSeq && token == _scrollResizeToken;
    final binding = WidgetsBinding.instance;
    // PositionedList publishes positions after layout. Wait for the freshly
    // mounted chapter, then wait again after applying its fractional anchor.
    binding.scheduleFrame();
    await binding.endOfFrame;
    if (!current()) return;
    if (_itemScroll.isAttached) {
      final index = saved.floor().clamp(0, _blocks.length - 1);
      final fraction = saved >= _blocks.length ? 0.0 : saved - index;
      _restoreScrollAnchor(index + fraction, token);
      await binding.endOfFrame;
      await binding.endOfFrame;
      if (!current()) return;
    }
    _resumePosition = null;
    _restoring = false;
    await _persistProgress(commit: false);
  }

  TextStyle _paragraphStyle(BuildContext context) =>
      _withSourceFont(_settings.paragraphStyle(context));

  TextStyle _headingStyle(BuildContext context) =>
      _withSourceFont(_settings.headingStyle(context));

  TextStyle _withSourceFont(TextStyle style) {
    final font =
        _sourceFont ?? UserFontStore.instance.renderFamily(style.fontFamily);
    if (font == style.fontFamily) return style;
    return style.copyWith(fontFamily: font ?? '');
  }

  Future<void> _unlock() async {
    try {
      final snapshot = await ref.read(sourcesProvider.future);
      final entry = snapshot.entries
          .where((candidate) => candidate.descriptor.id == _item.sourceId)
          .firstOrNull;
      final provider = entry?.source;
      if (provider is! ChapterUnlockProvider) {
        _toast('该来源不支持自动解锁，请到站点完成购买');
        return;
      }
      await provider.unlockChapter(_chapter);
      if (!mounted) return;
      _toast('解锁成功');
      setState(() => _locked = false);
      await _load();
    } catch (error) {
      _toast('解锁失败：$error');
    }
  }

  // ---------------------------------------------------------------- 进度

  void _scheduleSave() {
    if (_localBook == null) unawaited(_persistProgress(commit: false));
    _saveDebounce?.cancel();
    _saveDebounce = Timer(const Duration(seconds: 3), () {
      unawaited(_persistProgress(commit: false));
    });
  }

  Future<void> _persistProgress({required bool commit}) {
    if (_loading ||
        _error != null ||
        _locked ||
        _restoring ||
        _blocks.isEmpty) {
      return Future<void>.value();
    }
    final percent = _percent.clamp(0, 100);
    final complete = _atExactEnd;
    final chapter = _chapter;
    final position = _readingPosition;
    if (_localBook != null) _localPositions[_chapterIndex] = position;
    final paragraph = _progressParagraph;
    final totalUnits = _blocks.length.toDouble();
    final sourceFuture = _localBook == null && commit && mounted && !_disposing
        ? ref.read(sourcesProvider.future)
        : null;
    return _saveQueue = _saveQueue.then((_) async {
      try {
        await _libraryRepository.updateProgress(
          sourceId: _item.sourceId,
          remoteId: _item.remoteId,
          chapterNumber: chapter.number ?? (chapter.sortIndex + 1).toDouble(),
        );
        await _libraryRepository.recordHistory(
          sourceId: _item.sourceId,
          remoteId: _item.remoteId,
          chapter: chapter,
          position: position,
          isComplete: complete,
          totalUnits: totalUnits,
        );
        // 进度上报（追踪服务）：尽力而为，失败不影响阅读。
        unawaited(
          _trackingReporter?.report(
                sourceId: _item.sourceId,
                remoteId: _item.remoteId,
                chapterNumber:
                    chapter.number ?? (chapter.sortIndex + 1).toDouble(),
                type: MediaType.novel,
              ) ??
              Future<void>.value(),
        );
        if (mounted && !_disposing) {
          if (_localBook == null) ref.invalidate(libraryByTypeProvider);
          ref.invalidate(historyProvider);
          ref.invalidate(historyByTypeProvider);
        }
        // 登录来源（如轻之国度）同步进度到站点。
        if (sourceFuture != null) {
          unawaited(() async {
            try {
              final snapshot = await sourceFuture;
              final provider = snapshot.entries
                  .where((e) => e.descriptor.id == _item.sourceId)
                  .firstOrNull
                  ?.source;
              if (provider is LkSource && provider.isLoggedIn) {
                await provider.syncProgress(
                  item: _item,
                  chapter: chapter,
                  paragraphIndex: paragraph,
                  percent: percent,
                );
              }
            } catch (_) {
              /* Remote sync must not block local persistence. */
            }
          }());
        }
      } catch (_) {
        // 进度写失败不打断阅读。
      }
    });
  }

  double get _readingPosition {
    if (_settings.mode == NovelReadingMode.scroll) {
      final visible =
          _positions.itemPositions.value
              .where((p) => p.itemTrailingEdge > 0 && p.itemLeadingEdge < 1)
              .toList()
            ..sort((a, b) => a.index.compareTo(b.index));
      if (visible.isEmpty) return _resumePosition ?? 0;
      final p = visible.first;
      final height = p.itemTrailingEdge - p.itemLeadingEdge;
      final fraction = height <= 0
          ? 0.0
          : (-p.itemLeadingEdge / height).clamp(0.0, 0.999999);
      return p.index + fraction;
    }
    if (_pages.isEmpty) return _resumePosition ?? 0;
    final page = _pages[_pageIndex.clamp(0, _pages.length - 1)];
    return page.elements.isEmpty
        ? 0
        : readerElementPosition(page.elements.first, _blocks);
  }

  /// 当前读到第几个排版块（进度回传用段落下标）。
  int get _progressParagraph {
    if (_blocks.isEmpty) return 0;
    if (_settings.mode == NovelReadingMode.scroll) {
      return _readingPosition.floor().clamp(0, _blocks.length - 1);
    }
    if (_pages.isEmpty) return 0;
    final page = _pages[_pageIndex.clamp(0, _pages.length - 1)];
    return page.elements.isEmpty ? 0 : page.elements.first.blockIndex;
  }

  /// Exact end, not a rounded percentage: the last layout block is fully
  /// visible, or the final paged page is reached.
  bool get _atExactEnd {
    if (_blocks.isEmpty) return false;
    if (_settings.mode == NovelReadingMode.scroll) {
      return _positions.itemPositions.value.any(
        (position) =>
            position.index == _blocks.length - 1 &&
            position.itemTrailingEdge <= 1 &&
            position.itemTrailingEdge > 0,
      );
    }
    return _pages.isNotEmpty && _pageIndex >= _pages.length - 1;
  }

  int get _percent {
    if (_settings.mode == NovelReadingMode.scroll) {
      if (_atExactEnd) return 100;
      return _blocks.isEmpty
          ? 0
          : (_readingPosition / _blocks.length * 100).round().clamp(0, 100);
    }
    if (_pages.isEmpty) return 100;
    return ((_pageIndex + 1) / _pages.length * 100).round().clamp(0, 100);
  }

  // ---------------------------------------------------------------- 翻页/章节

  void _turnPage(int delta) {
    if (!_hasReadableContent ||
        _pages.isEmpty ||
        _pageAnimating ||
        _switchingChapter) {
      return;
    }
    final target = _pageIndex + delta;
    if (target < 0 || target >= _pages.length) {
      // MixN changes chapters at the edge, without animating a blank page.
      _commitPageTurn(delta);
      return;
    }
    unawaited(_settlePageTurn(delta));
  }

  Future<void> _settlePageTurn(int delta) async {
    if (_pageAnimating) return;
    _pageAnimating = true;
    try {
      await _pageMotion
          .animateTo(
            delta == 0 ? 0 : -delta * _pageExtent,
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOutCubic,
          )
          .orCancel;
      if (!mounted) return;
      if (delta != 0) _commitPageTurn(delta);
      _pageMotion.value = 0;
    } on TickerCanceled {
      // Leaving the reader cancels the turn without committing a new position.
    } finally {
      _pageAnimating = false;
    }
  }

  void _commitPageTurn(int delta) {
    final target = _pageIndex + delta;
    if (target < 0) {
      unawaited(_switchChapter(-1, fromEnd: true));
      return;
    }
    if (target >= _pages.length) {
      unawaited(_switchChapter(1));
      return;
    }
    setState(() {
      _pageIndex = target;
    });
    _scheduleSave();
  }

  Future<void> _switchChapter(int delta, {bool fromEnd = false}) async {
    if (_switchingChapter || (_restoring && _hasReadableContent)) return;
    final target = _chapterIndex + delta;
    if (target < 0 || target >= _chapters.length) {
      _toast(delta > 0 ? '已经是最后一章' : '已经是第一章');
      return;
    }
    await _openChapter(target, fromEnd: fromEnd);
  }

  /// 打开指定章节；[position] 为精确字符锚点（搜索跳转用）。
  Future<void> _openChapter(
    int target, {
    double? position,
    bool fromEnd = false,
  }) async {
    if (_switchingChapter) return;
    if (target < 0 || target >= _chapters.length) return;
    _switchingChapter = true;
    try {
      final saving = _persistProgress(commit: false);
      if (_localBook == null) await saving;
      if (!mounted) return;
      await _load(target: target, fromEnd: fromEnd, position: position);
    } finally {
      _switchingChapter = false;
    }
  }

  void _toast(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), duration: const Duration(seconds: 1)),
    );
  }

  bool _isEditing(FocusNode? node) {
    final focusContext = node?.context;
    return focusContext?.widget is EditableText ||
        focusContext?.findAncestorWidgetOfExactType<EditableText>() != null;
  }

  void _restoreReaderFocus() {
    if (!mounted || _disposing || !_routeCurrent) return;
    if (!_focusNode.hasFocus &&
        !_isEditing(FocusManager.instance.primaryFocus)) {
      _focusNode.requestFocus();
    }
  }

  Future<void> _popReader() async {
    await _windowFullscreen.restore();
    if (mounted) await Navigator.of(context).maybePop();
  }

  void _restoreScrollAnchor(double anchor, int token) {
    final index = anchor.floor().clamp(0, _blocks.length - 1);
    final fraction = (anchor - anchor.floor()).clamp(0.0, 0.999999);
    final item = _positions.itemPositions.value
        .where((p) => p.index == index)
        .firstOrNull;
    if (item != null) {
      _itemScroll.jumpTo(
        index: index,
        alignment: -fraction * (item.itemTrailingEdge - item.itemLeadingEdge),
      );
      return;
    }
    _itemScroll.jumpTo(index: index);
    if (fraction <= 0) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted ||
          _disposing ||
          token != _scrollResizeToken ||
          _settings.mode != NovelReadingMode.scroll ||
          !_itemScroll.isAttached) {
        return;
      }
      final target = _positions.itemPositions.value
          .where((p) => p.index == index)
          .firstOrNull;
      if (target != null) {
        _itemScroll.jumpTo(
          index: index,
          alignment:
              -fraction * (target.itemTrailingEdge - target.itemLeadingEdge),
        );
      }
    });
  }

  void _scrollByScreen(int direction) {
    if (!_hasReadableContent || !_itemScroll.isAttached) return;
    final viewport = _scrollViewportHeight > 0
        ? _scrollViewportHeight
        : MediaQuery.sizeOf(context).height;
    final distance = math.max(120.0, viewport * 0.9);
    unawaited(
      _scrollOffset.animateScroll(
        offset: direction * distance,
        duration: const Duration(milliseconds: 160),
        curve: Curves.easeOut,
      ),
    );
  }

  void _handlePagedPointerSignal(PointerSignalEvent event) {
    if (event is PointerScrollInertiaCancelEvent) {
      _wheelInertiaTimer?.cancel();
      _wheelDirection = 0;
      return;
    }
    if (event is! PointerScrollEvent ||
        kIsWeb ||
        defaultTargetPlatform != TargetPlatform.windows ||
        !_hasReadableContent ||
        _chromeVisible ||
        !_routeCurrent ||
        event.scrollDelta.dy == 0) {
      return;
    }
    GestureBinding.instance.pointerSignalResolver.register(event, (signal) {
      if (!mounted ||
          !_hasReadableContent ||
          _chromeVisible ||
          !_routeCurrent) {
        return;
      }
      final scroll = signal as PointerScrollEvent;
      final direction = scroll.scrollDelta.dy > 0 ? 1 : -1;
      if (_wheelInertiaTimer?.isActive == true &&
          _wheelDirection == direction) {
        _wheelInertiaTimer?.cancel();
        _wheelInertiaTimer = Timer(
          const Duration(milliseconds: 240),
          () => _wheelDirection = 0,
        );
        return;
      }
      if (_pageAnimating || _switchingChapter) return;
      _wheelDirection = direction;
      _wheelInertiaTimer?.cancel();
      _wheelInertiaTimer = Timer(
        const Duration(milliseconds: 240),
        () => _wheelDirection = 0,
      );
      _turnPage(direction);
    });
  }

  KeyEventResult _handleKey(FocusNode node, KeyEvent event) {
    if (!_routeCurrent || _isEditing(FocusManager.instance.primaryFocus)) {
      return KeyEventResult.ignored;
    }
    final key = event.logicalKey;
    if (key == LogicalKeyboardKey.escape) {
      if (event is! KeyDownEvent) return KeyEventResult.handled;
      if (_chromeVisible && _hasReadableContent) {
        setState(() => _chromeVisible = false);
        _restoreReaderFocus();
        return KeyEventResult.handled;
      }
      if (_windowFullscreen.isFullscreen) {
        unawaited(_windowFullscreen.setFullscreen(false));
        return KeyEventResult.handled;
      }
      unawaited(_popReader());
      return KeyEventResult.handled;
    }
    final hasModifier =
        HardwareKeyboard.instance.isControlPressed ||
        HardwareKeyboard.instance.isAltPressed ||
        HardwareKeyboard.instance.isMetaPressed;
    if (HardwareKeyboard.instance.isControlPressed &&
        key == LogicalKeyboardKey.keyF &&
        _hasReadableContent &&
        !_switchingChapter) {
      if (event is KeyDownEvent) unawaited(_showSearch());
      return KeyEventResult.handled;
    }
    if (!hasModifier &&
        _windowFullscreen.isSupported &&
        key == LogicalKeyboardKey.keyF) {
      if (event is KeyDownEvent) {
        unawaited(_windowFullscreen.toggle());
      }
      return KeyEventResult.handled;
    }
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }
    if (_chromeVisible || !_hasReadableContent || _switchingChapter) {
      return KeyEventResult.ignored;
    }
    if (hasModifier) {
      return KeyEventResult.ignored;
    }
    if (_settings.mode == NovelReadingMode.scroll) {
      if (key == LogicalKeyboardKey.arrowDown ||
          key == LogicalKeyboardKey.pageDown ||
          (key == LogicalKeyboardKey.space &&
              !HardwareKeyboard.instance.isShiftPressed)) {
        _scrollByScreen(1);
        return KeyEventResult.handled;
      }
      if (key == LogicalKeyboardKey.arrowUp ||
          key == LogicalKeyboardKey.pageUp ||
          (key == LogicalKeyboardKey.space &&
              HardwareKeyboard.instance.isShiftPressed)) {
        _scrollByScreen(-1);
        return KeyEventResult.handled;
      }
      return KeyEventResult.ignored;
    }
    // 音量键翻页：默认关（防误触），开启后接管系统音量键。
    if (_settings.volumeKeyTurn) {
      switch (key) {
        case LogicalKeyboardKey.audioVolumeDown:
          _turnPage(1);
          return KeyEventResult.handled;
        case LogicalKeyboardKey.audioVolumeUp:
          _turnPage(-1);
          return KeyEventResult.handled;
      }
    }
    switch (key) {
      case LogicalKeyboardKey.arrowRight ||
          LogicalKeyboardKey.arrowDown ||
          LogicalKeyboardKey.pageDown:
        _turnPage(1);
        return KeyEventResult.handled;
      case LogicalKeyboardKey.arrowLeft ||
          LogicalKeyboardKey.arrowUp ||
          LogicalKeyboardKey.pageUp:
        _turnPage(-1);
        return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  // ---------------------------------------------------------------- 搜索

  /// 搜索只在本地可用正文里进行：本地书直接读文件，在线作品只扫已下载章节，
  /// 绝不为了搜索去请求来源。
  ///
  /// [isCancelled] 让过期查询立刻停止扫描磁盘，而不是先做完再丢弃结果。
  Future<List<NovelSearchResult>> _searchOfflineBodies(
    String query, {
    bool Function()? isCancelled,
  }) async {
    bool cancelled() => isCancelled?.call() ?? false;
    final results = <NovelSearchResult>[];
    final book = _localBook;
    if (book != null) {
      if (_settings.zhMode != ZhConversionMode.off && _zh == null) {
        _zh = await ZhConverter.instance();
      }
      if (cancelled()) return results;
      return book.search(
        query,
        converter: _zh,
        mode: _settings.zhMode,
        isCancelled: cancelled,
      );
    }
    final repository = ref.read(downloadRepositoryProvider);
    final stored = await repository.novelChapterIdsWithContent(
      _item.sourceId,
      _item.remoteId,
    );
    if (cancelled()) return results;
    if (stored.isNotEmpty &&
        _settings.zhMode != ZhConversionMode.off &&
        _zh == null) {
      _zh = await ZhConverter.instance();
    }
    final converter = _zh;
    for (var index = 0; index < _chapters.length; index++) {
      if (cancelled()) return results;
      final chapter = _chapters[index];
      if (chapter.locked ||
          index == _chapterIndex ||
          !stored.contains(chapter.remoteId)) {
        continue;
      }
      final content = await repository.localChapterContent(
        chapter.sourceId,
        chapter.remoteId,
      );
      if (content == null || cancelled()) continue;
      results.addAll(
        searchNovelChapterContent(
          chapterIndex: index,
          chapterTitle: chapter.title,
          volumeTitle: chapter.volumeTitle,
          content: (html: content.html ?? '', text: content.text ?? ''),
          query: query,
          maxHits: (novelSearchMaxResults - results.length)
              .clamp(0, novelSearchMaxHits)
              .toInt(),
          converter: converter,
          mode: _settings.zhMode,
        ),
      );
      if (results.length >= novelSearchMaxResults) break;
    }
    // 刚读过的章节还在内存里：同样可以离线搜索，不必联网补取。
    for (final snapshot in _chapterSnapshots.values) {
      if (results.length >= novelSearchMaxResults) break;
      if (snapshot.index == _chapterIndex ||
          results.any((result) => result.chapterIndex == snapshot.index)) {
        continue;
      }
      final chapter = _chapters[snapshot.index];
      results.addAll(
        searchNovelBlocks(
          chapterIndex: snapshot.index,
          chapterTitle: chapter.title,
          volumeTitle: chapter.volumeTitle,
          blocks: snapshot.blocks,
          query: query,
          maxHits: (novelSearchMaxResults - results.length)
              .clamp(0, novelSearchMaxHits)
              .toInt(),
        ),
      );
    }
    results.sort(
      (a, b) => a.chapterIndex != b.chapterIndex
          ? a.chapterIndex.compareTo(b.chapterIndex)
          : a.position.compareTo(b.position),
    );
    return results;
  }

  Future<void> _showSearch() async {
    if (_switchingChapter) return;
    final jump = await showDialog<_SearchJump>(
      context: context,
      builder: (context) => _SearchDialog(
        chapters: _chapters,
        currentIndex: _chapterIndex,
        currentBlocks: _blocks,
        initialQuery: _lastSearchQuery,
        searchBodies: _searchOfflineBodies,
      ),
    );
    if (!mounted || jump == null || _switchingChapter) return;
    _lastSearchQuery = jump.query;
    await _jumpToSearchResult(jump.result);
  }

  Future<void> _jumpToSearchResult(NovelSearchResult result) async {
    if (result.chapterIndex < 0 || result.chapterIndex >= _chapters.length) {
      return;
    }
    // 第一次跳转记下原阅读位置；之后再跳仍返回同一处。
    final origin =
        _searchReturn ??
        _ReaderSearchOrigin(
          chapterIndex: _chapterIndex,
          position: _readingPosition,
        );
    if (!mounted) return;
    setState(() => _searchReturn = origin);
    if (result.chapterIndex == _chapterIndex) {
      _seekToPosition(result.position);
      return;
    }
    await _openChapter(result.chapterIndex, position: result.position);
  }

  Future<void> _returnToSearchOrigin() async {
    final origin = _searchReturn;
    if (origin == null || _switchingChapter) return;
    if (!mounted) return;
    if (origin.chapterIndex == _chapterIndex && _hasReadableContent) {
      setState(() => _searchReturn = null);
      _seekToPosition(origin.position);
      return;
    }
    await _openChapter(origin.chapterIndex, position: origin.position);
    // 原章节打不开（锁定、来源不可用）时保留锚点，用户可以重试。
    if (!mounted || !_hasReadableContent) return;
    if (_chapterIndex == origin.chapterIndex) {
      setState(() => _searchReturn = null);
    }
  }

  /// 在当前章内跳到字符锚点：滚动模式精确滚动，翻页模式定位到所在页。
  void _seekToPosition(double position) {
    if (_settings.mode == NovelReadingMode.scroll) {
      final token = ++_scrollResizeToken;
      if (_itemScroll.isAttached && _blocks.isNotEmpty) {
        _restoreScrollAnchor(position, token);
        _scheduleSave();
      } else {
        setState(() {
          _resumePosition = position;
          _scrollChapterKey = UniqueKey();
        });
      }
      return;
    }
    if (_pages.isEmpty) {
      setState(() {
        _resumePosition = position;
        _layoutKey = null;
      });
      return;
    }
    final page = readerPageForPosition(
      _pages,
      _blocks,
      position,
    ).clamp(0, _pages.length - 1);
    setState(() => _pageIndex = page);
    _scheduleSave();
  }

  // ---------------------------------------------------------------- 设置

  Future<void> _showSettings({bool textOnly = false}) async {
    if (_switchingChapter) return;
    final updated = await showDialog<NovelReaderSettings>(
      context: context,
      builder: (context) => _SettingsSheet(
        settings: _settings,
        textOnly: textOnly,
        sourceFontRequired: _sourceFont != null,
      ),
    );
    if (!mounted || updated == null || _switchingChapter) return;
    final anchor = _readingPosition;
    _pageMotion.value = 0;
    final modeChanged = updated.mode != _settings.mode;
    final zhChanged = updated.zhMode != _settings.zhMode;
    if (updated.orientation != _settings.orientation) {
      unawaited(_applyOrientation(updated.orientation));
    }
    if (updated.keepScreenOn != _keepScreenOn) {
      _keepScreenOn = updated.keepScreenOn;
      unawaited(
        platformChannel.setKeepScreenOn(_keepScreenOn, owner: _screenOwner),
      );
    }
    setState(() {
      _resumePosition = anchor;
      _scrollChapterKey = UniqueKey();
      _settings = updated;
      _layoutKey = null;
      _restoring = true;
    });
    if (modeChanged && updated.mode == NovelReadingMode.scroll) _pageIndex = 0;
    // 先重转换再落盘：设置变更立即生效，持久化是尽力而为的收尾。
    if (zhChanged) {
      _localChapters.clear();
      _chapterSnapshots.clear();
      await _reconvert();
      if (mounted) _preloadLocalNeighbors(_chapterIndex);
    }
    if (!mounted) return;
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _finishRestore(_requestSeq),
    );
    unawaited(updated.save(ref.read(preferencesProvider)));
    // 分页结果随样式变化重建；滚动模式无需处理。
    setState(() {});
  }

  // ---------------------------------------------------------------- UI

  @override
  Widget build(BuildContext context) {
    final readerTheme = Theme.of(context).copyWith(
      colorScheme: ColorScheme.fromSeed(
        seedColor: _settings.theme.foreground,
        brightness: _settings.theme == NovelTheme.dark
            ? Brightness.dark
            : Brightness.light,
      ),
      textTheme: Theme.of(context).textTheme.apply(
        bodyColor: _settings.theme.foreground,
        displayColor: _settings.theme.foreground,
      ),
    );
    return PopScope(
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) unawaited(_windowFullscreen.restore());
      },
      child: Theme(
        data: readerTheme,
        child: Scaffold(
          backgroundColor: _settings.theme.background,
          body: SafeArea(
            child: Focus(
              focusNode: _focusNode,
              autofocus: true,
              onKeyEvent: _handleKey,
              child: Stack(
                children: <Widget>[
                  _buildBody(),
                  if (_searchReturn != null) _buildReturnToOrigin(),
                  if (_chromeVisible || !_hasReadableContent) _buildChrome(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// 搜索跳转后的一键返回：小圆角按钮，正文与控制栏都不遮挡阅读。
  Widget _buildReturnToOrigin() => Positioned(
    right: 12,
    bottom: _chromeVisible ? 76 : 20,
    child: Material(
      color: _settings.theme.foreground.withValues(alpha: 0.08),
      borderRadius: const BorderRadius.all(Radius.circular(20)),
      child: InkWell(
        borderRadius: const BorderRadius.all(Radius.circular(20)),
        onTap: () => unawaited(_returnToSearchOrigin()),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.undo,
                size: 16,
                color: _settings.theme.foreground.withValues(alpha: 0.8),
              ),
              const SizedBox(width: 4),
              Text(
                '返回原处',
                style: TextStyle(
                  fontSize: 13,
                  color: _settings.theme.foreground.withValues(alpha: 0.8),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );

  Widget _buildBody() {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null) {
      return _ErrorView(message: _error!, onRetry: _load);
    }
    if (_locked) {
      return _LockedView(
        chapterTitle: _chapter.title,
        volumeTitle: _chapter.volumeTitle,
        onUnlock: _unlock,
      );
    }
    if (_blocks.isEmpty) {
      return const Center(child: Text('本章没有内容'));
    }
    if (_settings.mode == NovelReadingMode.scroll) {
      return _buildScrollView();
    }
    return _buildPagedView();
  }

  /// 页码行的高度（与下方渲染保持一致，否则分页会多放一行导致溢出）。
  static const double _pageIndicatorHeight = 22;

  Widget _buildPagedView() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final bodyLayout = novelBodyLayout(
          viewportWidth: constraints.maxWidth,
          pageMargin: _settings.pageMargin,
          isWindows: _isWindows,
        );
        final contentWidth = bodyLayout.contentWidth;
        final contentHeight =
            constraints.maxHeight -
            _settings.pageMargin * 2 -
            _pageIndicatorHeight;
        if (contentHeight <= 0) return const SizedBox.shrink();
        // 分页很贵（TextPainter 逐段排版）：按布局键缓存，键不变不重排。
        final layoutKey =
            '$_chapterIndex|${_settings.mode}|'
            '${_settings.fontSize}|${_settings.lineHeight}|${_settings.pageMargin}|'
            '${_settings.paragraphSpacing}|'
            '${_settings.zhMode.name}|${UserFontStore.instance.renderFamily(_settings.fontFamily) ?? 'default'}|'
            '${_sourceFont ?? 'default'}|'
            '${contentWidth.round()}x${contentHeight.round()}';
        if (_layoutKey != layoutKey) {
          final hadLayout = _layoutKey != null;
          final anchor = _resumePosition ?? _readingPosition;
          // A resize/reflow keeps the committed character anchor, not a
          // partially animated target measured against the old viewport.
          if (_pageMotion.value != 0 || _pageMotion.isAnimating) {
            _pageMotion.value = 0;
          }
          _layoutKey = layoutKey;
          _pages = paginateReaderBlocks(
            _blocks,
            PaginationStyle(
              paragraphStyle: _paragraphStyle(context),
              headingStyle: _headingStyle(context),
              pageWidth: contentWidth,
              pageHeight: contentHeight,
              spacing: _settings.paragraphGap,
            ),
          );
          _pageIndex = readerPageForPosition(_pages, _blocks, anchor);
          _resumePosition = null;
          if (_pageIndex >= _pages.length) {
            _pageIndex = _pages.isEmpty ? 0 : _pages.length - 1;
          }
          if (_pageIndex < 0) _pageIndex = 0;
          if (hadLayout && _chromeVisible) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted && !_disposing) setState(() {});
            });
          }
        }

        if (_pages.isEmpty) {
          return const Center(child: Text('本章没有内容'));
        }
        final current = _pageIndex.clamp(0, _pages.length - 1);
        _pageViewport = constraints.biggest;
        _pageExtent = _verticalPaging ? contentHeight : contentWidth;
        final previous = current > 0 ? _pageContent(current - 1) : null;
        final next = current + 1 < _pages.length
            ? _pageContent(current + 1)
            : null;
        final body = _pageContent(current);
        final card = _settings.mode == NovelReadingMode.card;
        final background = _settings.theme.background;
        Offset translation(double value) =>
            _verticalPaging ? Offset(0, value) : Offset(value, 0);
        return Listener(
          onPointerDown: _startBodyPointer,
          onPointerMove: _moveBodyPointer,
          onPointerSignal: _handlePagedPointerSignal,
          onPointerCancel: (_) => _cancelPageDrag(),
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            dragStartBehavior: DragStartBehavior.down,
            onTapUp: _handlePageTap,
            onHorizontalDragUpdate: _verticalPaging ? null : _updatePageDrag,
            onHorizontalDragCancel: _verticalPaging ? null : _cancelPageDrag,
            onHorizontalDragEnd: _verticalPaging ? null : _endPageDrag,
            onVerticalDragUpdate: _verticalPaging ? _updatePageDrag : null,
            onVerticalDragCancel: _verticalPaging ? _cancelPageDrag : null,
            onVerticalDragEnd: _verticalPaging ? _endPageDrag : null,
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: bodyLayout.horizontalPadding,
                vertical: _settings.pageMargin,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Expanded(
                    child: ClipRect(
                      child: AnimatedBuilder(
                        animation: _pageMotion,
                        child: RepaintBoundary(child: body),
                        builder: (context, child) {
                          final drag = _pageMotion.value;
                          final adjacent = drag < 0 ? next : previous;
                          final cardBack = card && drag > 0 && adjacent != null;
                          final incoming = drag == 0 || adjacent == null
                              ? null
                              : Transform.translate(
                                  offset: translation(
                                    card && !cardBack
                                        ? 0
                                        : drag +
                                              (drag < 0
                                                  ? _pageExtent
                                                  : -_pageExtent),
                                  ),
                                  child: Material(
                                    color: background,
                                    elevation: cardBack ? 8 : 0,
                                    child: RepaintBoundary(
                                      key: const ValueKey(
                                        'novel-adjacent-page',
                                      ),
                                      child: adjacent,
                                    ),
                                  ),
                                );
                          return Stack(
                            fit: StackFit.expand,
                            children: [
                              if (incoming != null && !cardBack) incoming,
                              Transform.translate(
                                offset: translation(
                                  cardBack
                                      ? 0
                                      : adjacent == null
                                      ? drag * 0.15
                                      : drag,
                                ),
                                child: Material(
                                  elevation: card && drag < 0 && next != null
                                      ? 8
                                      : 0,
                                  color: background,
                                  child: SizedBox.expand(
                                    key: const ValueKey('novel-current-page'),
                                    child: child,
                                  ),
                                ),
                              ),
                              if (incoming != null && cardBack) incoming,
                            ],
                          );
                        },
                      ),
                    ),
                  ),
                  SizedBox(
                    height: _pageIndicatorHeight,
                    child: Text(
                      '${current + 1} / ${_pages.length}',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12,
                        color: _settings.theme.foreground.withValues(
                          alpha: 0.45,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _pageContent(int index) => _PageContent(
    page: _pages[index],
    settings: _settings,
    sourceId: _item.sourceId,
    sourceFont: _sourceFont,
    localBook: _localBook,
  );

  void _startBodyPointer(PointerDownEvent event) {
    _restoreReaderFocus();
    _tapOrigin = event.position;
    _tapMoved = false;
    _scrollOvershoot = 0;
  }

  void _moveBodyPointer(PointerMoveEvent event) {
    // Flutter's tap slop is larger than the displacement of a short swipe.
    if ((event.position - _tapOrigin).distanceSquared > 64) _tapMoved = true;
  }

  void _updatePageDrag(DragUpdateDetails details) {
    if (_pageAnimating || _switchingChapter || _restoring) return;
    _pageMotion.value = (_pageMotion.value + details.primaryDelta!).clamp(
      -_pageExtent,
      _pageExtent,
    );
  }

  void _cancelPageDrag() {
    if (_pageMotion.value != 0) unawaited(_settlePageTurn(0));
  }

  void _endPageDrag(DragEndDetails details) {
    if (_pageAnimating || _switchingChapter) return;
    final drag = _pageMotion.value;
    final velocity = details.primaryVelocity ?? 0;
    final delta =
        drag.abs() > _pageExtent * 0.22 ||
            (drag.abs() >= 12 &&
                velocity.abs() > 500 &&
                drag.sign == velocity.sign)
        ? (drag < 0 ? 1 : -1)
        : 0;
    if (delta != 0 &&
        (_pageIndex + delta < 0 || _pageIndex + delta >= _pages.length)) {
      if (_chapterIndex + delta < 0 ||
          _chapterIndex + delta >= _chapters.length) {
        unawaited(_settlePageTurn(0));
      } else {
        _pageMotion.value = 0;
        _commitPageTurn(delta);
      }
    } else if (drag != 0) {
      unawaited(_settlePageTurn(delta));
    }
  }

  void _handlePageTap(TapUpDetails details) {
    if (_tapMoved || _pageAnimating || _switchingChapter || _restoring) return;
    final fraction = _verticalPaging
        ? details.localPosition.dy / _pageViewport.height
        : details.localPosition.dx / _pageViewport.width;
    if (fraction < 0.25) {
      _turnPage(-1);
    } else if (fraction > 0.75) {
      _turnPage(1);
    } else {
      setState(() => _chromeVisible = !_chromeVisible);
    }
  }

  Widget _buildScrollView() {
    return LayoutBuilder(
      builder: (context, constraints) {
        _scrollViewportHeight = constraints.maxHeight;
        final bodyLayout = novelBodyLayout(
          viewportWidth: constraints.maxWidth,
          pageMargin: _settings.pageMargin,
          isWindows: _isWindows,
        );
        final previousWidth = _lastScrollContentWidth;
        _lastScrollContentWidth = bodyLayout.contentWidth;
        if (previousWidth != null &&
            (previousWidth - bodyLayout.contentWidth).abs() >= 1 &&
            !_restoring &&
            _hasReadableContent) {
          final anchor = _readingPosition;
          final token = ++_scrollResizeToken;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!mounted ||
                _disposing ||
                token != _scrollResizeToken ||
                _settings.mode != NovelReadingMode.scroll ||
                !_hasReadableContent ||
                !_itemScroll.isAttached) {
              return;
            }
            _restoreScrollAnchor(anchor, token);
          });
        }
        return Listener(
          onPointerDown: _startBodyPointer,
          onPointerMove: _moveBodyPointer,
          onPointerSignal: _handleScrollChapterWheel,
          onPointerUp: (_) => _finishScrollChapterDrag(),
          onPointerCancel: (_) => _scrollOvershoot = 0,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () {
              if (!_tapMoved) setState(() => _chromeVisible = !_chromeVisible);
            },
            child: NotificationListener<ScrollNotification>(
              onNotification: (notification) {
                if (notification.depth != 0) return false;
                _handleScrollChapterDrag(notification);
                if (notification is ScrollEndNotification) _scheduleSave();
                return false;
              },
              child: ScrollConfiguration(
                behavior: ScrollConfiguration.of(context).copyWith(
                  dragDevices: {
                    ...ScrollConfiguration.of(context).dragDevices,
                    if (_isWindows) PointerDeviceKind.mouse,
                  },
                ),
                child: ScrollablePositionedList.separated(
                  physics: const ClampingScrollPhysics(
                    parent: AlwaysScrollableScrollPhysics(),
                  ),
                  key: _scrollChapterKey,
                  itemScrollController: _itemScroll,
                  scrollOffsetController: _scrollOffset,
                  itemPositionsListener: _positions,
                  initialScrollIndex: (_resumePosition ?? 0).floor().clamp(
                    0,
                    _blocks.length - 1,
                  ),
                  padding: EdgeInsets.symmetric(
                    horizontal: bodyLayout.horizontalPadding,
                    vertical: _settings.pageMargin,
                  ),
                  itemCount: _blocks.length,
                  separatorBuilder: (context, index) =>
                      SizedBox(height: _settings.paragraphGap),
                  itemBuilder: (context, index) => _BlockView(
                    block: _blocks[index],
                    settings: _settings,
                    sourceId: _item.sourceId,
                    sourceFont: _sourceFont,
                    localBook: _localBook,
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  void _handleScrollChapterDrag(ScrollNotification notification) {
    if (notification is ScrollUpdateNotification &&
        notification.dragDetails != null) {
      _scrollOvershoot = 0;
    } else if (notification is OverscrollNotification &&
        notification.dragDetails != null) {
      _scrollOvershoot += notification.overscroll;
    }
  }

  void _finishScrollChapterDrag() {
    final distance = _scrollOvershoot;
    _scrollOvershoot = 0;
    if (distance.abs() >= 56 && _routeCurrent && !_restoring) {
      _advanceScrollChapter(distance > 0 ? 1 : -1);
    }
  }

  void _advanceScrollChapter(int direction) {
    if (_chapterIndex + direction < 0 ||
        _chapterIndex + direction >= _chapters.length) {
      return;
    }
    unawaited(_switchChapter(direction, fromEnd: direction < 0));
  }

  void _handleScrollChapterWheel(PointerSignalEvent event) {
    if (event is! PointerScrollEvent || event.scrollDelta.dy == 0) return;
    final inBurst = _wheelInertiaTimer?.isActive ?? false;
    _wheelInertiaTimer?.cancel();
    _wheelInertiaTimer = Timer(const Duration(milliseconds: 240), () {});
    if (inBurst || _switchingChapter || _restoring || !_routeCurrent) return;
    // The positioned list claims wheel events when it can still scroll.
    // At the boundary, consume the next tick only if the real end is visible.
    final direction = event.scrollDelta.dy > 0 ? 1 : -1;
    final atStart = _positions.itemPositions.value.any(
      (item) => item.index == 0 && item.itemLeadingEdge >= -0.001,
    );
    if (direction > 0 ? !_atExactEnd : !atStart) return;
    GestureBinding.instance.pointerSignalResolver.register(event, (_) {
      _advanceScrollChapter(direction);
    });
  }

  Widget _buildChrome() {
    final scrolling = _settings.mode == NovelReadingMode.scroll;
    final canSeek =
        !_loading && !_locked && _error == null && _blocks.isNotEmpty;
    final max = scrolling
        ? (_blocks.length - 1).clamp(0, _blocks.length)
        : (_pages.length - 1).clamp(0, _pages.length);
    final position = scrolling ? _readingPosition : _pageIndex.toDouble();
    return Positioned.fill(
      child: Stack(
        children: [
          Align(
            alignment: Alignment.topCenter,
            child: Material(
              color: _settings.theme.background,
              elevation: 2,
              child: Row(
                children: [
                  BackButton(onPressed: () => unawaited(_popReader())),
                  Expanded(
                    child: Text(
                      '${_item.title} · ${_chapter.title}',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (_windowFullscreen.isSupported)
                    IconButton(
                      tooltip: _windowFullscreen.isFullscreen ? '退出全屏' : '全屏',
                      onPressed: () => unawaited(_windowFullscreen.toggle()),
                      icon: Icon(
                        _windowFullscreen.isFullscreen
                            ? Icons.fullscreen_exit
                            : Icons.fullscreen,
                      ),
                    ),
                  IconButton(
                    tooltip: '搜索',
                    onPressed: _showSearch,
                    icon: const Icon(Icons.search),
                  ),
                  IconButton(
                    tooltip: '章节目录',
                    onPressed: _showCatalog,
                    icon: const Icon(Icons.list),
                  ),
                  IconButton(
                    tooltip: '文字样式',
                    onPressed: () => _showSettings(textOnly: true),
                    icon: const Icon(Icons.text_fields),
                  ),
                  PopupMenuButton<bool>(
                    tooltip: '阅读菜单',
                    onSelected: (reload) =>
                        unawaited(reload ? _load() : _showSettings()),
                    itemBuilder: (_) => const [
                      PopupMenuItem(value: false, child: Text('阅读设置')),
                      PopupMenuItem(value: true, child: Text('重新加载')),
                    ],
                  ),
                ],
              ),
            ),
          ),
          Align(
            alignment: Alignment.bottomCenter,
            child: Material(
              color: _settings.theme.background,
              elevation: 4,
              child: SafeArea(
                top: false,
                child: Row(
                  children: [
                    IconButton(
                      tooltip: '上一章',
                      icon: const Icon(Icons.skip_previous),
                      onPressed: _chapterIndex > 0 && !_loading
                          ? () => unawaited(_switchChapter(-1))
                          : null,
                    ),
                    Expanded(
                      child: SizedBox(
                        height: 48,
                        child: Slider(
                          value: position.clamp(0, max).toDouble(),
                          max: max > 0 ? max.toDouble() : 1,
                          onChanged: canSeek && max > 0
                              ? (value) {
                                  if (scrolling) {
                                    if (_itemScroll.isAttached) {
                                      _itemScroll.jumpTo(index: value.round());
                                    }
                                  } else {
                                    setState(() => _pageIndex = value.round());
                                    _scheduleSave();
                                  }
                                }
                              : null,
                        ),
                      ),
                    ),
                    Text(
                      scrolling
                          ? '$_percent%'
                          : '${_pages.isEmpty ? 0 : _pageIndex + 1}/${_pages.length}',
                      style: Theme.of(context).textTheme.labelSmall,
                    ),
                    IconButton(
                      tooltip: '下一章',
                      icon: const Icon(Icons.skip_next),
                      onPressed:
                          _chapterIndex < _chapters.length - 1 && !_loading
                          ? () => unawaited(_switchChapter(1))
                          : null,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _showCatalog() async {
    final target = await showDialog<int>(
      context: context,
      builder: (context) => Dialog(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480, maxHeight: 640),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Padding(padding: EdgeInsets.all(16), child: Text('章节目录')),
              Flexible(
                child: ScrollablePositionedList.builder(
                  initialScrollIndex: _chapterIndex,
                  itemCount: _chapters.length,
                  itemBuilder: (context, index) {
                    final chapter = _chapters[index];
                    return ListTile(
                      selected: index == _chapterIndex,
                      leading: chapter.locked
                          ? const Icon(Icons.lock_outline)
                          : null,
                      title: Text(chapter.title),
                      subtitle: chapter.volumeTitle == null
                          ? null
                          : Text(chapter.volumeTitle!),
                      onTap: () => Navigator.pop(context, index),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
    if (!mounted || target == null || target == _chapterIndex) return;
    await _switchChapter(target - _chapterIndex);
  }
}

/// 正文渲染样式：来源字体（轻书架 B7）优先，且**不与环境的 DefaultTextStyle 合并**
/// （`inherit: false`）。
///
/// 分页是把同一份样式直接交给 `TextPainter` 量高度的，而 `Text` 默认会再把环境
/// DefaultTextStyle 合并进来——Material 的 `bodyMedium` 带 `letterSpacing: 0.3` 与
/// `leadingDistribution: even`，于是同一个片段渲染时换行更多、整页比模型高，
/// 表现为「这页正好填满时」正文底部溢出（实测 10px）。渲染与测量必须是同一份样式。
typedef _LocalChapterBody = ({
  ({String html, String text}) raw,
  List<ReaderBlock> blocks,
});

List<ReaderBlock> _parseLocalChapter(
  (({String html, String text}), ZhConverter?, ZhConversionMode) input,
) {
  final (raw, converter, mode) = input;
  return ReaderContentParser.parse(
    bodyHtml: converter?.convert(raw.html, mode) ?? raw.html,
    bodyText: converter?.convert(raw.text, mode) ?? raw.text,
    preserveEmphasis: true,
  );
}

/// Windows 宽窗下的舒适单栏正文最大宽度（逻辑像素）。
@visibleForTesting
const double novelDesktopMaxContentWidth = 760;

/// 计算正文实际渲染与分页共享的列宽与左右留白：
/// 仅在 Windows 宽窗时居中限宽，窄窗与 Android 保持原有页边距。
@visibleForTesting
({double contentWidth, double horizontalPadding}) novelBodyLayout({
  required double viewportWidth,
  required double pageMargin,
  required bool isWindows,
}) {
  final available = math.max(1.0, viewportWidth - pageMargin * 2);
  if (!isWindows || available <= novelDesktopMaxContentWidth) {
    return (contentWidth: available, horizontalPadding: pageMargin);
  }
  return (
    contentWidth: novelDesktopMaxContentWidth,
    horizontalPadding: (viewportWidth - novelDesktopMaxContentWidth) / 2,
  );
}

@visibleForTesting
TextStyle readerTextStyle(TextStyle base, String? sourceFont) =>
    (sourceFont == null ? base : base.copyWith(fontFamily: sourceFont))
        .copyWith(inherit: false);

Widget _readerText(
  String text,
  TextStyle style,
  List<ReaderEmphasis> emphasis,
) => emphasis.isEmpty
    ? Text(text, style: style, textScaler: TextScaler.noScaling)
    : Text.rich(
        ReaderEmphasis.span(text, emphasis),
        style: style,
        textScaler: TextScaler.noScaling,
      );

/// 一页内容：文本片段与插图的纵向排布。
class _PageContent extends ConsumerWidget {
  const _PageContent({
    required this.page,
    required this.settings,
    required this.sourceId,
    this.sourceFont,
    this.localBook,
  });
  final ReaderPage page;
  final NovelReaderSettings settings;
  final String sourceId;
  final LocalNovelBook? localBook;

  /// 来源要求的正文字体（轻书架 B7），有值时优先于用户设置。
  final String? sourceFont;

  TextStyle _style(TextStyle base) => readerTextStyle(base, sourceFont);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final children = <Widget>[];
    for (var index = 0; index < page.elements.length; index++) {
      final element = page.elements[index];
      if (index > 0) {
        children.add(SizedBox(height: settings.paragraphGap));
      }
      switch (element) {
        case TextElement(:final text, :final heading, :final emphasis):
          children.add(
            _readerText(
              text,
              _style(
                heading
                    ? settings.headingStyle(context)
                    : settings.paragraphStyle(context),
              ),
              emphasis,
            ),
          );
        case IllustrationElement(:final block, :final heightPx):
          final local = localBook == null
              ? null
              : LocalNovelImage.forUrl(localBook!, block.url);
          children.add(
            ClipRRect(
              borderRadius: const BorderRadius.all(Radius.circular(8)),
              child: GestureDetector(
                onTap: () => unawaited(
                  local != null
                      ? local.show(context)
                      : showImageViewer(
                          context,
                          imageUrl: block.url,
                          sourceId: sourceId,
                        ),
                ),
                child: SizedBox(
                  width: double.infinity,
                  height: heightPx,
                  child: Image(
                    image:
                        local ??
                        SourceNetworkImage(
                          block.url,
                          http: ref.watch(sourceHttpClientProvider),
                          sourceId: sourceId,
                        ),
                    fit: local == null ? BoxFit.cover : BoxFit.contain,
                    errorBuilder: (context, error, stack) => Container(
                      color: settings.theme.background.withValues(alpha: 0.5),
                      alignment: Alignment.center,
                      child: Text(
                        '插图加载失败',
                        style: TextStyle(
                          color: settings.theme.foreground.withValues(
                            alpha: 0.5,
                          ),
                          fontSize: 13,
                        ),
                      ),
                    ),
                    loadingBuilder: (context, child, progress) =>
                        progress == null
                        ? child
                        : Container(
                            alignment: Alignment.center,
                            height: heightPx,
                            child: const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                          ),
                  ),
                ),
              ),
            ),
          );
      }
    }
    if (children.isEmpty) {
      return Text('本章没有内容', style: _style(settings.paragraphStyle(context)));
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: children,
    );
  }
}

/// 滚动模式的一个排版块。
class _BlockView extends ConsumerWidget {
  const _BlockView({
    required this.block,
    required this.settings,
    required this.sourceId,
    this.sourceFont,
    this.localBook,
  });

  final ReaderBlock block;
  final NovelReaderSettings settings;
  final String sourceId;
  final LocalNovelBook? localBook;

  /// 来源要求的正文字体（轻书架 B7），有值时优先于用户设置。
  final String? sourceFont;

  TextStyle _style(TextStyle base) => readerTextStyle(base, sourceFont);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return switch (block) {
      HeadingBlock(:final text) => Text(
        text,
        textScaler: TextScaler.noScaling,
        style: _style(settings.headingStyle(context)),
      ),
      ParagraphBlock(:final text, :final firstLineIndent, :final emphasis) =>
        _readerText(
          firstLineIndent ? '　　$text' : text,
          _style(settings.paragraphStyle(context)),
          firstLineIndent && emphasis.isNotEmpty
              ? ReaderEmphasis.cut(emphasis, 0, text.length, indent: 2)
              : emphasis,
        ),
      IllustrationBlock(:final url, :final aspectRatio) => ClipRRect(
        borderRadius: const BorderRadius.all(Radius.circular(8)),
        child: GestureDetector(
          onTap: () => unawaited(
            localBook == null
                ? showImageViewer(context, imageUrl: url, sourceId: sourceId)
                : LocalNovelImage.forUrl(localBook!, url).show(context),
          ),
          child: AspectRatio(
            aspectRatio: aspectRatio,
            child: Image(
              image: localBook != null
                  ? LocalNovelImage.forUrl(localBook!, url)
                  : SourceNetworkImage(
                      url,
                      http: ref.watch(sourceHttpClientProvider),
                      sourceId: sourceId,
                    ),
              fit: localBook == null ? BoxFit.cover : BoxFit.contain,
              errorBuilder: (context, error, stack) => Container(
                color: settings.theme.background.withValues(alpha: 0.5),
                alignment: Alignment.center,
                child: Text(
                  '插图加载失败',
                  style: TextStyle(
                    color: settings.theme.foreground.withValues(alpha: 0.5),
                    fontSize: 13,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    };
  }
}

/// 付费章节：只提供官方解锁入口，绝不绕过。
class _LockedView extends StatelessWidget {
  const _LockedView({
    required this.chapterTitle,
    required this.volumeTitle,
    required this.onUnlock,
  });

  final String chapterTitle;
  final String? volumeTitle;
  final VoidCallback onUnlock;

  @override
  Widget build(BuildContext context) {
    final palette = Theme.of(context).colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(Icons.lock_outline, size: 40, color: palette.primary),
            const SizedBox(height: AppSpacing.sm),
            Text('这一章是付费章节', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: AppSpacing.xxs),
            Text(
              volumeTitle == null || volumeTitle!.isEmpty
                  ? chapterTitle
                  : '$volumeTitle · $chapterTitle',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: palette.onSurfaceVariant),
            ),
            const SizedBox(height: AppSpacing.md),
            FilledButton.icon(
              onPressed: onUnlock,
              icon: const Icon(Icons.key_outlined, size: 18),
              label: const Text('使用轻币解锁本章'),
            ),
          ],
        ),
      ),
    );
  }
}

class _ErrorView extends StatelessWidget {
  const _ErrorView({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            const Icon(Icons.error_outline, size: 40),
            const SizedBox(height: AppSpacing.sm),
            Text('章节加载失败', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: AppSpacing.xxs),
            Text(
              message,
              maxLines: 4,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: AppSpacing.md),
            OutlinedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh, size: 18),
              label: const Text('重试'),
            ),
          ],
        ),
      ),
    );
  }
}

/// 搜索面板选中的结果。
class _SearchJump {
  const _SearchJump(this.result, this.query);

  final NovelSearchResult result;
  final String query;
}

/// 搜索面板：本章正文、章节标题、其他已离线章节正文。
///
/// 正文搜索只查内存里的本章块与离线正文（本地书文件 / 已下载章节），
/// 从不为了搜索请求来源。回到原处只保留阅读器里的一个常驻动作，面板不重复。
class _SearchDialog extends StatefulWidget {
  const _SearchDialog({
    required this.chapters,
    required this.currentIndex,
    required this.currentBlocks,
    required this.initialQuery,
    required this.searchBodies,
  });

  final List<Chapter> chapters;
  final int currentIndex;
  final List<ReaderBlock> currentBlocks;
  final String initialQuery;
  final Future<List<NovelSearchResult>> Function(
    String query, {
    bool Function()? isCancelled,
  })
  searchBodies;

  @override
  State<_SearchDialog> createState() => _SearchDialogState();
}

class _SearchDialogState extends State<_SearchDialog> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.initialQuery,
  );
  Timer? _debounce;
  int _seq = 0;
  String _query = '';
  List<NovelSearchResult> _current = const <NovelSearchResult>[];
  List<NovelSearchResult> _titles = const <NovelSearchResult>[];
  List<NovelSearchResult> _others = const <NovelSearchResult>[];
  bool _searching = false;
  String? _bodyError;

  /// 磁盘搜索只认最新一次查询：旧查询立即作废，扫描循环随即停止。
  bool _isCancelled(int seq) => !mounted || seq != _seq;

  @override
  void initState() {
    super.initState();
    if (widget.initialQuery.trim().isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _seq == 0) {
          _onChanged(widget.initialQuery, immediate: true);
        }
      });
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _onChanged(String value, {bool immediate = false}) {
    // 旧结果立刻作废：上一次查询的命中不保留，磁盘扫描等防抖后再跑。
    // 本章标题与正文命中是同步的，可以立刻跟着输入刷新。
    final seq = ++_seq;
    _debounce?.cancel();
    final query = value.trim();
    final chapter = widget.chapters[widget.currentIndex];
    setState(() {
      _query = query;
      _current = query.isEmpty
          ? const <NovelSearchResult>[]
          : searchNovelBlocks(
              chapterIndex: widget.currentIndex,
              chapterTitle: chapter.title,
              volumeTitle: chapter.volumeTitle,
              blocks: widget.currentBlocks,
              query: query,
            );
      _titles = query.isEmpty
          ? const <NovelSearchResult>[]
          : searchNovelChapterTitles(widget.chapters, query);
      _others = const <NovelSearchResult>[];
      _searching = query.isNotEmpty;
      _bodyError = null;
    });
    if (query.isEmpty) return;
    if (immediate) {
      unawaited(_scan(query, seq));
    } else {
      _debounce = Timer(
        const Duration(milliseconds: 250),
        () => _scan(query, seq),
      );
    }
  }

  Future<void> _scan(String query, int seq) async {
    if (_isCancelled(seq)) return;
    List<NovelSearchResult> bodies;
    try {
      bodies = await widget.searchBodies(
        query,
        isCancelled: () => _isCancelled(seq),
      );
    } catch (error) {
      if (_isCancelled(seq)) return;
      setState(() {
        _searching = false;
        _bodyError = '离线正文搜索失败：$error';
      });
      return;
    }
    if (_isCancelled(seq)) return;
    setState(() {
      _searching = false;
      _others = bodies
          .where((result) => result.chapterIndex != widget.currentIndex)
          .toList(growable: false);
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final total = _current.length + _titles.length + _others.length;
    return Dialog(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560, maxHeight: 640),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text('搜索', style: theme.textTheme.titleSmall),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              child: TextField(
                controller: _controller,
                autofocus: true,
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  hintText: '章节标题或正文',
                  isDense: true,
                  prefixIcon: const Icon(Icons.search, size: 20),
                  suffixIcon: _controller.text.isEmpty
                      ? null
                      : IconButton(
                          tooltip: '清除',
                          icon: const Icon(Icons.clear, size: 18),
                          onPressed: () {
                            _controller.clear();
                            _onChanged('');
                          },
                        ),
                ),
                onChanged: _onChanged,
                onSubmitted: (value) {
                  if (_debounce?.isActive ?? false) {
                    _debounce!.cancel();
                    unawaited(_scan(_query, _seq));
                  }
                },
              ),
            ),
            if (_query.isNotEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        _searching ? '搜索中…' : '$total 条结果',
                        style: theme.textTheme.labelSmall,
                      ),
                    ),
                    if (_bodyError != null)
                      Flexible(
                        child: Text(
                          _bodyError!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.labelSmall,
                        ),
                      ),
                  ],
                ),
              ),
            Flexible(
              child: _query.isEmpty
                  ? const SizedBox.shrink()
                  : ListView(
                      shrinkWrap: true,
                      children: [
                        if (_current.isNotEmpty) ...[
                          const _SearchSectionHeader('本章正文'),
                          for (final result in _current)
                            _searchResultTile(result),
                        ],
                        if (_titles.isNotEmpty) ...[
                          const _SearchSectionHeader('章节标题'),
                          for (final result in _titles)
                            _searchResultTile(result),
                        ],
                        if (_others.isNotEmpty) ...[
                          const _SearchSectionHeader('其他章节正文'),
                          for (final result in _others)
                            _searchResultTile(result),
                        ],
                        if (!_searching && total == 0 && _bodyError == null)
                          const Padding(
                            padding: EdgeInsets.all(20),
                            child: Center(child: Text('没有匹配')),
                          ),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _searchResultTile(NovelSearchResult result) {
    final theme = Theme.of(context);
    final body = result.kind == NovelSearchKind.body;
    return ListTile(
      dense: true,
      leading: Icon(body ? Icons.notes : Icons.menu_book_outlined, size: 18),
      title: Text(
        result.volumeTitle == null
            ? result.chapterTitle
            : '${result.volumeTitle} · ${result.chapterTitle}',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      subtitle: body
          ? Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: result.snippet.substring(0, result.matchStart),
                  ),
                  TextSpan(
                    text: result.snippet.substring(
                      result.matchStart,
                      result.matchEnd,
                    ),
                    style: TextStyle(
                      color: theme.colorScheme.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  TextSpan(text: result.snippet.substring(result.matchEnd)),
                ],
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            )
          : null,
      onTap: () => Navigator.pop(context, _SearchJump(result, _query)),
    );
  }
}

class _SearchSectionHeader extends StatelessWidget {
  const _SearchSectionHeader(this.label);

  final String label;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
    child: Text(label, style: Theme.of(context).textTheme.titleSmall),
  );
}

/// 限宽可滚动的阅读调整面板，文字与阅读操作分别组织。
class _SettingsSheet extends StatefulWidget {
  const _SettingsSheet({
    required this.settings,
    required this.textOnly,
    required this.sourceFontRequired,
  });

  final NovelReaderSettings settings;
  final bool textOnly;
  final bool sourceFontRequired;

  @override
  State<_SettingsSheet> createState() => _SettingsSheetState();
}

class _SettingsSheetState extends State<_SettingsSheet> {
  late NovelReaderSettings _draft = widget.settings;
  List<UserFont> _fonts = const [];

  @override
  void initState() {
    super.initState();
    unawaited(_loadFonts());
  }

  Future<void> _loadFonts() async {
    try {
      final fonts = await UserFontStore.instance.list();
      await UserFontStore.instance.ensureLoaded(fonts);
      if (mounted) setState(() => _fonts = fonts);
    } on IOException {
      // The dedicated font manager exposes storage errors and retry.
    } on MissingPluginException {
      // The reader options still offer the platform font.
    }
  }

  void _change(NovelReaderSettings next) => setState(() => _draft = next);

  Widget _section(String label, Widget child) => Padding(
    padding: const EdgeInsets.only(bottom: 20),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: Theme.of(context).textTheme.titleSmall),
        const SizedBox(height: 8),
        child,
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final value = _draft;
    return AlertDialog(
      title: Text(widget.textOnly ? '文字样式' : '阅读设置'),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (widget.textOnly) ...[
                if (widget.sourceFontRequired)
                  const Padding(
                    padding: EdgeInsets.only(bottom: 16),
                    child: Text('本章使用来源专用字体以保证文字编码正确；字体选择将在普通章节生效。'),
                  ),
                _section(
                  '正文字体',
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      ChoiceChip(
                        label: const Text('系统默认'),
                        selected: value.fontFamily == null,
                        onSelected: (_) =>
                            _change(value.copyWith(clearFontFamily: true)),
                      ),
                      for (final font in _fonts)
                        ChoiceChip(
                          label: Text(font.displayName),
                          selected: value.fontFamily == font.familyName,
                          onSelected: (_) => _change(
                            value.copyWith(fontFamily: font.familyName),
                          ),
                        ),
                      ActionChip(
                        label: const Text('导入字体'),
                        avatar: const Icon(Icons.add),
                        onPressed: () async {
                          try {
                            await UserFontStore.instance.pickAndImport();
                            await _loadFonts();
                          } catch (error) {
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text('导入失败：$error')),
                              );
                            }
                          }
                        },
                      ),
                    ],
                  ),
                ),
                _section(
                  '字号 ${value.fontSize.round()}',
                  Slider(
                    value: value.fontSize,
                    min: 12,
                    max: 32,
                    divisions: 20,
                    onChanged: (next) =>
                        _change(value.copyWith(fontSize: next)),
                  ),
                ),
                _section(
                  '行高 ${value.lineHeight.toStringAsFixed(1)}',
                  Slider(
                    value: value.lineHeight,
                    min: 1.2,
                    max: 2.4,
                    divisions: 12,
                    onChanged: (next) =>
                        _change(value.copyWith(lineHeight: next)),
                  ),
                ),
                _section(
                  '段间距 ${value.paragraphSpacing.toStringAsFixed(1)}',
                  Slider(
                    value: value.paragraphSpacing,
                    max: 1.5,
                    divisions: 15,
                    onChanged: (next) =>
                        _change(value.copyWith(paragraphSpacing: next)),
                  ),
                ),
                _section(
                  '页边距 ${value.pageMargin.round()}',
                  Slider(
                    value: value.pageMargin,
                    min: 8,
                    max: 48,
                    divisions: 10,
                    onChanged: (next) =>
                        _change(value.copyWith(pageMargin: next)),
                  ),
                ),
                _section(
                  '繁简转换',
                  Wrap(
                    spacing: 8,
                    children: [
                      for (final entry in const [
                        (ZhConversionMode.off, '原文'),
                        (ZhConversionMode.s2t, '简→繁'),
                        (ZhConversionMode.t2s, '繁→简'),
                      ])
                        ChoiceChip(
                          label: Text(entry.$2),
                          selected: value.zhMode == entry.$1,
                          onSelected: (_) =>
                              _change(value.copyWith(zhMode: entry.$1)),
                        ),
                    ],
                  ),
                ),
                Container(
                  color: value.theme.background,
                  padding: const EdgeInsets.all(12),
                  child: Text(
                    '清晨的风吹过书页，故事从这里继续。',
                    textScaler: TextScaler.noScaling,
                    style: value.paragraphStyle(context),
                  ),
                ),
              ] else ...[
                _section(
                  '翻页方式',
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      for (final mode in NovelReadingMode.values)
                        ChoiceChip(
                          label: Text(mode.label),
                          selected: value.mode == mode,
                          onSelected: (_) =>
                              _change(value.copyWith(mode: mode)),
                        ),
                    ],
                  ),
                ),
                _section(
                  '阅读背景',
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      for (final theme in NovelTheme.values)
                        ChoiceChip(
                          label: Text(theme.label),
                          selected: value.theme == theme,
                          avatar: CircleAvatar(
                            backgroundColor: theme.background,
                          ),
                          onSelected: (_) =>
                              _change(value.copyWith(theme: theme)),
                        ),
                    ],
                  ),
                ),
                if (kIsWeb || defaultTargetPlatform != TargetPlatform.windows)
                  _section(
                    '屏幕方向',
                    Wrap(
                      spacing: 8,
                      children: [
                        for (final entry in const [
                          (ReaderOrientation.system, '跟随系统'),
                          (ReaderOrientation.portrait, '竖屏'),
                          (ReaderOrientation.landscape, '横屏'),
                        ])
                          ChoiceChip(
                            label: Text(entry.$2),
                            selected: value.orientation == entry.$1,
                            onSelected: (_) =>
                                _change(value.copyWith(orientation: entry.$1)),
                          ),
                      ],
                    ),
                  ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('音量键翻页'),
                  subtitle: const Text('开启后音量键不再调节音量'),
                  value: value.volumeKeyTurn,
                  onChanged: (next) =>
                      _change(value.copyWith(volumeKeyTurn: next)),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('保持屏幕常亮'),
                  value: value.keepScreenOn,
                  onChanged: (next) =>
                      _change(value.copyWith(keepScreenOn: next)),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('取消'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, _draft),
          child: const Text('完成'),
        ),
      ],
    );
  }
}
