import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/models/chapter.dart';
import '../../core/models/media_item.dart';
import '../../core/models/media_type.dart';
import '../../core/models/video_resolve_cancellation.dart';
import '../novel/data/lns/lns_source.dart';
import '../player/episode_selector.dart';

typedef ChapterDownloadSelection = ({Set<String> ids, int? height});

Future<ChapterDownloadSelection?> showChapterDownloadPicker(
  BuildContext context, {
  required MediaItem item,
  required List<Chapter> chapters,
  bool supportsContent = true,
  int? preferredHeight,
  String? initialPlaybackList,
  Future<Set<int>> Function(Chapter, VideoResolveCancellation)? probeQuality,
}) => showDialog<ChapterDownloadSelection>(
  context: context,
  builder: (_) => ChapterDownloadPicker(
    item: item,
    chapters: chapters,
    supportsContent: supportsContent,
    preferredHeight: preferredHeight,
    initialPlaybackList: initialPlaybackList,
    probeQuality: probeQuality,
  ),
);

/// Explicit chapter selection. A video download always belongs to one playlist;
/// changing playlist clears its selection, even if a provider repeats titles.
class ChapterDownloadPicker extends StatefulWidget {
  const ChapterDownloadPicker({
    super.key,
    required this.item,
    required this.chapters,
    required this.supportsContent,
    this.preferredHeight,
    this.initialPlaybackList,
    this.probeQuality,
  });

  final MediaItem item;
  final List<Chapter> chapters;
  final bool supportsContent;
  final int? preferredHeight;

  /// Playback list (or volume) to show first. Unknown names fall back to the
  /// first available group.
  final String? initialPlaybackList;
  final Future<Set<int>> Function(Chapter, VideoResolveCancellation)?
  probeQuality;

  @override
  State<ChapterDownloadPicker> createState() => _ChapterDownloadPickerState();
}

class _ChapterDownloadPickerState extends State<ChapterDownloadPicker> {
  final _groups = <String, List<int>>{};
  final _selected = <int>{};
  final _ambiguous = <(String, String)>{};
  late String _group;
  final _knownHeights = <int, Set<int>>{};
  List<int> _heights = const [];
  int? _height;
  bool _checking = false;
  Timer? _probeDebounce;
  VideoResolveCancellation? _probeOwner;

  int get _effectiveHeight => _heights.contains(_height)
      ? _height!
      : _height == null && _heights.contains(widget.preferredHeight)
      ? widget.preferredHeight!
      : 0;

  void _cancelProbe() {
    _probeDebounce?.cancel();
    _probeOwner?.cancel();
    _probeOwner = null;
  }

  void _selectionChanged() {
    _cancelProbe();
    _heights = const [];
    final probe = widget.probeQuality;
    _checking = _anime && probe != null && _selected.isNotEmpty;
    if (!_checking || probe == null) return;
    final indices = _selected.toList(growable: false);
    final chapters = widget.chapters;
    _probeDebounce = Timer(const Duration(milliseconds: 220), () async {
      final owner = _probeOwner = VideoResolveCancellation();
      Set<int>? common;
      try {
        final deadline = Timer(const Duration(seconds: 12), () {
          if (!mounted || !identical(_probeOwner, owner)) return;
          _probeOwner = null;
          owner.cancel('读取画质超时');
          setState(() => _checking = false);
        });
        try {
          for (final index in indices) {
            if (owner.isCancelled) break;
            final heights =
                _knownHeights[index] ?? await probe(chapters[index], owner);
            if (owner.isCancelled) break;
            if (heights.isNotEmpty) _knownHeights[index] = heights;
            common = common == null ? heights : common.intersection(heights);
            if (common.length < 2) break;
          }
        } finally {
          deadline.cancel();
        }
        if (!mounted || !identical(_probeOwner, owner)) return;
        final available =
            owner.isCancelled || common == null || common.length < 2
            ? const <int>[]
            : (common.toList()..sort((a, b) => b.compareTo(a)));
        setState(() {
          _checking = false;
          _heights = available;
        });
      } finally {
        if (identical(_probeOwner, owner)) _probeOwner = null;
        owner.dispose();
      }
    });
  }

  @override
  void dispose() {
    _cancelProbe();
    super.dispose();
  }

  bool get _anime => widget.item.type == MediaType.anime;
  String get _unit => _anime ? '集' : '章';

  String _groupOf(Chapter chapter) => _anime
      ? playbackListOf(chapter)
      : (chapter.volumeTitle?.trim().isNotEmpty == true
            ? chapter.volumeTitle!.trim()
            : '未分卷');

  bool _canSelect(int index) {
    final chapter = widget.chapters[index];
    return widget.supportsContent &&
        !chapter.locked &&
        chapter.sourceId == widget.item.sourceId &&
        chapter.remoteId.trim().isNotEmpty &&
        !_ambiguous.contains((chapter.sourceId, chapter.remoteId));
  }

  void _reset() {
    _cancelProbe();
    _knownHeights.clear();
    _heights = const [];
    _height = null;
    _checking = false;
    _selected.clear();
    _groups.clear();
    _ambiguous.clear();
    final seen = <(String, String)>{};
    for (var index = 0; index < widget.chapters.length; index++) {
      final chapter = widget.chapters[index];
      final key = (chapter.sourceId, chapter.remoteId);
      if (!seen.add(key)) _ambiguous.add(key);
      _groups.putIfAbsent(_groupOf(chapter), () => []).add(index);
    }
    _group = _initialGroup();
  }

  String _initialGroup() {
    final requested = widget.initialPlaybackList?.trim();
    if (requested != null &&
        requested.isNotEmpty &&
        _groups.containsKey(requested)) {
      return requested;
    }
    return _groups.keys.firstOrNull ?? '';
  }

  @override
  void initState() {
    super.initState();
    _reset();
  }

  @override
  void didUpdateWidget(covariant ChapterDownloadPicker oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.item.sourceId != widget.item.sourceId ||
        oldWidget.item.remoteId != widget.item.remoteId ||
        oldWidget.item.type != widget.item.type ||
        !identical(oldWidget.chapters, widget.chapters) ||
        oldWidget.supportsContent != widget.supportsContent) {
      _reset();
    }
  }

  @override
  Widget build(BuildContext context) {
    final indices = _groups[_group] ?? const <int>[];
    final theme = Theme.of(context);
    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
      clipBehavior: Clip.antiAlias,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: LayoutBuilder(
          builder: (context, constraints) => SizedBox(
            height: constraints.maxHeight.clamp(0.0, 720.0),
            child: Column(
              children: [
                Expanded(
                  child: CustomScrollView(
                    slivers: [
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
                        sliver: SliverToBoxAdapter(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(switch (widget.item.type) {
                                MediaType.anime => '选择下载剧集',
                                MediaType.manga => '选择下载章节',
                                MediaType.novel => '选择缓存章节',
                              }, style: theme.textTheme.titleLarge),
                              const SizedBox(height: 8),
                              Text(widget.item.title),
                              const SizedBox(height: 8),
                              Text(
                                _anime
                                    ? '每次只下载一个播放列表，切换列表会清空选择。锁定剧集不可选。'
                                    : widget.item.type == MediaType.manga
                                    ? '仅下载你正常有权阅读的所选漫画图片；锁定章节不可选。可以跨卷逐章选择。'
                                    : '仅缓存你正常有权阅读的所选小说正文；锁定章节不可选。可以跨卷逐章选择。',
                                style: theme.textTheme.bodySmall,
                              ),
                              if (widget.item.sourceId == LnsSource.id) ...[
                                const SizedBox(height: 8),
                                Text(
                                  '按在线权限缓存正文与专用字体；不扣金币，不导出整书。',
                                  style: theme.textTheme.bodySmall,
                                ),
                              ],
                              if (!widget.supportsContent)
                                const Text('此来源没有正文或播放能力，不能下载。'),
                              if (_ambiguous.isNotEmpty)
                                const Text('部分章节的来源标识重复，无法安全区分，已禁止选择。'),
                              const SizedBox(height: 12),
                              if (_groups.isNotEmpty)
                                DropdownButtonFormField<String>(
                                  key: ValueKey(_group),
                                  initialValue: _group,
                                  isExpanded: true,
                                  decoration: InputDecoration(
                                    labelText: _anime ? '播放列表' : '分卷',
                                  ),
                                  items: [
                                    for (final group in _groups.entries)
                                      DropdownMenuItem(
                                        value: group.key,
                                        child: Text(
                                          '${group.key} · ${group.value.length}$_unit',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                  ],
                                  onChanged: (value) {
                                    if (value == null) return;
                                    setState(() {
                                      _group = value;
                                      if (_anime) {
                                        _selected.clear();
                                        _selectionChanged();
                                      }
                                    });
                                  },
                                ),
                              Wrap(
                                spacing: 8,
                                children: [
                                  TextButton(
                                    onPressed: indices.any(_canSelect)
                                        ? () => setState(() {
                                            _selected.addAll(
                                              indices.where(_canSelect),
                                            );
                                            _selectionChanged();
                                          })
                                        : null,
                                    child: Text(_anime ? '全选当前列表' : '全选当前卷'),
                                  ),
                                  TextButton(
                                    onPressed: _selected.isEmpty
                                        ? null
                                        : () => setState(() {
                                            _selected.clear();
                                            _selectionChanged();
                                          }),
                                    child: const Text('清空选择'),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                      SliverList.builder(
                        itemCount: indices.length,
                        itemBuilder: (context, offset) {
                          final index = indices[offset];
                          final chapter = widget.chapters[index];
                          final canSelect = _canSelect(index);
                          return CheckboxListTile(
                            key: ValueKey('download-chapter:$index'),
                            controlAffinity: ListTileControlAffinity.leading,
                            title: Text(chapter.title),
                            subtitle: canSelect
                                ? null
                                : Text(
                                    chapter.locked
                                        ? '锁定，不可下载'
                                        : '当前来源无法安全下载此章节',
                                  ),
                            value: _selected.contains(index),
                            onChanged: !canSelect
                                ? null
                                : (value) => setState(() {
                                    if (value == true) {
                                      _selected.add(index);
                                    } else {
                                      _selected.remove(index);
                                    }
                                    _selectionChanged();
                                  }),
                          );
                        },
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1),
                if (_checking)
                  const Padding(
                    padding: EdgeInsets.all(8),
                    child: Text('正在读取画质…'),
                  ),
                if (_heights.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
                    child: DropdownButtonFormField<int>(
                      key: const ValueKey('detail-download-quality'),
                      initialValue: _effectiveHeight,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: '下载画质',
                        isDense: true,
                      ),
                      items: [
                        const DropdownMenuItem(
                          value: 0,
                          child: Text('自动（来源默认）'),
                        ),
                        for (final height in _heights)
                          DropdownMenuItem(
                            value: height,
                            child: Text('${height}p'),
                          ),
                      ],
                      onChanged: (height) => setState(() => _height = height),
                    ),
                  ),
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: OverflowBar(
                    spacing: 12,
                    overflowSpacing: 8,
                    children: [
                      TextButton(
                        onPressed: () => Navigator.pop(context),
                        child: const Text('取消'),
                      ),
                      FilledButton(
                        key: _anime
                            ? const ValueKey('detail-download-start')
                            : null,
                        onPressed: _selected.isEmpty || _checking
                            ? null
                            : () => Navigator.pop(context, (
                                ids: {
                                  for (final index in _selected)
                                    if (_canSelect(index))
                                      widget.chapters[index].remoteId,
                                },
                                height:
                                    _heights.isEmpty ||
                                        _height == null && _effectiveHeight == 0
                                    ? null
                                    : _effectiveHeight,
                              )),
                        child: Text(
                          _anime
                              ? '下载 ${_selected.length} 集'
                              : '确认选择 ${_selected.length} $_unit',
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
