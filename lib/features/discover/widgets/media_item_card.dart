import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/models/media_item.dart';
import '../../../core/models/media_type.dart';
import '../../../core/router/app_router.dart';
import '../../../core/source/bangumi_route_policy.dart';
import '../../../core/source/source_providers.dart';
import '../../../core/storage/cover_store.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/source_network_image.dart';
import '../../local/local_archive_image.dart';
import '../../local/local_manga_source.dart';

/// 响应式作品集合：发现用封面网格，其他页面保留窄屏列表。
///
/// 发现页与搜索结果共用同一实现，保证两处的排版与跳转行为一致。
class MediaItemCollection extends StatelessWidget {
  const MediaItemCollection({
    super.key,
    required this.items,
    required this.sourceName,
    this.sourceNameOf,
    this.padding = const EdgeInsets.only(bottom: AppSpacing.lg),
    this.onTapItem,
    this.onLongPressItem,
    this.badgeOf,
    this.header,
    this.actionOf,
    this.footer,
    this.controller,
    this.preferGrid = false,
    this.showMetadata = true,
  });

  final List<MediaItem> items;
  final String sourceName;
  final String Function(MediaItem item)? sourceNameOf;
  final EdgeInsets padding;

  /// 集合顶部的附加内容，与作品和尾部共享同一个滚动视口。
  final Widget? header;

  /// 列表尾部的附加内容（如「已经到底了」提示、加载指示器）。
  final Widget? footer;
  final ScrollController? controller;
  final bool preferGrid;
  final bool showMetadata;

  /// 自定义点击行为；不传时默认进入详情页。
  final void Function(MediaItem item)? onTapItem;

  /// 长按行为（书架用它做「移出书架」）。
  final void Function(MediaItem item)? onLongPressItem;

  /// 右上角角标文案（书架用它显示阅读进度）。
  final String? Function(MediaItem item)? badgeOf;
  final Widget? Function(MediaItem item)? actionOf;

  @override
  Widget build(BuildContext context) {
    final appearance = CoverAppearance.of(context);
    final isCompact =
        AppBreakpoints.of(MediaQuery.sizeOf(context).width) ==
        WindowSizeClass.compact;

    void open(MediaItem item) {
      final handler = onTapItem;
      if (handler != null) {
        handler(item);
        return;
      }
      context.push(AppRoutes.detailFor(item), extra: item);
    }

    final leading = header == null ? 0 : 1;
    final extra = leading + (footer == null ? 0 : 1);
    Map<(String, String, MediaType), int>? indices;
    int? indexOfKey(Key key) {
      if (key is! ValueKey<(String, String, MediaType)>) return null;
      indices ??= {
        for (var index = 0; index < items.length; index++)
          (items[index].sourceId, items[index].remoteId, items[index].type):
              index,
      };
      return indices![key.value];
    }

    final useList = switch (appearance.layout) {
      CoverLayout.list => true,
      CoverLayout.grid => false,
      CoverLayout.adaptive => isCompact && !preferGrid,
    };
    if (useList) {
      return ListView.builder(
        controller: controller,
        physics: const AlwaysScrollableScrollPhysics(),
        key: PageStorageKey('media/list/$sourceName'),
        padding: padding,
        itemCount: items.length + extra,
        findChildIndexCallback: (key) {
          final index = indexOfKey(key);
          return index == null ? null : index + leading;
        },
        itemBuilder: (context, index) {
          if (header != null && index == 0) return header!;
          final itemIndex = index - leading;
          if (footer != null && itemIndex == items.length) return footer!;
          final item = items[itemIndex];
          final action = actionOf?.call(item);
          final row = MediaItemRow(
            item: item,
            sourceName: sourceNameOf?.call(item) ?? sourceName,
            showMetadata: showMetadata,
            badge: badgeOf?.call(item),
            onTap: () => open(item),
            onLongPress: onLongPressItem == null
                ? null
                : () => onLongPressItem!(item),
          );
          return KeyedSubtree(
            key: ValueKey((item.sourceId, item.remoteId, item.type)),
            child: action == null
                ? row
                : Row(
                    children: [
                      Expanded(child: row),
                      action,
                    ],
                  ),
          );
        },
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth - padding.horizontal;
        final scaler = MediaQuery.textScalerOf(context);
        final minimumWidth =
            appearance.minimumCardWidth *
            (scaler.scale(13) / 13).clamp(1.0, 2.5);
        final animeGrid =
            items.isNotEmpty &&
            items.every((item) => item.type == MediaType.anime);
        final columns = animeGrid && constraints.maxWidth < 600
            ? 3
            : ((width + appearance.gap) / (minimumWidth + appearance.gap))
                  .floor()
                  .clamp(1, 8);
        final coverWidth = (width - (columns - 1) * appearance.gap) / columns;
        // A mixed auto grid reserves portrait-height cells, but every cover
        // keeps its own type's exact ratio rather than stretching anime.
        final hasPortrait =
            appearance.shape == CoverShape.auto &&
            items.any((item) => item.type != MediaType.anime);
        final ratio = appearance.ratio(isAnime: !hasPortrait);
        return CustomScrollView(
          controller: controller,
          key: PageStorageKey('media/grid/$sourceName'),
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            if (header != null) SliverToBoxAdapter(child: header),
            SliverPadding(
              padding: padding,
              sliver: SliverGrid(
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: columns,
                  crossAxisSpacing: appearance.gap,
                  mainAxisSpacing: appearance.gap * 2,
                  mainAxisExtent:
                      coverWidth / ratio +
                      scaler.scale(13) * 2.8 +
                      (showMetadata ? scaler.scale(11) * 1.4 : 0) +
                      appearance.gap +
                      4,
                ),
                delegate: SliverChildBuilderDelegate(
                  (context, index) {
                    final item = items[index];
                    final action = actionOf?.call(item);
                    final card = MediaItemCard(
                      item: item,
                      sourceName: sourceNameOf?.call(item) ?? sourceName,
                      showMetadata: showMetadata,
                      badge: badgeOf?.call(item),
                      onTap: () => open(item),
                      onLongPress: onLongPressItem == null
                          ? null
                          : () => onLongPressItem!(item),
                    );
                    return KeyedSubtree(
                      key: ValueKey((item.sourceId, item.remoteId, item.type)),
                      child: action == null
                          ? card
                          : Stack(
                              children: [
                                Positioned.fill(child: card),
                                Positioned(top: 2, right: 2, child: action),
                              ],
                            ),
                    );
                  },
                  childCount: items.length,
                  findChildIndexCallback: indexOfKey,
                ),
              ),
            ),
            if (footer != null) SliverToBoxAdapter(child: footer),
          ],
        );
      },
    );
  }
}

/// 作品卡片（网格用）。
///
/// 封面沿用统一加载/失败占位实现，比例与密度由外观设置控制。
class MediaItemCard extends StatelessWidget {
  const MediaItemCard({
    super.key,
    required this.item,
    required this.sourceName,
    this.onTap,
    this.onLongPress,
    this.badge,
    this.showMetadata = true,
    this.isRead = false,
  });

  final MediaItem item;
  final String sourceName;
  final bool showMetadata;
  final bool isRead;
  final VoidCallback? onTap;

  /// 长按行为（书架用它做「移出书架」）。
  final VoidCallback? onLongPress;

  /// 封面右上角角标（阅读进度 / 未读章数）。
  final String? badge;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = context.palette;
    final status = item.statusLabel;

    return InkWell(
      onTap: onTap,
      onLongPress: onLongPress,
      onSecondaryTap: onLongPress,
      borderRadius: AppRadius.cardRadius,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Flexible(
            fit: FlexFit.loose,
            child: AspectRatio(
              aspectRatio: CoverAppearance.of(context)
                  .ratio(isAnime: item.type == MediaType.anime),
              child: Stack(
                fit: StackFit.expand,
                children: <Widget>[
                  ClipRRect(
                    borderRadius: AppRadius.cardRadius,
                    child: MediaCover(
                      url: item.coverUrl,
                      sourceId: item.sourceId,
                    ),
                  ),
                  if (badge != null)
                    Positioned(
                      right: AppSpacing.xxs,
                      left: AppSpacing.xxs,
                      top: AppSpacing.xxs,
                      child: Align(
                        alignment: Alignment.topRight,
                        child: _MediaBadge(text: badge!),
                      ),
                    ),
                ],
              ),
            ),
          ),
          SizedBox(height: CoverAppearance.of(context).gap),
          SizedBox(
            height: MediaQuery.textScalerOf(context).scale(13) * 2.8,
            child: Text(
              item.title,
              maxLines: 2,
              semanticsLabel: item.title,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodySmall?.copyWith(
                color: isRead
                    ? theme.colorScheme.onSurface.withValues(alpha: 0.45)
                    : theme.colorScheme.onSurface,
                fontSize: 13,
                height: 1.4,
                fontWeight: AppTypography.medium,
              ),
            ),
          ),
          if (showMetadata && (sourceName.isNotEmpty || status != null)) ...[
            const SizedBox(height: 2),
            SizedBox(
              height: MediaQuery.textScalerOf(context).scale(11) * 1.4 + 2,
              child: Text(
                <String>[
                  if (sourceName.isNotEmpty) sourceName,
                  ?status,
                ].join(' · '),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: palette.mutedForeground,
                  fontSize: 11,
                  height: 1.4,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// 作品条目（列表用，带横向封面缩略图）。
class MediaItemRow extends StatelessWidget {
  const MediaItemRow({
    super.key,
    required this.item,
    required this.sourceName,
    this.onTap,
    this.onLongPress,
    this.badge,
    this.showMetadata = true,
    this.isRead = false,
  });

  final MediaItem item;
  final String sourceName;
  final bool showMetadata;
  final bool isRead;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final String? badge;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = context.palette;
    final status = item.statusLabel;

    final appearance = CoverAppearance.of(context);
    return InkWell(
      onTap: onTap,
      onLongPress: onLongPress,
      onSecondaryTap: onLongPress,
      borderRadius: AppRadius.cardRadius,
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: appearance.gap,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: AppRadius.controlRadius,
              child: SizedBox(
                width:
                    56 *
                    appearance.ratio(isAnime: item.type == MediaType.anime),
                height: 56,
                child: MediaCover(url: item.coverUrl, sourceId: item.sourceId),
              ),
            ),
            SizedBox(width: appearance.gap),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.title,
                    semanticsLabel: item.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: isRead
                          ? theme.colorScheme.onSurface.withValues(alpha: 0.45)
                          : null,
                    ),
                  ),
                  if (showMetadata &&
                      (sourceName.isNotEmpty ||
                          item.author?.isNotEmpty == true ||
                          status != null))
                    Text(
                      <String>[
                        if (sourceName.isNotEmpty) sourceName,
                        if (item.author != null && item.author!.isNotEmpty)
                          item.author!,
                        ?status,
                      ].join(' · '),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: palette.mutedForeground,
                      ),
                    ),
                  if (badge != null) _MediaBadge(text: badge!),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MediaBadge extends StatelessWidget {
  const _MediaBadge({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs, vertical: 2),
    decoration: BoxDecoration(
      color: context.palette.updateBadge,
      borderRadius: AppRadius.pillRadius,
    ),
    child: Text(
      text,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      semanticsLabel: text,
      style: Theme.of(context).textTheme.bodySmall
          ?.copyWith(fontSize: 11, color: const Color(0xFF1A1A1A)),
    ),
  );
}

/// 封面图：地址缺失或加载失败时落回占位底色，不允许破图撑坏布局。
class MediaCover extends ConsumerStatefulWidget {
  const MediaCover({
    super.key,
    required this.url,
    this.sourceId = 'images',
    this.fit = BoxFit.cover,
    this.keepFrame = false,
  });

  final String? url;
  final String sourceId;
  final BoxFit fit;
  final bool keepFrame;
  @override
  ConsumerState<MediaCover> createState() => _MediaCoverState();
}

class _MediaCoverState extends ConsumerState<MediaCover> {
  Uint8List? _localBytes;
  String? _displayedUrl;
  bool _checkingLocal = false;
  int _localGeneration = 0;

  static String? _tryLocalFilePath(String url) {
    final uri = Uri.tryParse(url);
    if (uri == null ||
        uri.scheme != 'file' ||
        uri.host.isNotEmpty ||
        uri.hasQuery ||
        uri.hasFragment ||
        !uri.path.startsWith('/')) {
      return null;
    }
    try {
      return uri.toFilePath();
    } catch (_) {
      return null;
    }
  }

  static bool _isLocalScheme(String url) =>
      url.startsWith('file:') ||
      url.startsWith('${LocalArchiveImageUri.scheme}:');

  void _prepare() {
    final generation = ++_localGeneration;
    final url = widget.url;
    if (url == null ||
        url.isEmpty ||
        _isLocalScheme(url) ||
        const BangumiRoutePolicy().isPublicCover(url)) {
      // Public covers and local file/archive covers read disk directly.
      _displayedUrl = url == '' ? null : url;
      _localBytes = null;
      _checkingLocal = false;
      return;
    }
    _checkingLocal = true;
    unawaited(() async {
      Uint8List? bytes;
      try {
        bytes = await (await CoverStore.open()).read(url);
      } catch (_) {
        // Offline cache failure still permits a network image.
      }
      if (!mounted || _localGeneration != generation) return;
      setState(() {
        _localBytes = bytes;
        _displayedUrl = url;
        _checkingLocal = false;
      });
    }());
  }

  @override
  void initState() {
    super.initState();
    _prepare();
  }

  @override
  void didUpdateWidget(MediaCover oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.url != widget.url || oldWidget.sourceId != widget.sourceId) {
      _prepare();
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final placeholder = ColoredBox(
      color: palette.coverPlaceholder,
      child: Icon(
        Icons.image_outlined,
        color: palette.mutedForeground,
        size: 20,
      ),
    );

    final value = _displayedUrl;
    if (value == null || (_checkingLocal && !widget.keepFrame)) {
      return placeholder;
    }
    Widget image(ImageProvider provider, {ImageErrorWidgetBuilder? onError}) =>
        Image(
          image: provider,
          fit: widget.fit,
          gaplessPlayback: widget.keepFrame,
          frameBuilder: (_, child, frame, synchronous) =>
              frame != null || synchronous
              ? child
              : Stack(fit: StackFit.expand, children: [placeholder, child]),
          errorBuilder: onError ?? (_, _, _) => placeholder,
        );
    if (_isLocalScheme(value)) {
      if (!isLocalMangaSourceId(widget.sourceId)) return placeholder;
      final archiveUri = LocalArchiveImageUri.tryParse(value);
      if (archiveUri != null) {
        if (widget.sourceId != localMangaSourceId) return placeholder;
        return image(
          ResizeImage(
            LocalArchiveImage(archiveUri, source: activeLocalMangaSource(ref)),
            width: 480,
            policy: ResizeImagePolicy.fit,
          ),
        );
      }
      final filePath = _tryLocalFilePath(value);
      if (filePath == null) return placeholder;
      return image(
        ResizeImage(
          LocalFileImage(filePath),
          width: 480,
          policy: ResizeImagePolicy.fit,
        ),
      );
    }
    final http = ref.watch(sourceHttpClientProvider);
    final local = _localBytes;
    final network = SourceNetworkImage(
      value,
      http: http,
      sourceId: widget.sourceId,
    );
    return local == null
        ? image(network)
        : image(MemoryImage(local), onError: (_, _, _) => image(network));
  }
}
