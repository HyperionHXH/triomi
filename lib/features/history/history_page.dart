import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/models/chapter.dart';
import '../../core/models/media_type.dart';
import '../../core/models/source_descriptor.dart';
import '../../core/router/app_router.dart';
import '../../core/source/source_providers.dart';
import '../../core/source/source_registry.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/widgets/page_scaffold.dart';
import '../discover/widgets/media_item_card.dart';
import '../downloads/data/download_providers.dart';
import '../library/data/anime_identity_repository.dart';
import '../library/data/library_providers.dart';
import '../library/data/library_repository.dart';
import '../novel/reader/novel_reader_page.dart';
import '../player/player_page.dart';
import '../reader/manga_reader_page.dart';

/// 阅读历史。
///
/// 每条记录带作品与章节信息（目录未缓存时章节标题会降级显示，而不是整条消失）。
class HistoryPage extends ConsumerWidget {
  const HistoryPage({super.key, this.type});
  final MediaType? type;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final history = ref.watch(historyByTypeProvider(type));

    return PageScaffold(
      title: type == null ? '全部历史' : '${type!.label}历史',
      actions: <Widget>[
        IconButton(
          tooltip: '清空历史',
          onPressed: () => _confirmClear(context, ref),
          icon: const Icon(Icons.delete_sweep_outlined),
        ),
      ],
      child: history.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => EmptyStateView(
          icon: Icons.error_outline,
          title: '历史加载失败',
          message: '$error',
        ),
        data: (entries) {
          if (entries.isEmpty) {
            return const EmptyStateView(
              icon: Icons.history,
              title: '还没有阅读记录',
              message: '开始阅读后，这里会按时间列出最近看过的章节。',
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
            itemCount: entries.length,
            separatorBuilder: (context, index) =>
                Divider(height: 1, indent: 72, color: context.palette.divider),
            itemBuilder: (context, index) {
              final entry = entries[index];
              final item = entry.item;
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
                    child: MediaCover(
                      url: item?.coverUrl,
                      sourceId: entry.sourceId,
                    ),
                  ),
                ),
                title: Text(
                  item?.title ?? '来源已移除的作品',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                subtitle: Text(
                  <String>[
                    entry.chapterTitle,
                    if (item?.type == MediaType.manga)
                      '第 ${entry.position.floor() + 1} 页',
                    if (item?.type == MediaType.novel) '已保存阅读位置',
                    if (item?.type == MediaType.anime)
                      '已观看 ${_formatPosition(entry.position)}',
                    _formatTime(entry.visitedAt),
                  ].join('  ·  '),
                  softWrap: true,
                  style: Theme.of(context).textTheme.bodySmall
                      ?.copyWith(color: context.palette.mutedForeground),
                ),
                trailing: item == null
                    ? null
                    : IconButton(
                        tooltip: item.type == MediaType.anime ? '继续观看' : '继续阅读',
                        icon: const Icon(Icons.play_arrow_rounded),
                        onPressed: () => _resume(context, ref, entry),
                      ),
                onTap: item == null
                    ? null
                    : () =>
                          context.push(AppRoutes.detailFor(item), extra: item),
              );
            },
          );
        },
      ),
    );
  }

  Future<void> _resume(
    BuildContext context,
    WidgetRef ref,
    HistoryView entry,
  ) async {
    final item = entry.item!;
    final route = ModalRoute.of(context);
    final library = ref.read(libraryRepositoryProvider);
    var chapters = await library.loadChapters(entry.sourceId, entry.remoteId);
    if (!context.mounted || route?.isCurrent == false) return;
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
        entry.chapterRemoteId,
        workId: item.remoteId,
        chapterSourceId: item.sourceId,
      );
      if (!context.mounted || route?.isCurrent == false) return;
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
        if (!context.mounted || route?.isCurrent == false) return;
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
          if (!context.mounted || route?.isCurrent == false) return;
          await context.push<void>(
            AppRoutes.detailFor(subject),
            extra: subject,
          );
          return;
        }
      }
    }
    if (index < 0) {
      await context.push<void>(AppRoutes.detailFor(item), extra: item);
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
  }

  static String _formatPosition(double seconds) {
    final total = seconds.floor();
    final duration = Duration(seconds: total);
    String pair(int value) => value.toString().padLeft(2, '0');
    final clock =
        '${pair(duration.inMinutes.remainder(60))}:${pair(duration.inSeconds.remainder(60))}';
    return duration.inHours == 0 ? clock : '${duration.inHours}:$clock';
  }

  Future<void> _confirmClear(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('清空阅读历史'),
        content: Text('将删除本机${type?.label ?? '全部内容'}的历史记录，收藏与缓存不受影响。'),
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
    if (confirmed != true) return;
    await ref.read(libraryRepositoryProvider).clearHistory(type: type);
    ref.invalidate(historyByTypeProvider(type));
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
