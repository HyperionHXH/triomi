import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/models/chapter.dart';
import '../../core/theme/app_tokens.dart';

String playbackListOf(Chapter chapter) =>
    (chapter.volumeTitle?.trim().isNotEmpty ?? false)
    ? chapter.volumeTitle!.trim()
    : '默认播放列表';

/// Adjacent episodes belong to the selected site playback list only.
int? adjacentEpisodeIndex(List<Chapter> chapters, int current, int delta) {
  if (current < 0 || current >= chapters.length || chapters[current].locked) {
    return null;
  }
  final list = playbackListOf(chapters[current]);
  final indices = [
    for (var i = 0; i < chapters.length; i++)
      if (playbackListOf(chapters[i]) == list && !chapters[i].locked) i,
  ];
  final target = indices.indexOf(current) + delta;
  return target < 0 || target >= indices.length ? null : indices[target];
}

class EpisodeSelector extends StatefulWidget {
  const EpisodeSelector({
    super.key,
    required this.chapters,
    required this.onSelected,
    this.currentIndex,
    this.onDownload,
  });
  final List<Chapter> chapters;
  final ValueChanged<int> onSelected;
  final int? currentIndex;

  /// Receives the currently visible playback list when the download action is
  /// used. Null hides the action.
  final ValueChanged<String>? onDownload;

  @override
  State<EpisodeSelector> createState() => _EpisodeSelectorState();
}

class _EpisodeSelectorState extends State<EpisodeSelector> {
  static const _pageSize = 50;

  final _currentKey = GlobalKey();
  String? _list;
  int _range = 0;
  bool _reverse = false;

  int get _current => widget.currentIndex ?? -1;

  bool get _canLocate {
    final current = _current;
    return current >= 0 &&
        current < widget.chapters.length &&
        !widget.chapters[current].locked;
  }

  void _revealCurrent() {
    final current = _current;
    if (current < 0 || current >= widget.chapters.length) return;
    _list = playbackListOf(widget.chapters[current]);
    var localIndex = 0;
    for (var i = 0; i < current; i++) {
      if (playbackListOf(widget.chapters[i]) == _list) localIndex++;
    }
    _range = localIndex ~/ _pageSize;
  }

  void _locateCurrent() {
    if (!_canLocate) return;
    setState(_revealCurrent);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final tile = _currentKey.currentContext;
      if (tile == null) return;
      Scrollable.ensureVisible(
        tile,
        alignment: 0.35,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
      );
    });
  }

  @override
  void initState() {
    super.initState();
    _revealCurrent();
  }

  @override
  void didUpdateWidget(covariant EpisodeSelector oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.currentIndex != widget.currentIndex ||
        !identical(oldWidget.chapters, widget.chapters)) {
      _revealCurrent();
    }
  }

  @override
  Widget build(BuildContext context) {
    final lists = <String, List<int>>{};
    for (var i = 0; i < widget.chapters.length; i++) {
      lists.putIfAbsent(playbackListOf(widget.chapters[i]), () => []).add(i);
    }
    if (lists.isEmpty) return const Text('暂时没有可播放的剧集');
    if (!lists.containsKey(_list)) {
      _list = lists.keys.first;
      _range = 0;
    }
    final indices = lists[_list]!;
    final ranges = (indices.length / _pageSize).ceil();
    _range = _range.clamp(0, ranges - 1);
    final slice = indices.skip(_range * _pageSize).take(_pageSize).toList();
    final visible = _reverse ? slice.reversed.toList() : slice;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (lists.length > 1)
          DropdownButtonFormField<String>(
            key: ValueKey('episode-road:$_list'),
            initialValue: _list,
            isExpanded: true,
            decoration: InputDecoration(
              labelText: '播放线路',
              filled: true,
              fillColor: scheme.surfaceContainerLow,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.xs,
              ),
              border: OutlineInputBorder(
                borderRadius: AppRadius.cardRadius,
                borderSide: BorderSide(color: scheme.outlineVariant),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: AppRadius.cardRadius,
                borderSide: BorderSide(color: scheme.outlineVariant),
              ),
            ),
            items: [
              for (final entry in lists.entries)
                DropdownMenuItem(
                  value: entry.key,
                  child: Text(
                    '${entry.key} · ${entry.value.length}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
            ],
            selectedItemBuilder: (context) => [
              for (final entry in lists.entries)
                Text(entry.key, maxLines: 1, overflow: TextOverflow.ellipsis),
            ],
            onChanged: (value) {
              if (value == null || value == _list) return;
              setState(() {
                _list = value;
                _range = 0;
              });
            },
          )
        else
          InputDecorator(
            decoration: InputDecoration(
              labelText: '播放线路',
              filled: true,
              fillColor: scheme.surfaceContainerLow,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.sm,
              ),
              border: OutlineInputBorder(
                borderRadius: AppRadius.cardRadius,
                borderSide: BorderSide(color: scheme.outlineVariant),
              ),
            ),
            child: Text(
              _list!,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.titleSmall,
            ),
          ),
        const SizedBox(height: AppSpacing.xs),
        Row(
          children: [
            Expanded(
              child: Text(
                '选集 · ${indices.length} 集',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleMedium,
              ),
            ),
            IconButton(
              tooltip: '定位当前集',
              onPressed: _canLocate ? _locateCurrent : null,
              icon: const Icon(Icons.my_location_rounded),
            ),
            IconButton(
              tooltip: _reverse ? '切换正序' : '切换倒序',
              onPressed: () => setState(() => _reverse = !_reverse),
              icon: const Icon(Icons.swap_vert),
            ),
            if (widget.onDownload != null)
              IconButton(
                tooltip: '缓存当前列表',
                onPressed: () => widget.onDownload!(_list!),
                icon: const Icon(Icons.download_rounded),
              ),
          ],
        ),
        if (ranges > 1)
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (var i = 0; i < ranges; i++)
                  Padding(
                    padding: const EdgeInsets.only(right: AppSpacing.xs),
                    child: ChoiceChip(
                      label: Text(
                        '${i * _pageSize + 1}–${((i + 1) * _pageSize).clamp(1, indices.length)}',
                      ),
                      selected: _range == i,
                      onSelected: (_) => setState(() => _range = i),
                    ),
                  ),
              ],
            ),
          ),
        const SizedBox(height: AppSpacing.xs),
        LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            final columns = width >= 300
                ? (width / 104).floor().clamp(3, 8)
                : width >= 200
                ? 2
                : 1;
            final tileHeight = math.max(
              52.0,
              MediaQuery.textScalerOf(context).scale(14) * 2 + AppSpacing.md,
            );
            return GridView.builder(
              shrinkWrap: true,
              padding: EdgeInsets.zero,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: visible.length,
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: columns,
                mainAxisExtent: tileHeight,
                crossAxisSpacing: AppSpacing.xs,
                mainAxisSpacing: AppSpacing.xs,
              ),
              itemBuilder: (context, position) {
                final index = visible[position];
                final selected = index == widget.currentIndex;
                final chapter = widget.chapters[index];
                return KeyedSubtree(
                  key: ValueKey('episode:$index'),
                  child: Semantics(
                    selected: selected,
                    child: OutlinedButton(
                      key: selected ? _currentKey : null,
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, 52),
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.xs,
                          vertical: AppSpacing.xxs,
                        ),
                        backgroundColor: selected
                            ? scheme.primaryContainer
                            : scheme.surfaceContainerLow,
                        foregroundColor: selected
                            ? scheme.onPrimaryContainer
                            : scheme.onSurface,
                        disabledForegroundColor: scheme.onSurface.withValues(
                          alpha: 0.38,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: AppRadius.cardRadius,
                          side: BorderSide(
                            color: selected
                                ? scheme.primary
                                : scheme.outlineVariant,
                          ),
                        ),
                        disabledBackgroundColor: selected
                            ? scheme.primaryContainer
                            : scheme.surfaceContainerHighest.withValues(
                                alpha: 0.45,
                              ),
                      ),
                      onPressed: chapter.locked
                          ? null
                          : () => widget.onSelected(index),
                      child: Text(
                        chapter.title.replaceFirst(
                          RegExp(r'^线路\s*\d+\s*·\s*'),
                          '',
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
                );
              },
            );
          },
        ),
      ],
    );
  }
}
