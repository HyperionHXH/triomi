import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/models/chapter.dart';
import '../../core/models/media_item.dart';
import '../../core/models/media_type.dart';
import '../../core/router/app_router.dart';
import '../../core/storage/preferences.dart';
import '../../core/text/zh_converter.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/page_scaffold.dart';
import '../library/data/anime_identity_repository.dart';
import '../library/data/library_providers.dart';
import '../library/data/library_repository.dart';
import 'danmaku_sources_panel.dart';
import 'data/danmaku_session.dart';
import 'data/danmaku_settings.dart';
import 'data/hybrid_danmaku_client.dart';
import 'data/hybrid_danmaku_models.dart';

class DanmakuSettingsPage extends StatelessWidget {
  const DanmakuSettingsPage({super.key});

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      if (constraints.maxWidth < 850) {
        return const PageScaffold(title: '弹幕设置', child: DanmakuSettingsPanel());
      }
      return PageScaffold(
        title: '设置',
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              width: 224,
              child: ListView(
                padding: const EdgeInsets.all(12),
                children: [
                  _navHeading(context, '播放'),
                  ListTile(
                    selected: true,
                    shape: const StadiumBorder(),
                    selectedTileColor: Theme.of(context)
                        .colorScheme
                        .secondaryContainer,
                    leading: const Icon(Icons.speaker_notes_outlined),
                    title: const Text('弹幕设置'),
                  ),
                  _navHeading(context, '资源'),
                  _nav(
                    context,
                    Icons.extension_outlined,
                    '番剧规则与来源',
                    '${AppRoutes.sources}?type=anime',
                  ),
                  _navHeading(context, '应用'),
                  _nav(
                    context,
                    Icons.tune_outlined,
                    '通用设置',
                    AppRoutes.settings,
                  ),
                ],
              ),
            ),
            const VerticalDivider(width: 1),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                    child: Text(
                      '弹幕设置',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                  const Expanded(child: DanmakuSettingsPanel()),
                ],
              ),
            ),
          ],
        ),
      );
    },
  );

  Widget _navHeading(BuildContext context, String title) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
    child: Text(
      title,
      style: Theme.of(context).textTheme.titleSmall
          ?.copyWith(color: Theme.of(context).colorScheme.primary),
    ),
  );

  Widget _nav(BuildContext context, IconData icon, String title, String path) =>
      ListTile(
        leading: Icon(icon),
        title: Text(title),
        onTap: () => context.push(path),
      );
}

/// Reused in a bounded player sheet/side panel and the full settings page.
/// Requires the application's ProviderScope; changes publish immediately.
class DanmakuSettingsPanel extends ConsumerStatefulWidget {
  const DanmakuSettingsPanel({
    super.key,
    this.onCalibrate,
    this.onLocal,
    this.onSources,
  });
  final VoidCallback? onCalibrate;
  final VoidCallback? onLocal;
  final VoidCallback? onSources;

  @override
  ConsumerState<DanmakuSettingsPanel> createState() =>
      _DanmakuSettingsPanelState();
}

class _DanmakuSettingsPanelState extends ConsumerState<DanmakuSettingsPanel> {
  Future<void> _update(DanmakuSettings settings) async {
    try {
      await ref.read(danmakuSettingsProvider.notifier).update(settings);
    } catch (_) {
      if (mounted) _message('设置已应用，但保存失败，请重试');
    }
  }

  void _message(String message) =>
      ScaffoldMessenger.maybeOf(context)
          ?.showSnackBar(SnackBar(content: Text(message)));

  Future<void> _showRules() => Navigator.of(context).push<void>(
    MaterialPageRoute(
      builder: (_) =>
          const PageScaffold(title: '关键词屏蔽', child: _DanmakuShieldPage()),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(danmakuSettingsProvider);
    if (widget.onCalibrate != null) {
      return DefaultTabController(
        length: 2,
        child: Column(
          children: [
            const ListTile(
              dense: true,
              title: Text('弹幕设置'),
              trailing: CloseButton(),
            ),
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: _QuickDanmakuTabs(),
            ),
            Expanded(
              child: TabBarView(
                children: [
                  _list('appearance', [
                    SettingsGroup(
                      title: '显示效果',
                      children: [
                        _font(s),
                        _opacity(s),
                        _area(s),
                        _lineHeight(s),
                      ],
                    ),
                    SettingsGroup(
                      title: '弹幕类型',
                      children: [
                        Padding(
                          padding: const EdgeInsets.all(12),
                          child: Wrap(
                            spacing: 8,
                            children: [
                              _chip(
                                '滚动',
                                s.showScroll,
                                (v) => s.copyWith(showScroll: v),
                              ),
                              _chip(
                                '顶部',
                                s.showTop,
                                (v) => s.copyWith(showTop: v),
                              ),
                              _chip(
                                '底部',
                                s.showBottom,
                                (v) => s.copyWith(showBottom: v),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ]),
                  _list('playback', [
                    SettingsGroup(
                      title: '速度',
                      children: [_duration(s), _followRate(s)],
                    ),
                    SettingsGroup(
                      title: '校准与过滤',
                      children: [
                        _conversion(s),
                        if (widget.onSources != null)
                          ListTile(
                            dense: true,
                            leading: const Icon(Icons.manage_search_rounded),
                            title: const Text('来源匹配'),
                            onTap: widget.onSources,
                          ),
                        ListTile(
                          leading: const Icon(Icons.sync_rounded),
                          title: const Text('时间校准'),
                          onTap: widget.onCalibrate,
                        ),
                        if (widget.onLocal != null)
                          ListTile(
                            dense: true,
                            leading: const Icon(Icons.file_open_outlined),
                            title: const Text('本地弹幕'),
                            onTap: widget.onLocal,
                          ),
                        ListTile(
                          leading: const Icon(Icons.block_rounded),
                          title: const Text('关键词屏蔽'),
                          onTap: _showRules,
                        ),
                      ],
                    ),
                  ]),
                ],
              ),
            ),
          ],
        ),
      );
    }
    final preferences = ref.watch(preferencesProvider);
    ref.watch(_sourceChanges);
    final sources = readDanmakuSources(preferences);
    return _list('global', [
      SettingsGroup(
        title: '弹幕来源',
        children: [
          for (final (kind, label, icon) in const [
            (DanmakuProviderKind.bilibili, 'BiliBili', Icons.live_tv_rounded),
            (DanmakuProviderKind.gamer, 'Gamer', Icons.sports_esports_rounded),
            (DanmakuProviderKind.animeko, 'Animeko', Icons.forum_rounded),
          ])
            SwitchListTile(
              secondary: Icon(icon),
              title: Text(label),
              value: sources.contains(kind),
              onChanged: (enabled) async {
                final next = readDanmakuSources(preferences);
                if (enabled) {
                  next.add(kind);
                } else {
                  next.remove(kind);
                }
                try {
                  await storeDanmakuSources(preferences, next);
                } catch (_) {
                  if (mounted) _message('来源设置未能保存，请重试');
                }
              },
            ),
          ListTile(
            leading: const Icon(Icons.manage_search_rounded),
            title: const Text('弹幕切换'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.of(context).push<void>(
              MaterialPageRoute(builder: (_) => const _DanmakuMatchPage()),
            ),
          ),
        ],
      ),
      SettingsGroup(
        title: '弹幕屏蔽',
        children: [
          ListTile(
            leading: const Icon(Icons.block_rounded),
            title: const Text('关键词屏蔽'),
            trailing: const Icon(Icons.chevron_right),
            onTap: _showRules,
          ),
        ],
      ),
      SettingsGroup(
        title: '弹幕显示',
        children: [
          _conversion(s),
          _area(s),
          _duration(s),
          _lineHeight(s),
          _followRate(s),
          _switch(
            '顶部弹幕',
            s.showTop,
            (v) => s.copyWith(showTop: v),
            icon: Icons.vertical_align_top,
          ),
          _switch(
            '底部弹幕',
            s.showBottom,
            (v) => s.copyWith(showBottom: v),
            icon: Icons.vertical_align_bottom,
          ),
          _switch(
            '滚动弹幕',
            s.showScroll,
            (v) => s.copyWith(showScroll: v),
            icon: Icons.swap_horiz,
          ),
          _switch(
            '海量弹幕',
            s.massive,
            (v) => s.copyWith(massive: v),
            icon: Icons.layers_outlined,
          ),
          _switch(
            '弹幕去重',
            s.mergeDuplicates,
            (v) => s.copyWith(mergeDuplicates: v),
            icon: Icons.filter_alt_outlined,
          ),
          _slider(
            '屏幕弹幕上限',
            s.maxActive.toDouble(),
            20,
            300,
            28,
            '${s.maxActive} 条',
            (v) => s.copyWith(maxActive: v.round()),
            icon: Icons.compress,
          ),
        ],
      ),
      SettingsGroup(
        title: '弹幕样式',
        children: [
          _switch(
            '弹幕描边',
            s.outline,
            (v) => s.copyWith(outline: v),
            icon: Icons.border_color_outlined,
          ),
          _slider(
            '弹幕描边粗细',
            s.outlineWidth,
            .1,
            3,
            29,
            s.outlineWidth.toStringAsFixed(1),
            (v) => s.copyWith(outlineWidth: v),
            enabled: s.outline,
            icon: Icons.line_weight,
          ),
          _switch(
            '弹幕颜色',
            s.showColor,
            (v) => s.copyWith(showColor: v),
            icon: Icons.palette_outlined,
          ),
          _font(s),
          _slider(
            '字体字重',
            s.fontWeight.toDouble(),
            1,
            9,
            8,
            '${s.fontWeight}',
            (v) => s.copyWith(fontWeight: v.round()),
            icon: Icons.format_bold,
          ),
          _opacity(s),
        ],
      ),
      AppCard(
        padding: EdgeInsets.zero,
        child: ListTile(
          leading: const Icon(Icons.restore),
          title: const Text('恢复默认设置'),
          onTap: _reset,
        ),
      ),
    ]);
  }

  Widget _list(String key, List<Widget> children) => ListView(
    key: PageStorageKey('danmaku-$key'),
    padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
    children: children,
  );

  Widget _conversion(DanmakuSettings s) => ListTile(
    leading: const Icon(Icons.translate_rounded),
    title: const Text('简繁转换'),
    trailing: DropdownButton<ZhConversionMode>(
      value: s.conversion,
      underline: const SizedBox.shrink(),
      items: const [
        DropdownMenuItem(value: ZhConversionMode.off, child: Text('不转换')),
        DropdownMenuItem(value: ZhConversionMode.t2s, child: Text('转为简体')),
        DropdownMenuItem(value: ZhConversionMode.s2t, child: Text('转为繁体')),
      ],
      onChanged: (v) {
        if (v != null) unawaited(_update(s.copyWith(conversion: v)));
      },
    ),
  );

  Widget _area(DanmakuSettings s) => _slider(
    '弹幕区域',
    s.area,
    0,
    1,
    8,
    '${(s.area * 100).round()}%',
    (v) => s.copyWith(area: v),
    icon: Icons.crop_free,
  );
  Widget _duration(DanmakuSettings s) => _slider(
    '弹幕持续时间',
    s.durationSeconds,
    2,
    16,
    14,
    '${s.durationSeconds.round()} 秒',
    (v) => s.copyWith(durationSeconds: v),
    icon: Icons.timer_outlined,
  );
  Widget _lineHeight(DanmakuSettings s) => _slider(
    '弹幕行高',
    s.lineHeight,
    0,
    3,
    30,
    s.lineHeight.toStringAsFixed(1),
    (v) => s.copyWith(lineHeight: v),
    icon: Icons.format_line_spacing,
  );
  Widget _font(DanmakuSettings s) => _slider(
    '字体大小',
    s.fontSize,
    10,
    48,
    38,
    '${s.fontSize.round()}',
    (v) => s.copyWith(fontSize: v),
    icon: Icons.format_size,
  );
  Widget _opacity(DanmakuSettings s) => _slider(
    '弹幕不透明度',
    s.opacity,
    .1,
    1,
    90,
    '${(s.opacity * 100).round()}%',
    (v) => s.copyWith(opacity: v),
    icon: Icons.opacity,
  );
  Widget _followRate(DanmakuSettings s) => _switch(
    '弹幕跟随视频倍速',
    s.followVideoRate,
    (v) => s.copyWith(followVideoRate: v),
    icon: Icons.speed,
  );

  Widget _slider(
    String label,
    double value,
    double min,
    double max,
    int divisions,
    String valueLabel,
    DanmakuSettings Function(double) next, {
    required IconData icon,
    bool enabled = true,
  }) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            if (widget.onCalibrate == null) ...[
              Icon(icon, size: 20),
              const SizedBox(width: 12),
            ],
            Expanded(child: Text(label)),
            DecoratedBox(
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.secondaryContainer,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                child: Text(
                  valueLabel,
                  style: Theme.of(context).textTheme.labelMedium,
                ),
              ),
            ),
          ],
        ),
        Slider(
          key: ValueKey(label),
          value: value.clamp(min, max).toDouble(),
          min: min,
          max: max,
          divisions: divisions,
          padding: EdgeInsets.zero,
          label: valueLabel,
          onChanged: enabled ? (v) => unawaited(_update(next(v))) : null,
        ),
      ],
    ),
  );

  Widget _switch(
    String title,
    bool value,
    DanmakuSettings Function(bool) next, {
    required IconData icon,
  }) => SwitchListTile(
    dense: widget.onCalibrate != null,
    secondary: Icon(icon),
    title: Text(title),
    value: value,
    onChanged: (v) => unawaited(_update(next(v))),
  );

  Widget _chip(
    String title,
    bool selected,
    DanmakuSettings Function(bool) next,
  ) => FilterChip(
    label: Text(title),
    selected: selected,
    onSelected: (v) => unawaited(_update(next(v))),
  );

  Future<void> _reset() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: const Text('恢复默认弹幕设置？'),
        content: const Text('保留屏蔽规则和分集匹配。'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialog, true),
            child: const Text('恢复默认'),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      await _update(ref.read(danmakuSettingsProvider).restoreDefaults());
    }
  }
}

class _QuickDanmakuTabs extends StatelessWidget {
  const _QuickDanmakuTabs();

  @override
  Widget build(BuildContext context) {
    final controller = DefaultTabController.of(context);
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) => SizedBox(
        width: double.infinity,
        child: SegmentedButton<int>(
          showSelectedIcon: false,
          style: const ButtonStyle(
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            visualDensity: VisualDensity.compact,
          ),
          segments: const [
            ButtonSegment(value: 0, label: Text('外观')),
            ButtonSegment(value: 1, label: Text('播放')),
          ],
          selected: {controller.index},
          onSelectionChanged: (value) => controller.animateTo(value.single),
        ),
      ),
    );
  }
}

class _DanmakuMatchCandidate {
  const _DanmakuMatchCandidate({
    required this.item,
    required this.chapterRemoteId,
    required this.chapterTitle,
    this.chapters,
  });

  final MediaItem item;
  final String chapterRemoteId;
  final String chapterTitle;
  final List<Chapter>? chapters;
}

class _DanmakuMatchPage extends ConsumerWidget {
  const _DanmakuMatchPage();

  static List<_DanmakuMatchCandidate> _candidates(
    RecentDanmakuEpisode? recent,
    List<HistoryView> history,
  ) {
    final seen = <(String, String, String)>{};
    final result = <_DanmakuMatchCandidate>[];
    if (recent != null && recent.item.type == MediaType.anime) {
      final key = (
        recent.item.sourceId,
        recent.item.remoteId,
        recent.chapter.remoteId,
      );
      if (seen.add(key)) {
        result.add(
          _DanmakuMatchCandidate(
            item: recent.item,
            chapterRemoteId: recent.chapter.remoteId,
            chapterTitle: recent.chapter.title,
            chapters: recent.chapters,
          ),
        );
      }
    }
    for (final entry in history) {
      final item = entry.item;
      if (item == null || item.type != MediaType.anime) continue;
      final key = (entry.sourceId, entry.remoteId, entry.chapterRemoteId);
      if (!seen.add(key)) continue;
      result.add(
        _DanmakuMatchCandidate(
          item: item,
          chapterRemoteId: entry.chapterRemoteId,
          chapterTitle: entry.chapterTitle,
        ),
      );
    }
    return result;
  }

  Future<void> _openEpisode(
    BuildContext context,
    WidgetRef ref,
    _DanmakuMatchCandidate candidate,
  ) async {
    final item = candidate.item;
    final library = ref.read(libraryRepositoryProvider);
    final identity = ref.read(animeIdentityRepositoryProvider);
    final client = ref.read(hybridDanmakuClientProvider);
    final preferences = ref.read(preferencesProvider);
    try {
      var chapters = await library.loadChapters(item.sourceId, item.remoteId);
      var chapter = chapters
          .where(
            (c) =>
                c.sourceId == item.sourceId &&
                c.remoteId == candidate.chapterRemoteId,
          )
          .firstOrNull;
      if (chapter == null && candidate.chapters != null) {
        chapters = candidate.chapters!;
        chapter = chapters
            .where(
              (c) =>
                  c.sourceId == item.sourceId &&
                  c.remoteId == candidate.chapterRemoteId,
            )
            .firstOrNull;
      }
      if (chapter == null) {
        if (context.mounted) {
          ScaffoldMessenger.of(context)
              .showSnackBar(const SnackBar(content: Text('未缓存本集目录')));
        }
        return;
      }
      final subject = await identity.subjectFor(item);
      if (!context.mounted || ModalRoute.isCurrentOf(context) != true) return;
      final session = DanmakuSession(client: client, preferences: preferences);
      session.configure(
        item: item,
        chapter: chapter,
        canonicalSubjectId: subject?.remoteId,
        allowAutomatic: DanmakuSession.canMatchAutomatically(chapter, chapters),
      );
      session.setEnabled(true);
      try {
        await Navigator.of(context).push<void>(
          MaterialPageRoute(
            builder: (_) => PageScaffold(
              title: '${item.title} · ${chapter!.title}',
              child: DanmakuSourcesPanel(session: session),
            ),
          ),
        );
      } finally {
        session.dispose();
      }
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('无法打开本集弹幕')));
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final recent = ref.watch(recentDanmakuEpisodeProvider);
    return PageScaffold(
      title: '选择观看记录',
      child: ref
          .watch(historyByTypeProvider(MediaType.anime))
          .when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (_, _) => Center(
              child: TextButton(
                onPressed: () =>
                    ref.invalidate(historyByTypeProvider(MediaType.anime)),
                child: const Text('重试'),
              ),
            ),
            data: (history) {
              final entries = _candidates(recent, history);
              return entries.isEmpty
                  ? const Center(child: Text('暂无观看记录'))
                  : ListView.builder(
                      itemCount: entries.length,
                      itemBuilder: (context, index) {
                        final entry = entries[index];
                        return ListTile(
                          title: Text(entry.item.title),
                          subtitle: Text(entry.chapterTitle),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () => _openEpisode(context, ref, entry),
                        );
                      },
                    );
            },
          ),
    );
  }
}

final _sourceChanges = StreamProvider.autoDispose(
  (ref) => ref.watch(preferencesProvider).watch(DanmakuSession.selectionKey),
);

class _DanmakuShieldPage extends ConsumerStatefulWidget {
  const _DanmakuShieldPage();
  @override
  ConsumerState<_DanmakuShieldPage> createState() => _DanmakuShieldState();
}

class _DanmakuShieldState extends ConsumerState<_DanmakuShieldPage> {
  Future<void> _update(DanmakuSettings value) async {
    try {
      await ref.read(danmakuSettingsProvider.notifier).update(value);
    } catch (_) {
      if (mounted) _message('屏蔽规则未能保存，请重试');
    }
  }

  void _message(String message) =>
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.all(16),
    children: [_shield(ref.watch(danmakuSettingsProvider))],
  );
  Widget _shield(DanmakuSettings s) => _Section(
    title: '屏蔽规则',
    children: [
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          FilledButton.tonalIcon(
            onPressed: _editRule,
            icon: const Icon(Icons.add),
            label: const Text('添加规则'),
          ),
          OutlinedButton.icon(
            onPressed: _importRules,
            icon: const Icon(Icons.file_download_outlined),
            label: const Text('导入'),
          ),
          OutlinedButton.icon(
            onPressed: _exportRules,
            icon: const Icon(Icons.file_upload_outlined),
            label: const Text('导出'),
          ),
        ],
      ),
      const SizedBox(height: 8),
      if (s.blockedWords.isEmpty && s.shieldRules.isEmpty)
        const Padding(
          padding: EdgeInsets.only(top: 12),
          child: Text('还没有屏蔽规则'),
        ),
      for (var index = 0; index < s.blockedWords.length; index++)
        _ruleTile(
          DanmakuShieldRule(text: s.blockedWords[index]),
          legacyIndex: index,
        ),
      for (var index = 0; index < s.shieldRules.length; index++)
        _ruleTile(s.shieldRules[index], index: index),
      if (s.blockedUsers.isNotEmpty) ...[
        const Divider(),
        Text('已屏蔽用户 · ${s.blockedUsers.length}'),
        for (final user in s.blockedUsers)
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(user, maxLines: 2, overflow: TextOverflow.ellipsis),
            trailing: IconButton(
              tooltip: '取消屏蔽用户',
              icon: const Icon(Icons.close),
              onPressed: () {
                final current = ref.read(danmakuSettingsProvider);
                unawaited(
                  _update(
                    current.copyWith(
                      blockedUsers: [
                        for (final item in current.blockedUsers)
                          if (item != user) item,
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
      ],
    ],
  );

  Widget _ruleTile(
    DanmakuShieldRule rule, {
    int? index,
    int? legacyIndex,
  }) => ListTile(
    contentPadding: EdgeInsets.zero,
    leading: Switch(
      value: rule.enabled,
      onChanged: rule.validationError != null
          ? null
          : (enabled) {
              final current = ref.read(danmakuSettingsProvider);
              if (legacyIndex != null) {
                if (current.shieldRules.length >= DanmakuShieldRule.maxRules) {
                  _message('屏蔽规则已满，请先删除一条规则再切换旧屏蔽词');
                  return;
                }
                unawaited(
                  _update(
                    current.copyWith(
                      blockedWords: [...current.blockedWords]
                        ..removeAt(legacyIndex),
                      shieldRules: [
                        ...current.shieldRules,
                        rule.copyWith(enabled: enabled),
                      ],
                    ),
                  ),
                );
              } else {
                final rules = [...current.shieldRules];
                rules[index!] = rule.copyWith(enabled: enabled);
                unawaited(_update(current.copyWith(shieldRules: rules)));
              }
            },
    ),
    title: Text(rule.text, maxLines: 2, overflow: TextOverflow.ellipsis),
    subtitle: Text(rule.validationError ?? (rule.isRegex ? '正则表达式' : '关键词')),
    trailing: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          tooltip: '编辑规则',
          icon: const Icon(Icons.edit_outlined),
          onPressed: () =>
              _editRule(rule: rule, index: index, legacyIndex: legacyIndex),
        ),
        IconButton(
          tooltip: '删除规则',
          icon: const Icon(Icons.close),
          onPressed: () {
            final current = ref.read(danmakuSettingsProvider);
            unawaited(
              _update(
                legacyIndex != null
                    ? current.copyWith(
                        blockedWords: [...current.blockedWords]
                          ..removeAt(legacyIndex),
                      )
                    : current.copyWith(
                        shieldRules: [...current.shieldRules]..removeAt(index!),
                      ),
              ),
            );
          },
        ),
      ],
    ),
  );

  Future<void> _editRule({
    DanmakuShieldRule? rule,
    int? index,
    int? legacyIndex,
  }) async {
    final result = await showDialog<DanmakuShieldRule>(
      context: context,
      builder: (context) {
        final media = MediaQuery.of(context);
        final insets = media.viewInsets;
        return MediaQuery(
          data: media.copyWith(
            viewInsets: EdgeInsets.fromLTRB(
              insets.left.clamp(0.0, double.infinity),
              insets.top.clamp(0.0, double.infinity),
              insets.right.clamp(0.0, double.infinity),
              insets.bottom.clamp(0.0, double.infinity),
            ),
          ),
          child: _RuleDialog(rule: rule),
        );
      },
    );
    if (result == null || !mounted) return;
    final current = ref.read(danmakuSettingsProvider);
    final rules = [...current.shieldRules];
    if (index != null) {
      rules[index] = result;
    } else {
      if (rules.length >= DanmakuShieldRule.maxRules) {
        _message('最多保存 256 条屏蔽规则');
        return;
      }
      if (rules.any(
        (r) => r.text == result.text && r.isRegex == result.isRegex,
      )) {
        return;
      }
      rules.add(result);
    }
    await _update(
      current.copyWith(
        shieldRules: rules,
        blockedWords: legacyIndex == null
            ? null
            : ([...current.blockedWords]..removeAt(legacyIndex)),
      ),
    );
  }

  Future<void> _importRules() async {
    final input = await showDialog<String>(
      context: context,
      builder: (_) => const _ImportDialog(),
    );
    if (input == null || !mounted) return;
    try {
      final current = ref.read(danmakuSettingsProvider);
      await _update(current.importShieldRules(input));
      if (mounted) _message('已合并导入屏蔽规则');
    } on FormatException catch (error) {
      _message('导入失败：${error.message}');
    }
  }

  Future<void> _exportRules() async {
    final text = ref.read(danmakuSettingsProvider).exportShieldRules();
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('导出屏蔽规则'),
        content: SizedBox(
          width: 520,
          child: SingleChildScrollView(child: SelectableText(text)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('关闭'),
          ),
          FilledButton(
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: text));
              if (dialogContext.mounted) Navigator.pop(dialogContext);
              if (mounted) _message('已复制屏蔽规则');
            },
            child: const Text('复制'),
          ),
        ],
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.children});
  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => AppCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: Theme.of(context).textTheme.titleSmall),
        const SizedBox(height: AppSpacing.xs),
        ...children,
      ],
    ),
  );
}

class _RuleDialog extends StatefulWidget {
  const _RuleDialog({this.rule});
  final DanmakuShieldRule? rule;
  @override
  State<_RuleDialog> createState() => _RuleDialogState();
}

class _RuleDialogState extends State<_RuleDialog> {
  late final TextEditingController _text;
  late bool _regex;
  String? _error;
  @override
  void initState() {
    super.initState();
    _text = TextEditingController(text: widget.rule?.text ?? '');
    _regex = widget.rule?.isRegex ?? false;
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _save() {
    final rule = DanmakuShieldRule(
      text: _text.text.trim(),
      isRegex: _regex,
      enabled: widget.rule?.enabled ?? true,
    );
    final error = rule.validationError;
    if (error != null) {
      setState(() => _error = error);
      return;
    }
    Navigator.pop(context, rule);
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.rule == null ? '添加屏蔽规则' : '编辑屏蔽规则'),
    content: SizedBox(
      width: 440,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _text,
            autofocus: true,
            maxLength: DanmakuShieldRule.maxLength,
            decoration: InputDecoration(
              labelText: _regex ? '正则表达式（无需斜杠）' : '屏蔽关键词',
              errorText: _error,
            ),
            onSubmitted: (_) => _save(),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('正则表达式'),
            value: _regex,
            onChanged: (value) => setState(() {
              _regex = value;
              _error = null;
            }),
          ),
        ],
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('取消'),
      ),
      FilledButton(onPressed: _save, child: const Text('保存')),
    ],
  );
}

class _ImportDialog extends StatefulWidget {
  const _ImportDialog();
  @override
  State<_ImportDialog> createState() => _ImportDialogState();
}

class _ImportDialogState extends State<_ImportDialog> {
  final _text = TextEditingController();
  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('导入屏蔽规则'),
    content: SizedBox(
      width: 520,
      child: TextField(
        controller: _text,
        minLines: 4,
        maxLines: 10,
        maxLength: 128 * 1024,
        decoration: const InputDecoration(hintText: '粘贴导出的 JSON，或每行一个关键词 /正则/'),
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('取消'),
      ),
      FilledButton(
        onPressed: () => Navigator.pop(context, _text.text),
        child: const Text('合并导入'),
      ),
    ],
  );
}
