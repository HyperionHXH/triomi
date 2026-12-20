import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/models/chapter.dart';
import '../../core/models/media_item.dart';
import '../../core/models/media_type.dart';
import '../../core/models/source_descriptor.dart';
import '../../core/router/app_router.dart';
import '../../core/source/source_providers.dart';
import '../../core/source/source_registry.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/widgets/media_record_controls.dart';
import '../../core/widgets/page_scaffold.dart';
import '../anime/local_video_library.dart';
import '../anime/local_video_page.dart';
import '../discover/widgets/media_item_card.dart';
import '../downloads/data/download_providers.dart';
import '../library/data/anime_identity_repository.dart';
import '../library/data/library_providers.dart';
import '../library/data/library_repository.dart';
import '../library/data/reading_progress.dart';
import '../novel/local/local_novel_library.dart';
import '../novel/local/local_novel_ui.dart';
import '../novel/reader/novel_reader_page.dart';
import '../player/player_page.dart';
import '../reader/manga_reader_page.dart';

/// 当前类型 + 搜索词的整段历史（不受 50 条上限约束）。
final _historySearchProvider = FutureProvider.autoDispose
    .family<List<HistoryView>, ({MediaType type, String query})>((ref, key) {
      return ref
          .watch(libraryRepositoryProvider)
          .recentHistory(type: key.type, query: key.query, limit: null);
    });

/// 阅读历史。
///
/// 三个类型各有独立标签与搜索词；类型锁定的路由只显示该类型。
/// 每条记录带作品与章节信息（目录未缓存时章节标题会降级显示，而不是整条消失）。
class HistoryPage extends ConsumerStatefulWidget {
  const HistoryPage({super.key, this.type});
  final MediaType? type;

  @override
  ConsumerState<HistoryPage> createState() => _HistoryPageState();
}

class _HistoryPageState extends ConsumerState<HistoryPage> {
  late MediaType _type = widget.type ?? MediaType.anime;
  String _search = '';
  Timer? _debounce;
  bool _typeSwitching = false;

  /// 上一次成功结果，避免搜索/刷新时闪成空白。
  List<HistoryView>? _lastRecords;
  ({MediaType type, String query})? _lastKey;

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }

  void _changeQuery(String value) {
    final immediate = _typeSwitching;
    _typeSwitching = false;
    _debounce?.cancel();
    if (immediate) {
      // 切换类型后回填的搜索词：立即生效，不等待防抖。
      setState(() => _search = value);
      return;
    }
    if (value.trim() == _search.trim()) return;
    _debounce = Timer(const Duration(milliseconds: 250), () {
      if (!mounted) return;
      setState(() => _search = value);
    });
  }

  void _changeType(MediaType value) {
    if (value == _type) return;
    _debounce?.cancel();
    setState(() {
      _type = value;
      _typeSwitching = true;
    });
    // 控件紧接着回调搜索词；若没有（外部改类型）则撤销该标记。
    WidgetsBinding.instance.addPostFrameCallback((_) => _typeSwitching = false);
  }

  ({MediaType type, String query}) get _key => (type: _type, query: _search);

  Future<void> _refresh() async {
    ref.invalidate(_historySearchProvider);
    try {
      await ref.read(_historySearchProvider(_key).future);
    } catch (_) {
      // 错误由列表体展示；下拉刷新只负责重新读取。
    }
  }

  String get _title => switch (widget.type) {
    null => '阅读历史',
    MediaType.anime => '追番历史',
    final type => '${type.label}历史',
  };

  String get _clearLabel => switch (_type) {
    MediaType.anime => '追番',
    final type => type.label,
  };

  @override
  Widget build(BuildContext context) {
    final key = _key;
    final async = ref.watch(_historySearchProvider(key));
    final reading =
        ref.watch(readingProgressProvider).asData?.value ??
        const <(String, String, String, String), ChapterReadingProgress>{};
    if (async.hasValue) {
      _lastRecords = async.value;
      _lastKey = key;
    }
    final records =
        async.asData?.value ?? (_lastKey == key ? _lastRecords : null);

    return PageScaffold(
      title: _title,
      actions: <Widget>[
        IconButton(
          tooltip: '清空历史',
          onPressed: _confirmClear,
          icon: const Icon(Icons.delete_sweep_outlined),
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          MediaRecordControls(
            type: _type,
            showTabs: widget.type == null,
            searchHint: '搜索历史作品',
            onTypeChanged: _changeType,
            onQueryChanged: _changeQuery,
          ),
          if (async.hasError && records != null)
            _FailureBanner(onRetry: _refresh),
          Expanded(
            child: RefreshIndicator(
              onRefresh: _refresh,
              child: async.hasError && records == null
                  ? _scrollable(
                      (context) => EmptyStateView(
                        icon: Icons.error_outline,
                        title: '历史加载失败',
                        message: '${async.error}',
                      ),
                    )
                  : records == null
                  ? const Center(child: CircularProgressIndicator())
                  : _buildList(records, reading),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildList(
    List<HistoryView> all,
    Map<(String, String, String, String), ChapterReadingProgress> reading,
  ) {
    final entries = <HistoryView>[
      for (final entry in all)
        if (entry.item?.sourceId != localNovelSourceId ||
            LocalNovelLibrary.formatOf(entry.item!) != null)
          entry,
    ];
    if (entries.isEmpty) {
      return _scrollable(
        (context) => _search.trim().isEmpty
            ? const EmptyStateView(icon: Icons.history, title: '还没有阅读记录')
            : const Text('没有匹配的作品'),
      );
    }

    return ListView.separated(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.only(top: AppSpacing.xs, bottom: AppSpacing.xl),
      itemCount: entries.length,
      separatorBuilder: (context, index) =>
          Divider(height: 1, indent: 72, color: context.palette.divider),
      itemBuilder: (context, index) {
        final entry = entries[index];
        final item = entry.item;
        final type = item?.type ?? _type;
        final progress =
            reading[(
              entry.sourceId,
              entry.remoteId,
              entry.sourceId,
              entry.chapterRemoteId,
            )] ??
            ChapterReadingProgress(
              position: entry.position,
              totalUnits: entry.totalUnits,
              isComplete: entry.isComplete,
              chapterTitle: entry.chapterTitle,
            );
        final label = progress.label(type);
        final details = <String>[
          if (label != null) type == MediaType.anime ? '已观看 $label' : label,
          _formatTime(entry.visitedAt),
        ];
        final theme = Theme.of(context);
        final muted = theme.colorScheme.onSurface.withValues(alpha: 0.45);
        final subtitleStyle = theme.textTheme.bodySmall?.copyWith(
          color: context.palette.mutedForeground,
        );
        return ListTile(
          contentPadding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.xxs,
          ),
          leading: ClipRRect(
            borderRadius: const BorderRadius.all(Radius.circular(6)),
            child: SizedBox(
              width: 44,
              height: 62,
              child: MediaCover(url: item?.coverUrl, sourceId: entry.sourceId),
            ),
          ),
          title: Text(
            item?.title ?? '来源已移除的作品',
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                entry.chapterTitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: progress.isComplete
                    ? subtitleStyle?.copyWith(color: muted)
                    : subtitleStyle,
              ),
              if (details.isNotEmpty)
                Text(
                  details.join('  ·  '),
                  softWrap: true,
                  style: subtitleStyle,
                ),
            ],
          ),
          trailing: item == null
              ? null
              : IconButton(
                  tooltip: item.type == MediaType.anime ? '继续观看' : '继续阅读',
                  icon: const Icon(Icons.play_arrow_rounded),
                  onPressed: () => _resume(entry),
                ),
          onTap: item == null
              ? null
              : item.sourceId == localNovelSourceId
              ? () => _openLocal(item)
              : item.sourceId == localVideoSourceId
              ? () => _resume(entry)
              : () => _openDetail(item),
        );
      },
    );
  }

  /// 空态也要能下拉刷新。
  Widget _scrollable(WidgetBuilder builder) => LayoutBuilder(
    builder: (context, constraints) => ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      children: <Widget>[
        SizedBox(
          height: constraints.maxHeight,
          child: Center(child: builder(context)),
        ),
      ],
    ),
  );

  Future<void> _openDetail(MediaItem item) async {
    await context.push<void>(AppRoutes.detailFor(item), extra: item);
    if (mounted) ref.invalidate(_historySearchProvider);
  }

  Future<void> _openLocal(MediaItem item) async {
    await openLocalNovel(context, ref, item);
    if (mounted) ref.invalidate(_historySearchProvider);
  }

  Future<void> _resume(HistoryView entry) async {
    final item = entry.item!;
    if (item.sourceId == localNovelSourceId) {
      await _openLocal(item);
      return;
    }
    if (item.sourceId == localVideoSourceId) {
      await _resumeLocalVideo(entry);
      return;
    }
    final route = ModalRoute.of(context);
    final library = ref.read(libraryRepositoryProvider);
    var chapters = await library.loadChapters(entry.sourceId, entry.remoteId);
    if (!mounted || route?.isCurrent == false) return;
    var index = chapters.indexWhere(
      (chapter) =>
          chapter.sourceId == entry.sourceId &&
          chapter.remoteId == entry.chapterRemoteId &&
          (!chapter.locked || item.type == MediaType.novel),
    );
    if (item.type == MediaType.anime) {
      final downloads = ref.read(downloadRepositoryProvider);
      final identity = ref.read(animeIdentityRepositoryProvider);
      final local = await downloads.localVideoPath(
        item.sourceId,
        item.remoteId,
        entry.chapterRemoteId,
      );
      if (!mounted || route?.isCurrent == false) return;
      if (local != null && index < 0) {
        chapters = [
          Chapter(
            sourceId: item.sourceId,
            remoteId: entry.chapterRemoteId,
            title: entry.chapterTitle,
          ),
        ];
        index = 0;
      } else if (local == null) {
        final registry = await ref
            .read(sourcesProvider.future)
            .then<SourceRegistrySnapshot?>(
              (snapshot) => snapshot,
              onError: (Object _, StackTrace _) => null,
            );
        if (!mounted || route?.isCurrent == false) return;
        final playable =
            registry?.enabledEntries.any(
              (source) =>
                  source.descriptor.id == item.sourceId &&
                  source.descriptor.type == MediaType.anime &&
                  source.supports(SourceCapability.content),
            ) ??
            false;
        if (!playable) {
          final subject = await identity.subjectFor(item) ?? item;
          if (!mounted || route?.isCurrent == false) return;
          await context.push<void>(
            AppRoutes.detailFor(subject),
            extra: subject,
          );
          if (mounted) ref.invalidate(_historySearchProvider);
          return;
        }
      }
    }
    if (index < 0) {
      await context.push<void>(AppRoutes.detailFor(item), extra: item);
      if (mounted) ref.invalidate(_historySearchProvider);
      return;
    }
    final (destination, args) = switch (item.type) {
      MediaType.manga => (
        AppRoutes.reader,
        MangaReaderArgs(item: item, chapters: chapters, initialIndex: index),
      ),
      MediaType.anime => (
        AppRoutes.player,
        PlayerArgs(item: item, chapters: chapters, initialIndex: index),
      ),
      MediaType.novel => (
        AppRoutes.novelReader,
        NovelReaderArgs(item: item, chapters: chapters, initialIndex: index),
      ),
    };
    await context.push<void>(destination, extra: args);
    if (mounted) ref.invalidate(_historySearchProvider);
  }

  Future<void> _resumeLocalVideo(HistoryView entry) async {
    final route = ModalRoute.of(context);
    LocalVideoWork? work;
    try {
      work = await ref.read(localVideoLibraryProvider).find(entry.remoteId);
    } catch (_) {
      // A revoked or disconnected directory can be reselected from the library.
    }
    if (!mounted || route?.isCurrent == false) return;
    final selected = work;
    final index =
        selected?.chapters.indexWhere(
          (chapter) => chapter.remoteId == entry.chapterRemoteId,
        ) ??
        -1;
    if (selected == null || index < 0) {
      await context.push<void>(AppRoutes.localVideo);
    } else {
      await openLocalVideo(context, ref, selected, index);
    }
    if (mounted) ref.invalidate(_historySearchProvider);
  }

  Future<void> _confirmClear() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('清空阅读历史'),
        content: Text('将删除本机全部$_clearLabel历史，不受当前搜索影响；收藏与缓存不受影响。'),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('清空'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await ref.read(libraryRepositoryProvider).clearHistory(type: _type);
    ref.invalidate(_historySearchProvider);
    ref.invalidate(historyByTypeProvider);
    ref.invalidate(historyProvider);
  }

  /// 相对时间：刚刚 / N 分钟前 / N 小时前 / 昨天 / MM-DD。
  static String _formatTime(DateTime time) {
    final now = DateTime.now();
    final diff = now.difference(time);
    if (diff.inMinutes < 1) return '刚刚';
    if (diff.inMinutes < 60) return '${diff.inMinutes} 分钟前';
    if (diff.inHours < 24) return '${diff.inHours} 小时前';
    if (diff.inDays == 1) return '昨天';
    if (diff.inDays < 30) return '${diff.inDays} 天前';
    final month = time.month.toString().padLeft(2, '0');
    final day = time.day.toString().padLeft(2, '0');
    return '$month-$day';
  }
}

/// 刷新失败时保留旧列表，只在上方提示并可重试。
class _FailureBanner extends StatelessWidget {
  const _FailureBanner({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.xs,
        AppSpacing.lg,
        0,
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: theme.colorScheme.errorContainer,
          borderRadius: AppRadius.controlRadius,
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.sm,
            AppSpacing.xxs,
            AppSpacing.xxs,
            AppSpacing.xxs,
          ),
          child: Row(
            children: <Widget>[
              Icon(
                Icons.error_outline,
                size: 18,
                color: theme.colorScheme.onErrorContainer,
              ),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: Text(
                  '刷新历史失败',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onErrorContainer,
                  ),
                ),
              ),
              TextButton(
                onPressed: onRetry,
                style: TextButton.styleFrom(
                  foregroundColor: theme.colorScheme.onErrorContainer,
                  visualDensity: VisualDensity.compact,
                ),
                child: const Text('重试'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
