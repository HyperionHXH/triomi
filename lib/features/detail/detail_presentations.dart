part of 'detail_page.dart';

class _AnimeHero extends StatelessWidget {
  const _AnimeHero({
    required this.item,
    required this.coverUrl,
    required this.onPlay,
  });
  final MediaItem item;
  final String? coverUrl;
  final VoidCallback onPlay;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.all(16),
      child: AppCard(
        padding: EdgeInsets.zero,
        child: Stack(
          children: [
            Positioned.fill(
              child: RepaintBoundary(
                child: Opacity(
                  opacity: 0.12,
                  child: MediaCover(url: coverUrl, sourceId: item.sourceId),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: SizedBox(
                          width: 88,
                          height: 132,
                          child: MediaCover(
                            url: coverUrl,
                            sourceId: item.sourceId,
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item.title,
                              style: theme.textTheme.headlineSmall,
                            ),
                            if (item.status?.isNotEmpty == true)
                              Text(item.status!),
                            if (item.rating != null)
                              Text('★ ${item.rating!.toStringAsFixed(1)}'),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Wrap(
                    spacing: 12,
                    runSpacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      FilledButton.icon(
                        onPressed: onPlay,
                        icon: const Icon(Icons.play_arrow),
                        label: const Text('开始观看'),
                      ),
                      AnimeCollectionButton(item: item),
                      _AddRouteButton(item: item),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AnimeDetailTabs extends SliverPersistentHeaderDelegate {
  _AnimeDetailTabs({
    required BuildContext context,
    required this.section,
    required this.onSelected,
  }) {
    final style =
        Theme.of(context).chipTheme.labelStyle ??
        Theme.of(context).textTheme.labelLarge ??
        const TextStyle(fontSize: 14);
    final painter = TextPainter(
      text: TextSpan(text: '评论 / 吐槽', style: style),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
      maxLines: 1,
    )..layout();
    // Label height, chip padding, touch target and outer gutters.
    _extent = (painter.height + 40).clamp(64.0, double.infinity);
    painter.dispose();
  }
  final String section;
  final ValueChanged<String> onSelected;
  late final double _extent;

  @override
  double get minExtent => _extent;
  @override
  double get maxExtent => _extent;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    return SizedBox(
      height: _extent,
      child: Material(
        color: Theme.of(context).colorScheme.surface,
        elevation: overlapsContent ? 2 : 0,
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            children: [
              for (final entry in const {
                'info': '概览',
                'comments': '评论 / 吐槽',
                'characters': '角色',
                'subjects': '关联',
                'persons': '制作人员',
              }.entries)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    key: ValueKey(
                      entry.key == 'comments'
                          ? 'anime-comments-entry'
                          : 'anime-detail-tab:${entry.key}',
                    ),
                    label: Text(entry.value),
                    selected: section == entry.key,
                    showCheckmark: false,
                    onSelected: (_) => onSelected(entry.key),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  bool shouldRebuild(covariant _AnimeDetailTabs oldDelegate) => true;
}

class _MangaHeader extends StatelessWidget {
  const _MangaHeader({
    required this.data,
    required this.historyRevision,
    required this.onReturned,
    required this.directoryLoading,
  });
  final _DetailData data;
  final int historyRevision;
  final VoidCallback onReturned;
  final bool directoryLoading;

  @override
  Widget build(BuildContext context) {
    final item = data.item!;
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: AppRadius.cardRadius,
                child: SizedBox(
                  width: 112,
                  height: 168,
                  child: MediaCover(
                    url: item.coverUrl,
                    sourceId: item.sourceId,
                    keepFrame: true,
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _DetailSearchLink(
                      item: item,
                      query: item.title,
                      style: theme.textTheme.titleLarge,
                    ),
                    if (item.author?.isNotEmpty == true) ...[
                      const SizedBox(height: 8),
                      _DetailSearchLink(
                        item: item,
                        query: item.author!,
                        style: theme.textTheme.bodyMedium,
                      ),
                    ],
                    const SizedBox(height: 8),
                    Text(
                      [
                        data.sourceName.isEmpty
                            ? item.sourceId
                            : data.sourceName,
                        ?item.statusLabel,
                      ].join(' · '),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: context.palette.mutedForeground,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 12,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              _ReadContinueButton(
                data: data,
                loading: directoryLoading,
                historyRevision: historyRevision,
                onReturned: onReturned,
              ),
              _MangaCollectionButton(item: item),
              _AddRouteButton(item: item),
            ],
          ),
          if (item.description?.isNotEmpty == true) ...[
            const SizedBox(height: 12),
            _ExpandableSynopsis(text: item.description!),
          ],
          _DetailTags(item: item),
        ],
      ),
    );
  }
}

class _NovelBookHeader extends StatelessWidget {
  const _NovelBookHeader({
    required this.data,
    required this.historyRevision,
    required this.onReturned,
    required this.directoryLoading,
    required this.onDownload,
  });
  final _DetailData data;
  final int historyRevision;
  final VoidCallback onReturned;
  final bool directoryLoading;
  final VoidCallback? onDownload;

  @override
  Widget build(BuildContext context) {
    final item = data.item!;
    final theme = Theme.of(context);
    final volumes = <String>{
      for (final chapter in data.chapters)
        if (chapter.volumeTitle?.trim().isNotEmpty == true)
          chapter.volumeTitle!.trim(),
    }.length;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: SizedBox(
                  width: (MediaQuery.sizeOf(context).width * .29)
                      .clamp(82, 144)
                      .toDouble(),
                  height:
                      (MediaQuery.sizeOf(context).width * .29)
                          .clamp(82, 144)
                          .toDouble() *
                      1.42,
                  child: MediaCover(
                    url: item.coverUrl,
                    sourceId: item.sourceId,
                    keepFrame: true,
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _DetailSearchLink(
                      item: item,
                      query: item.title,
                      style: theme.textTheme.titleLarge,
                    ),
                    if (item.author?.isNotEmpty == true) ...[
                      const SizedBox(height: 8),
                      _DetailSearchLink(
                        item: item,
                        query: item.author!,
                        style: theme.textTheme.bodyMedium,
                      ),
                    ],
                    const SizedBox(height: 8),
                    Text(
                      [
                        data.sourceName.isEmpty
                            ? item.sourceId
                            : data.sourceName,
                        if (data.chapters.isNotEmpty && volumes > 0)
                          '$volumes 卷',
                        if (data.chapters.isNotEmpty)
                          '${data.chapters.length} 章',
                        ?item.statusLabel,
                      ].join(' · '),
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              _ReadContinueButton(
                data: data,
                loading: directoryLoading,
                historyRevision: historyRevision,
                onReturned: onReturned,
              ),
              NovelCollectionButton(item: item),
              _AddRouteButton(item: item, iconOnly: true),
              if (onDownload != null)
                IconButton.outlined(
                  key: const ValueKey('detail-chapter-download'),
                  tooltip: '批量下载',
                  onPressed: onDownload,
                  icon: const Icon(Icons.download_outlined),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ReadContinueButton extends ConsumerStatefulWidget {
  const _ReadContinueButton({
    required this.data,
    required this.historyRevision,
    required this.onReturned,
    this.loading = false,
  });
  final _DetailData data;
  final int historyRevision;
  final VoidCallback onReturned;
  final bool loading;

  @override
  ConsumerState<_ReadContinueButton> createState() =>
      _ReadContinueButtonState();
}

class _ReadContinueButtonState extends ConsumerState<_ReadContinueButton> {
  late Future<HistoryView?> _history;

  void _loadHistory() {
    final item = widget.data.item!;
    _history = ref
        .read(libraryRepositoryProvider)
        .lastReadOf(item.sourceId, item.remoteId);
  }

  @override
  void initState() {
    super.initState();
    _loadHistory();
  }

  @override
  void didUpdateWidget(covariant _ReadContinueButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.data.item?.sourceId != widget.data.item?.sourceId ||
        oldWidget.data.item?.remoteId != widget.data.item?.remoteId ||
        oldWidget.historyRevision != widget.historyRevision) {
      _loadHistory();
    }
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<HistoryView?>(
    future: _history,
    builder: (context, snapshot) {
      final data = widget.data;
      final item = data.item!;
      var index = data.chapters.indexWhere(
        (chapter) =>
            chapter.remoteId == snapshot.data?.chapterRemoteId &&
            chapter.sourceId == item.sourceId &&
            (!chapter.locked || item.type == MediaType.novel),
      );
      final continuing = index >= 0;
      if (index < 0) {
        final first =
            (item.type == MediaType.manga
                    ? canonicalMangaReadingOrder(
                        data.chapters,
                        mangaTitle: item.sourceTitle,
                      )
                    : data.chapters)
                .where(
                  (chapter) =>
                      chapter.sourceId == item.sourceId &&
                      (!chapter.locked || item.type == MediaType.novel),
                )
                .firstOrNull;
        index = first == null ? -1 : data.chapters.indexOf(first);
      }
      final target = index;
      return FilledButton.icon(
        key: const ValueKey('detail-continue-read'),
        icon: const Icon(Icons.menu_book_outlined),
        label: Text(
          target < 0
              ? widget.loading
                    ? '开始阅读'
                    : '暂无可读章节'
              : '${continuing ? '继续' : '开始'}阅读',
        ),
        onPressed: target < 0 || !data.supportsContent
            ? null
            : () async {
                await _ChapterSection(
                  item: item,
                  chapters: data.chapters,
                  supportsContent: true,
                )._openChapter(context, target);
                if (mounted) widget.onReturned();
              },
      );
    },
  );
}

class _DetailTags extends StatelessWidget {
  const _DetailTags({required this.item});
  final MediaItem item;

  @override
  Widget build(BuildContext context) => item.tags.isEmpty
      ? const SizedBox.shrink()
      : Padding(
          padding: const EdgeInsets.only(top: 12),
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final tag in item.tags)
                ActionChip(
                  tooltip: tag,
                  label: Text(
                    tag,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  onPressed: () => SearchPage.open(
                    context,
                    type: item.type,
                    sourceId: item.sourceId,
                    query: tag,
                  ),
                ),
            ],
          ),
        );
}

class _AddRouteButton extends ConsumerWidget {
  const _AddRouteButton({required this.item, this.iconOnly = false});
  final MediaItem item;
  final bool iconOnly;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    void add() => showAddToCompletionRoute(context, ref, item);
    return iconOnly
        ? IconButton.outlined(
            tooltip: '加入路线',
            onPressed: add,
            icon: const Icon(Icons.playlist_add),
          )
        : OutlinedButton.icon(
            onPressed: add,
            icon: const Icon(Icons.playlist_add),
            label: const Text('加入路线'),
          );
  }
}

class _DetailSearchLink extends StatelessWidget {
  const _DetailSearchLink({
    required this.item,
    required this.query,
    this.style,
  });
  final MediaItem item;
  final String query;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: () => SearchPage.open(
      context,
      type: item.type,
      sourceId: item.sourceId,
      query: query,
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Text(
        query,
        style: style?.copyWith(color: Theme.of(context).colorScheme.primary),
      ),
    ),
  );
}

class _ExpandableSynopsis extends StatefulWidget {
  const _ExpandableSynopsis({required this.text});
  final String text;

  @override
  State<_ExpandableSynopsis> createState() => _ExpandableSynopsisState();
}

class _ExpandableSynopsisState extends State<_ExpandableSynopsis> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        widget.text,
        maxLines: _expanded ? null : 3,
        overflow: _expanded ? null : TextOverflow.ellipsis,
      ),
      TextButton(
        onPressed: () => setState(() => _expanded = !_expanded),
        child: Text(_expanded ? '收起简介' : '展开简介'),
      ),
    ],
  );
}

class _DetailLoadFailure extends StatelessWidget {
  const _DetailLoadFailure({
    required this.title,
    required this.error,
    required this.retryLabel,
    required this.onRetry,
  });

  final String title;
  final String error;
  final String retryLabel;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
    child: AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: 12,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(title, style: Theme.of(context).textTheme.titleSmall),
              TextButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh, size: 18),
                label: Text(retryLabel),
              ),
            ],
          ),
          ExpansionTile(
            tilePadding: EdgeInsets.zero,
            title: const Text('错误详情'),
            children: [SelectableText(SourceException.sanitizeMessage(error))],
          ),
        ],
      ),
    ),
  );
}
