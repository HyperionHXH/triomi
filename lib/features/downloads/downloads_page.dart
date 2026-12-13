import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/models/chapter.dart';
import '../../core/models/media_item.dart';
import '../../core/models/media_type.dart';
import '../../core/router/app_router.dart';
import '../../core/storage/preferences.dart';
import '../../core/storage/storage_paths.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/widgets/media_record_controls.dart';
import '../../core/widgets/page_scaffold.dart';
import '../diagnostics/failure_diagnostic.dart';
import '../library/data/library_providers.dart';
import '../library/data/reading_progress.dart';
import '../novel/reader/novel_reader_page.dart';
import '../player/player_page.dart';
import '../reader/manga_reader_page.dart';
import 'data/download_providers.dart';
import 'data/download_repository.dart';
import 'data/video_downloader.dart';

/// 下载管理：按作品分组展示队列与已完成内容。
class DownloadsPage extends ConsumerStatefulWidget {
  const DownloadsPage({super.key, this.type});
  final MediaType? type;

  @override
  ConsumerState<DownloadsPage> createState() => _DownloadsPageState();
}

class _DownloadsPageState extends ConsumerState<DownloadsPage> {
  late MediaType _type;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _type = widget.type ?? MediaType.anime;
    // 进入页面即继续未完成的队列。
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(ref.read(downloadsProvider.notifier).resume());
    });
  }

  @override
  Widget build(BuildContext context) {
    final groups = ref
        .watch(downloadGroupsProvider)
        .whenData(
          (rows) => [
            for (final row in rows)
              if (row.type == _type || row.type == null) row,
          ],
        );
    final reading = ref.watch(readingProgressProvider);
    final query = _query.trim().toLowerCase();
    final wifiOnly = ref.watch(downloadWifiOnlyProvider);
    final notificationVisible = ref
        .watch(downloadNotificationVisibilityProvider)
        .asData
        ?.value;

    return PageScaffold(
      title: widget.type == null ? '下载管理' : '${widget.type!.label}下载',
      actions: <Widget>[
        PopupMenuButton<String>(
          tooltip: '下载操作',
          onSelected: (value) {
            final queue = ref.read(downloadsProvider.notifier);
            switch (value) {
              case 'pause':
                unawaited(queue.pauseAll(type: _type));
              case 'resume':
                unawaited(queue.resumePaused(type: _type));
              case 'retry':
                unawaited(_retryFailures());
              case 'clear':
                unawaited(_confirmClear());
              case 'reorder':
                final items = groups.asData?.value;
                if (items != null) unawaited(_reorder(items));
              case 'wifi':
                unawaited(queue.setWifiOnly(!wifiOnly));
              case 'network-info':
                unawaited(
                  showDialog<void>(
                    context: context,
                    builder: (context) => AlertDialog(
                      title: const Text('下载设置'),
                      content: const Text(
                        '仅 WiFi 下载对全部任务生效，连接 WiFi 后继续。\n\n'
                        '调整队列顺序从下一任务生效。',
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(context),
                          child: const Text('知道了'),
                        ),
                      ],
                    ),
                  ),
                );
            }
          },
          itemBuilder: (_) => [
            CheckedPopupMenuItem(
              value: 'wifi',
              checked: wifiOnly,
              child: const Text('仅 WiFi 下载'),
            ),
            const PopupMenuItem(value: 'network-info', child: Text('网络与队列说明')),
            PopupMenuItem(
              value: 'reorder',
              enabled:
                  groups.asData?.value.any(
                    (group) => group.entries.any(_isUpcoming),
                  ) ??
                  false,
              child: const Text('调整待下载顺序'),
            ),
            const PopupMenuDivider(),
            const PopupMenuItem(value: 'pause', child: Text('暂停当前范围')),
            const PopupMenuItem(value: 'resume', child: Text('继续当前范围')),
            const PopupMenuItem(value: 'retry', child: Text('重试失败项')),
            const PopupMenuItem(value: 'clear', child: Text('清理无内容的下载记录')),
          ],
        ),
      ],
      child: Column(
        children: [
          MediaRecordControls(
            type: _type,
            showTabs: widget.type == null,
            searchHint: '搜索下载作品',
            onTypeChanged: (value) => setState(() => _type = value),
            onQueryChanged: (value) => setState(() => _query = value),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () async {
                await ref
                    .refresh(downloadGroupsProvider.future)
                    .then<void>(
                      (_) {},
                      onError: (
                        Object _,
                        StackTrace _,
                      ) {}, // Shown by groups.when.
                    );
              },
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.only(bottom: AppSpacing.xl),
                children: <Widget>[
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.lg,
                      AppSpacing.sm,
                      AppSpacing.lg,
                      0,
                    ),
                    child: Row(
                      children: [
                        Icon(
                          wifiOnly ? Icons.wifi : Icons.network_check,
                          size: 16,
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        Expanded(
                          child: Text(
                            wifiOnly ? '仅 WiFi · 全部任务' : '允许移动网络',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ),
                        if (notificationVisible == false)
                          IconButton(
                            tooltip: '后台通知不可见',
                            icon: const Icon(Icons.notifications_off_outlined),
                            onPressed: () => showDialog<void>(
                              context: context,
                              builder: (context) => AlertDialog(
                                title: const Text('后台通知不可见'),
                                content: const Text(
                                  '后台下载仍在运行，但系统通知权限未开启，下载通知可能不可见。'
                                  '请在系统设置中允许通知以查看后台进度。',
                                ),
                                actions: [
                                  TextButton(
                                    onPressed: () => Navigator.pop(context),
                                    child: const Text('知道了'),
                                  ),
                                ],
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  groups.when(
                    loading: () => const Padding(
                      padding: EdgeInsets.all(AppSpacing.xl),
                      child: Center(child: CircularProgressIndicator()),
                    ),
                    error: (error, _) => Padding(
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      child: Text('读取下载记录失败：$error'),
                    ),
                    data: (allItems) {
                      final items = query.isEmpty
                          ? allItems
                          : [
                              for (final group in allItems)
                                if (group.title.toLowerCase().contains(query))
                                  group,
                            ];
                      return items.isEmpty
                          ? Padding(
                              padding: const EdgeInsets.only(
                                top: AppSpacing.xl,
                              ),
                              child: query.isEmpty
                                  ? const _EmptyDownloads()
                                  : const Center(child: Text('没有匹配的作品')),
                            )
                          : Column(
                              children: <Widget>[
                                for (final group in items)
                                  Padding(
                                    key: ValueKey((
                                      group.sourceId,
                                      group.remoteId,
                                    )),
                                    padding: const EdgeInsets.fromLTRB(
                                      AppSpacing.lg,
                                      AppSpacing.md,
                                      AppSpacing.lg,
                                      0,
                                    ),
                                    child: _DownloadGroupCard(
                                      group: group,
                                      reading:
                                          reading.asData?.value ?? const {},
                                      readingError: reading.hasError,
                                      onRemove: () =>
                                          unawaited(_confirmRemove(group)),
                                      onEntryAction: _entryAction,
                                      onRetry: () => unawaited(
                                        _retryFailures(
                                          work: (
                                            group.sourceId,
                                            group.remoteId,
                                          ),
                                        ),
                                      ),
                                      onOpenChapter: (entry) =>
                                          unawaited(_openChapter(group, entry)),
                                      onOpen: () => unawaited(_openItem(group)),
                                      onCopyDiagnostic: (entry) =>
                                          unawaited(_copyDiagnostic(entry)),
                                    ),
                                  ),
                              ],
                            );
                    },
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _safeSourceName(String sourceId) {
    if (sourceId == 'local-comic') return '本地漫画';
    try {
      ref.read(preferencesProvider);
      final label = ref.read(librarySourceLabelsProvider)[sourceId];
      if (label != null && label.trim().isNotEmpty) {
        return label.split(' · ').first;
      }
    } catch (_) {
      // Isolated widget tests may omit database/preferences overrides.
    }
    return 'unknown';
  }

  Future<void> _copyDiagnostic(DownloadEntry entry) async {
    final diagnostic = FailureDiagnostic.fromDownload(
      sourceName: _safeSourceName(entry.row.sourceId),
      sourceId: entry.row.sourceId,
      errorMessage: entry.row.errorMessage,
      scheduledRetry: entry.row.retryAt != null,
    );
    await Clipboard.setData(ClipboardData(text: diagnostic.format()));
    if (mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('已复制诊断信息')));
    }
  }

  Future<void> _retryFailures({(String, String)? work}) async {
    try {
      await ref
          .read(downloadsProvider.notifier)
          .retryFailed(type: _type, work: work);
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('重试失败：$error')));
      }
    }
  }

  Future<void> _entryAction(DownloadEntry entry, String action) async {
    final queue = ref.read(downloadsProvider.notifier);
    try {
      switch (action) {
        case 'pause':
          await queue.pauseEntry(entry.row.id);
        case 'resume':
          await queue.resumeEntry(entry.row.id);
        case 'cancel':
          await queue.cancelEntry(entry.row.id);
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('下载操作失败：$error')));
      }
    }
  }

  Future<void> _confirmRemove(DownloadGroup group) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('删除作品下载？'),
        content: Text('将删除「${group.title}」的全部下载任务与离线文件，无法撤销。'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('保留'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('删除下载'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      await ref
          .read(downloadsProvider.notifier)
          .removeItem(group.sourceId, group.remoteId);
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('删除下载失败：$error')));
      }
    }
  }

  Future<void> _reorder(List<DownloadGroup> groups) async {
    final type = _type;
    final entries =
        [
          for (final group in groups)
            for (final entry in group.entries)
              if (_isUpcoming(entry)) entry,
        ]..sort((a, b) {
          final order = a.row.queuePosition.compareTo(b.row.queuePosition);
          return order == 0 ? a.row.id.compareTo(b.row.id) : order;
        });
    final ids = await showDialog<List<int>>(
      context: context,
      builder: (context) => _QueueOrderDialog(entries: entries),
    );
    if (ids == null || !mounted) return;
    try {
      await ref
          .read(downloadsProvider.notifier)
          .reorder(type: type, orderedIds: ids);
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('保存队列顺序失败，请重新打开排序：$error')));
      }
    }
  }

  Future<void> _openChapter(DownloadGroup group, DownloadEntry entry) async {
    final library = ref.read(libraryRepositoryProvider);
    final cached = await library.itemByKey(group.sourceId, group.remoteId);
    final type = group.type;
    if (type == null) return;
    final item =
        cached ??
        MediaItem(
          sourceId: group.sourceId,
          remoteId: group.remoteId,
          type: type,
          title: group.title,
        );
    final cachedChapters = await library.loadChapters(
      group.sourceId,
      group.remoteId,
    );
    final chapters = [
      // Opening an offline episode must not advance into an online-only row.
      for (final download in group.entries)
        if (type != MediaType.anime || download.status == DownloadStatus.done)
          cachedChapters
                  .where(
                    (chapter) =>
                        chapter.sourceId == download.row.chapterSourceId &&
                        chapter.remoteId == download.row.chapterRemoteId,
                  )
                  .firstOrNull ??
              Chapter(
                sourceId: download.row.chapterSourceId,
                remoteId: download.row.chapterRemoteId,
                title: download.chapterTitle,
                volumeTitle: download.volumeTitle,
              ),
    ];
    final index = chapters.indexWhere(
      (chapter) =>
          chapter.sourceId == entry.row.chapterSourceId &&
          chapter.remoteId == entry.row.chapterRemoteId,
    );
    if (!mounted || index < 0) return;
    switch (type) {
      case MediaType.manga:
        unawaited(
          context.push(
            AppRoutes.reader,
            extra: MangaReaderArgs(
              item: item,
              chapters: chapters,
              initialIndex: index,
            ),
          ),
        );
      case MediaType.anime:
        unawaited(
          context.push(
            AppRoutes.player,
            extra: PlayerArgs(
              item: item,
              chapters: chapters,
              initialIndex: index,
              offlineOnly: true,
            ),
          ),
        );
      case MediaType.novel:
        unawaited(
          context.push(
            AppRoutes.novelReader,
            extra: NovelReaderArgs(
              item: item,
              chapters: chapters,
              initialIndex: index,
            ),
          ),
        );
    }
  }

  /// 打开作品详情：优先用缓存的完整快照，取不到就用分组里的基本信息兜底。
  ///
  /// 详情页在来源取数失败时会自动退到本地缓存，所以断网也能走到目录与阅读器。
  Future<void> _openItem(DownloadGroup group) async {
    final library = ref.read(libraryRepositoryProvider);
    final cached = await library.itemByKey(group.sourceId, group.remoteId);
    final item =
        cached ??
        MediaItem(
          sourceId: group.sourceId,
          remoteId: group.remoteId,
          type: group.type ?? MediaType.novel,
          title: group.title,
        );
    if (!mounted) return;
    unawaited(context.push(AppRoutes.detailFor(item), extra: item));
  }

  Future<void> _confirmClear() async {
    final type = _type;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('清理已完成记录'),
        content: const Text('清理没有文件索引或可读正文的记录。'),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('清理'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await ref.read(downloadsProvider.notifier).clearFinished(type: type);
    }
  }
}

bool _isUpcoming(DownloadEntry entry) =>
    entry.status == DownloadStatus.queued ||
    entry.status == DownloadStatus.paused ||
    entry.status == DownloadStatus.failed;

String _bytes(num bytes) {
  if (bytes >= 1048576) return '${(bytes / 1048576).toStringAsFixed(1)} MiB';
  if (bytes >= 1024) return '${(bytes / 1024).toStringAsFixed(1)} KiB';
  return '${bytes.round()} B';
}

/// 该条目自身的实际占用：HLS 清单连同同目录分段，目录汇总其中文件，
/// 线性视频只算视频文件本身，避免把同作品其它章节算进来。
Future<int> _entryBytes(String path) async {
  final actual = storageFilePath(path);
  try {
    final type = await FileSystemEntity.type(actual);
    if (type == FileSystemEntityType.directory) {
      return await VideoDownloader.occupiedBytes(actual);
    }
    if (type != FileSystemEntityType.file) return 0;
    // HLS 下载把 video.m3u8 清单与 part-* 分段放在同一章节目录里。
    if (actual.toLowerCase().endsWith('.m3u8')) {
      return await VideoDownloader.occupiedBytes(File(actual).parent.path);
    }
    return await File(actual).length();
  } on FileSystemException {
    return 0;
  }
}

String _chapterStatus(DownloadEntry entry) {
  final row = entry.row;
  final parts = <String>[entry.status.label];
  if ((entry.status == DownloadStatus.running ||
          entry.status == DownloadStatus.paused) &&
      row.progress > 0) {
    parts.add('${(row.progress * 100).round()}%');
  }
  if (entry.type == MediaType.manga && entry.status != DownloadStatus.done) {
    parts.add('${row.completedPages}/${row.totalPages ?? '?'} 页');
  }
  if (entry.status == DownloadStatus.running && row.speedBytesPerSecond > 0) {
    parts.add('${_bytes(row.speedBytesPerSecond)}/s');
  }
  return parts.join(' · ');
}

class _DownloadGroupCard extends StatefulWidget {
  const _DownloadGroupCard({
    required this.group,
    required this.onRemove,
    required this.onEntryAction,
    required this.onRetry,
    required this.onOpenChapter,
    required this.onOpen,
    required this.onCopyDiagnostic,
    required this.reading,
    required this.readingError,
  });

  final Map<(String, String, String, String), ChapterReadingProgress> reading;
  final bool readingError;
  final DownloadGroup group;
  final VoidCallback onRemove;
  final Future<void> Function(DownloadEntry, String) onEntryAction;
  final VoidCallback onRetry;
  final ValueChanged<DownloadEntry> onOpenChapter;
  final VoidCallback onOpen;
  final ValueChanged<DownloadEntry> onCopyDiagnostic;

  @override
  State<_DownloadGroupCard> createState() => _DownloadGroupCardState();
}

class _DownloadGroupCardState extends State<_DownloadGroupCard> {
  bool _expanded = false;

  void _toggle() => setState(() => _expanded = !_expanded);

  @override
  Widget build(BuildContext context) {
    final group = widget.group;
    ChapterReadingProgress? progressOf(DownloadEntry entry) =>
        widget.reading[(
          group.sourceId,
          group.remoteId,
          entry.row.chapterSourceId,
          entry.row.chapterRemoteId,
        )];
    final completed =
        group.entries.isNotEmpty &&
        group.entries.every((entry) => progressOf(entry)?.isComplete == true);
    ChapterReadingProgress? latest;
    for (final entry in group.entries) {
      final state = progressOf(entry);
      if (state?.visitedAt != null &&
          (latest?.visitedAt == null ||
              state!.visitedAt!.isAfter(latest!.visitedAt!))) {
        latest = state;
      }
    }
    final lastPosition = group.type == null ? null : latest?.label(group.type!);
    final colorScheme = Theme.of(context).colorScheme;
    final running = group.entries.where(
      (entry) => entry.status == DownloadStatus.running,
    );
    final active = group.entries
        .where(
          (entry) =>
              entry.status == DownloadStatus.running ||
              entry.status == DownloadStatus.queued,
        )
        .toList();
    final paused = group.entries
        .where(
          (entry) =>
              entry.status == DownloadStatus.paused &&
              entry.row.sourceId != 'local-comic' &&
              !entry.canRetry,
        )
        .toList();
    final failed = group.entries.where((entry) => entry.canRetry).length;
    final speed = running.fold<double>(
      0,
      (total, entry) => total + entry.row.speedBytesPerSecond,
    );
    final progress = group.entries.isEmpty
        ? 0.0
        : group.entries.fold<double>(
                0,
                (total, entry) =>
                    total +
                    (entry.status == DownloadStatus.done
                        ? 1.0
                        : entry.row.progress.clamp(0.0, 1.0)),
              ) /
              group.entries.length;
    final status = StringBuffer(
      '${group.doneCount}/${group.entries.length} 已完成',
    );
    if (failed > 0) status.write(' · $failed 失败');
    // Collapsed shows the aggregate transfer speed; expanded leaves the
    // per-chapter rows as the single source of speed and progress.
    if (!_expanded && running.isNotEmpty && speed > 0) {
      status.write(' · ${_bytes(speed)}/s');
    }
    Future<void> act(String action, List<DownloadEntry> entries) async {
      for (final entry in entries) {
        await widget.onEntryAction(entry, action);
      }
    }

    return Card(
      margin: EdgeInsets.zero,
      elevation: 0,
      color: colorScheme.surfaceContainerLow,
      shape: RoundedRectangleBorder(
        borderRadius: AppRadius.cardRadius,
        side: BorderSide(color: colorScheme.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            key: const ValueKey('download-group-header'),
            onTap: _toggle,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                AppSpacing.xs,
                AppSpacing.xs,
                AppSpacing.xs,
              ),
              child: Row(
                children: [
                  Tooltip(
                    message:
                        '${group.type?.label ?? '下载'} · 来源：${group.sourceId}',
                    child: Icon(
                      switch (group.type) {
                        MediaType.manga => Icons.menu_book_outlined,
                        MediaType.anime => Icons.movie_outlined,
                        MediaType.novel => Icons.article_outlined,
                        null => Icons.download_outlined,
                      },
                      size: 20,
                      color: colorScheme.primary,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          group.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(
                                color: completed
                                    ? colorScheme.onSurface.withValues(
                                        alpha: 0.45,
                                      )
                                    : null,
                              ),
                        ),
                        const SizedBox(height: 2),
                        if (widget.readingError)
                          Text(
                            '读取观看进度失败',
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(color: colorScheme.error),
                          ),
                        if (!_expanded && latest != null)
                          Text(
                            [latest.chapterTitle, ?lastPosition].join(' · '),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(color: colorScheme.primary),
                          ),
                        Text(
                          '$status',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(color: colorScheme.onSurfaceVariant),
                        ),
                      ],
                    ),
                  ),
                  if (active.isNotEmpty)
                    _DownloadIconButton(
                      tooltip: '暂停此作品',
                      icon: Icons.pause_rounded,
                      onPressed: () => unawaited(act('pause', active)),
                    ),
                  if (paused.isNotEmpty)
                    _DownloadIconButton(
                      tooltip: '继续此作品',
                      icon: Icons.play_arrow_rounded,
                      onPressed: () => unawaited(act('resume', paused)),
                    ),
                  if (failed > 0)
                    _DownloadIconButton(
                      tooltip: '重试此作品',
                      icon: Icons.refresh_rounded,
                      onPressed: widget.onRetry,
                    ),
                  PopupMenuButton<String>(
                    tooltip: '作品下载操作',
                    iconSize: 20,
                    padding: EdgeInsets.zero,
                    style: IconButton.styleFrom(
                      minimumSize: const Size(36, 36),
                      padding: EdgeInsets.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    onSelected: (action) {
                      if (action == 'open') widget.onOpen();
                      if (action == 'remove') widget.onRemove();
                    },
                    itemBuilder: (_) => const [
                      PopupMenuItem(value: 'open', child: Text('打开作品详情')),
                      PopupMenuItem(value: 'remove', child: Text('删除作品下载…')),
                    ],
                  ),
                  AnimatedRotation(
                    turns: _expanded ? 0.5 : 0,
                    duration: const Duration(milliseconds: 200),
                    curve: Curves.easeInOutCubic,
                    child: Icon(
                      Icons.expand_more,
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeInOutCubic,
            alignment: Alignment.topCenter,
            child: _expanded
                ? Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.md,
                      0,
                      AppSpacing.md,
                      AppSpacing.xs,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (
                          var index = 0;
                          index < group.entries.length;
                          index++
                        ) ...[
                          if (index > 0) const Divider(height: 1),
                          _DownloadChapterTile(
                            key: ValueKey(group.entries[index].row.id),
                            entry: group.entries[index],
                            reading: progressOf(group.entries[index]),
                            onAction: (action) => unawaited(
                              widget.onEntryAction(
                                group.entries[index],
                                action,
                              ),
                            ),
                            onOpen: () =>
                                widget.onOpenChapter(group.entries[index]),
                            onCopyDiagnostic: () =>
                                widget.onCopyDiagnostic(group.entries[index]),
                          ),
                        ],
                      ],
                    ),
                  )
                : const SizedBox(width: double.infinity),
          ),
          if (!_expanded && group.doneCount < group.entries.length)
            LinearProgressIndicator(value: progress, minHeight: 3),
        ],
      ),
    );
  }
}

class _DownloadChapterTile extends StatelessWidget {
  const _DownloadChapterTile({
    super.key,
    required this.entry,
    this.reading,
    required this.onAction,
    required this.onOpen,
    required this.onCopyDiagnostic,
  });
  final DownloadEntry entry;
  final ChapterReadingProgress? reading;
  final ValueChanged<String> onAction;
  final VoidCallback onOpen;
  final VoidCallback onCopyDiagnostic;

  @override
  Widget build(BuildContext context) {
    final row = entry.row;
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final running = entry.status == DownloadStatus.running;
    final error = row.errorMessage?.trim();
    final hasError = error != null && error.isNotEmpty;
    final quality = row.videoHeight;
    final readingLabel = entry.type == null
        ? null
        : reading?.label(entry.type!);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(
                switch (entry.status) {
                  DownloadStatus.done => Icons.check_circle_outline,
                  DownloadStatus.running => Icons.downloading,
                  DownloadStatus.failed => Icons.error_outline,
                  DownloadStatus.paused => Icons.pause_circle_outline,
                  DownloadStatus.queued => Icons.schedule,
                },
                size: 18,
                color: hasError
                    ? colorScheme.error
                    : colorScheme.onSurfaceVariant,
              ),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            entry.chapterTitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.titleSmall?.copyWith(
                              color: reading?.isComplete == true
                                  ? colorScheme.onSurface.withValues(
                                      alpha: 0.45,
                                    )
                                  : null,
                            ),
                          ),
                        ),
                        if (quality != null && quality > 0) ...[
                          const SizedBox(width: AppSpacing.xs),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 1,
                            ),
                            decoration: BoxDecoration(
                              color: colorScheme.surfaceContainerHighest,
                              borderRadius: BorderRadius.circular(
                                AppRadius.control,
                              ),
                            ),
                            child: Text(
                              '${quality}p',
                              style: textTheme.labelSmall?.copyWith(
                                color: colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      [?readingLabel, _chapterStatus(entry)].join(' · '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.bodySmall?.copyWith(
                        color: hasError
                            ? colorScheme.error
                            : colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              _DownloadIconButton(
                tooltip: hasError ? '查看下载错误与详情' : '查看下载详情',
                icon: hasError ? Icons.error_outline : Icons.info_outline,
                color: hasError ? colorScheme.error : null,
                onPressed: () => _showDetails(context, hasError: hasError),
              ),
              if (running || entry.status == DownloadStatus.queued)
                _DownloadIconButton(
                  tooltip: '暂停',
                  icon: Icons.pause_rounded,
                  onPressed: () => onAction('pause'),
                ),
              if (entry.status == DownloadStatus.paused || entry.canRetry)
                _DownloadIconButton(
                  tooltip: entry.canRetry ? '立即重试' : '继续',
                  icon: entry.canRetry
                      ? Icons.refresh_rounded
                      : Icons.play_arrow_rounded,
                  onPressed: row.sourceId == 'local-comic'
                      ? null
                      : () => onAction('resume'),
                ),
              _DownloadIconButton(
                tooltip: entry.status == DownloadStatus.done ? '移除下载' : '取消任务',
                icon: Icons.delete_outline,
                onPressed: () => _confirmRemove(context),
              ),
              if (entry.status == DownloadStatus.done && entry.type != null)
                _DownloadIconButton(
                  tooltip: entry.type == MediaType.anime ? '播放已下载视频' : '打开章节',
                  icon: entry.type == MediaType.anime
                      ? Icons.play_arrow_rounded
                      : Icons.menu_book_outlined,
                  onPressed: onOpen,
                ),
              if (entry.type == MediaType.manga &&
                  entry.status != DownloadStatus.done &&
                  row.path != null)
                _PartialChapterAction(entry: entry, onOpen: onOpen),
            ],
          ),
          if (running) ...[
            const SizedBox(height: AppSpacing.xxs),
            LinearProgressIndicator(
              value: row.progress.clamp(0.0, 1.0),
              minHeight: 3,
            ),
          ],
          if (row.retryAt != null &&
              (entry.status == DownloadStatus.queued ||
                  entry.status == DownloadStatus.failed)) ...[
            const SizedBox(height: AppSpacing.xxs),
            _RetryWaiting(at: row.retryAt!, count: row.retryCount),
          ],
        ],
      ),
    );
  }

  Future<void> _confirmRemove(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('移除章节下载？'),
        content: Text('将移除「${entry.chapterTitle}」的任务与离线文件，无法撤销。'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('保留'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('确认移除'),
          ),
        ],
      ),
    );
    if (confirmed == true) onAction('cancel');
  }

  void _showDetails(BuildContext context, {required bool hasError}) {
    showDialog<void>(
      context: context,
      builder: (context) => _DownloadDetailsDialog(
        entry: entry,
        hasError: hasError,
        onCopyDiagnostic: hasError || entry.status == DownloadStatus.failed
            ? onCopyDiagnostic
            : null,
      ),
    );
  }
}

/// 下载详情：仅在打开对话框时读取该条目自身的本地占用，列表滚动不触发磁盘扫描。
class _DownloadDetailsDialog extends StatefulWidget {
  const _DownloadDetailsDialog({
    required this.entry,
    required this.hasError,
    this.onCopyDiagnostic,
  });
  final DownloadEntry entry;
  final bool hasError;
  final VoidCallback? onCopyDiagnostic;

  @override
  State<_DownloadDetailsDialog> createState() => _DownloadDetailsDialogState();
}

class _DownloadDetailsDialogState extends State<_DownloadDetailsDialog> {
  late final Future<int?> _size = _loadSize();

  Future<int?> _loadSize() {
    final path = widget.entry.row.path;
    return path == null ? Future<int?>.value() : _entryBytes(path);
  }

  @override
  Widget build(BuildContext context) {
    final entry = widget.entry;
    final row = entry.row;
    final error = row.errorMessage?.trim();
    return AlertDialog(
      title: Text(entry.chapterTitle),
      content: SingleChildScrollView(
        child: FutureBuilder<int?>(
          future: _size,
          builder: (context, snapshot) => SelectableText(
            [
              if (entry.volumeTitle?.isNotEmpty == true) entry.volumeTitle!,
              '${entry.status.label} · ${(row.progress * 100).round()}%',
              '${_bytes(row.receivedBytes)} / '
                  '${row.totalBytes == null ? '未知大小' : _bytes(row.totalBytes!)}',
              if (row.videoHeight != null && row.videoHeight! > 0)
                '实际画质 ${row.videoHeight}p',
              if (entry.type == MediaType.manga)
                '已保存 ${row.completedPages} / ${row.totalPages ?? '?'} 页',
              if (row.retryCount > 0) '已重试 ${row.retryCount} 次',
              if (row.path != null)
                snapshot.hasData
                    ? '本地占用 ${_bytes(snapshot.data!)}'
                    : snapshot.hasError
                    ? '本地占用 读取失败'
                    : '本地占用 计算中…',
              if (widget.hasError && error != null) error,
            ].join('\n\n'),
          ),
        ),
      ),
      actions: [
        if (widget.onCopyDiagnostic != null)
          TextButton.icon(
            onPressed: widget.onCopyDiagnostic,
            icon: const Icon(Icons.copy_outlined, size: 18),
            label: const Text('复制诊断'),
          ),
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('关闭'),
        ),
      ],
    );
  }
}

class _DownloadIconButton extends StatelessWidget {
  const _DownloadIconButton({
    required this.tooltip,
    required this.icon,
    required this.onPressed,
    this.color,
  });

  final String tooltip;
  final IconData icon;
  final VoidCallback? onPressed;
  final Color? color;

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: tooltip,
    onPressed: onPressed,
    icon: Icon(icon, size: 20, color: color),
    visualDensity: VisualDensity.compact,
    padding: EdgeInsets.zero,
    constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
  );
}

class _RetryWaiting extends StatefulWidget {
  const _RetryWaiting({required this.at, required this.count});
  final DateTime at;
  final int count;
  @override
  State<_RetryWaiting> createState() => _RetryWaitingState();
}

class _RetryWaitingState extends State<_RetryWaiting> {
  Timer? _timer;
  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final seconds = widget.at.difference(DateTime.now()).inSeconds;
    return Text(
      seconds > 0
          ? '自动重试等待 ${seconds}s · 已重试 ${widget.count} 次'
          : '等待自动重试 · 已重试 ${widget.count} 次',
    );
  }
}

class _PartialChapterAction extends StatefulWidget {
  const _PartialChapterAction({required this.entry, required this.onOpen});
  final DownloadEntry entry;
  final VoidCallback onOpen;
  @override
  State<_PartialChapterAction> createState() => _PartialChapterActionState();
}

class _PartialChapterActionState extends State<_PartialChapterAction> {
  late Future<bool> _available = _load();
  Future<bool> _load() async {
    final path = widget.entry.row.path;
    if (path == null) return false;
    final manifest = await DownloadManifest.read(path);
    // Manifest.read verifies partial page paths, byte lengths and checksums.
    return manifest != null && manifest.files.isNotEmpty;
  }

  @override
  void didUpdateWidget(_PartialChapterAction oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.entry.row.path != widget.entry.row.path ||
        oldWidget.entry.row.completedPages != widget.entry.row.completedPages ||
        oldWidget.entry.row.status != widget.entry.row.status) {
      _available = _load();
    }
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<bool>(
    future: _available,
    builder: (context, snapshot) => snapshot.data == true
        ? _DownloadIconButton(
            onPressed: widget.onOpen,
            tooltip: '阅读已下载页面',
            icon: Icons.menu_book_outlined,
          )
        : const SizedBox.shrink(),
  );
}

class _QueueOrderDialog extends StatefulWidget {
  const _QueueOrderDialog({required this.entries});
  final List<DownloadEntry> entries;
  @override
  State<_QueueOrderDialog> createState() => _QueueOrderDialogState();
}

class _QueueOrderDialogState extends State<_QueueOrderDialog> {
  late final List<DownloadEntry> _entries = [...widget.entries];
  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('待下载顺序'),
    content: SizedBox(
      width: 480,
      height: 400,
      child: Column(
        children: [
          const Text('拖动调整当前媒体的待下载任务，从下一任务生效。'),
          Expanded(
            child: ReorderableListView.builder(
              itemCount: _entries.length,
              onReorderItem: (oldIndex, newIndex) => setState(() {
                _entries.insert(newIndex, _entries.removeAt(oldIndex));
              }),
              itemBuilder: (context, index) {
                final entry = _entries[index];
                return ListTile(
                  key: ValueKey(entry.row.id),
                  title: Text(entry.chapterTitle),
                  subtitle: Text('${entry.itemTitle} · ${entry.status.label}'),
                  trailing: Padding(
                    padding: const EdgeInsets.only(right: 36),
                    child: Text('${index + 1}'),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('取消'),
      ),
      FilledButton(
        onPressed: () => Navigator.pop(context, [
          for (final entry in _entries) entry.row.id,
        ]),
        child: const Text('保存顺序'),
      ),
    ],
  );
}

class _EmptyDownloads extends StatelessWidget {
  const _EmptyDownloads();

  @override
  Widget build(BuildContext context) {
    final palette = Theme.of(context).colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(Icons.download_outlined, size: 44, color: palette.primary),
            const SizedBox(height: AppSpacing.sm),
            Text('还没有下载内容', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: AppSpacing.xxs),
            Text(
              '在作品详情页点「下载」，小说正文、漫画图片与番剧视频会存到本地，离线也能读。',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}
