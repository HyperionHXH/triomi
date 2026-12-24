import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/db/app_database.dart';
import '../../core/models/media_item.dart';
import '../../core/models/media_type.dart';
import '../../core/models/source_descriptor.dart';
import '../../core/models/source_exception.dart';
import '../../core/platform/platform_channel.dart';
import '../../core/router/app_router.dart';
import '../../core/source/kazumi_source.dart';
import '../../core/source/source_api.dart';
import '../../core/source/source_providers.dart';
import '../../core/source/source_registry.dart';
import '../../core/source/source_search_requests.dart';
import '../../core/theme/app_tokens.dart';
import '../diagnostics/failure_diagnostic.dart';
import '../library/data/anime_identity_repository.dart';
import '../player/player_page.dart';

/// Returns the selected work immediately; the player owns catalog loading.
Future<PlayerArgs?> showAnimeSources(BuildContext context, MediaItem item) =>
    showModalBottomSheet<PlayerArgs>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => AnimeSourceSheet(item: item),
    );

class AnimeSourceSheet extends ConsumerStatefulWidget {
  const AnimeSourceSheet({super.key, required this.item});
  final MediaItem item;
  @override
  ConsumerState<AnimeSourceSheet> createState() => _AnimeSourceSheetState();
}

enum _SourceDisplay { preview, expanded, collapsed }

enum _SourceAction { alias, retry, verify, browser, copyDiagnostic }

class _AnimeSourceSheetState extends ConsumerState<AnimeSourceSheet> {
  static const _searchTimeout = Duration(seconds: 30);
  static const _previewCount = 1;

  String get _title => widget.item.title.trim();

  final _results = <String, List<MediaItem>>{};
  final _errors = <String, String>{};
  final _failures = <String, Object>{};
  final _verification = <String, KazumiVerificationRequired>{};
  final _pending = <String>{};
  final _queued = <String>{};
  final _keywords = <String, String>{};
  final _sessions = <String, int>{};
  final _requests = SourceSearchRequests();
  final _display = <String, _SourceDisplay>{};
  List<SourceEntry> _sources = [];
  List<AnimeSourceLinkRow> _saved = [];
  MediaItem? _subject;
  int _generation = 0;
  bool _loaded = false;
  bool _autoExpanded = false;
  String? _loadError;
  String? _actionError;
  bool _selected = false;
  bool _verifying = false;

  String? _aliasFor(List<AnimeSourceLinkRow> saved, String sourceId) {
    final alias = saved
        .where((link) => link.sourceId == sourceId)
        .firstOrNull
        ?.alias;
    return alias == null || alias.isEmpty ? null : alias;
  }

  String _keywordFor(String sourceId) =>
      _keywords[sourceId] ?? _aliasFor(_saved, sourceId) ?? _title;

  void _cancelSearches() {
    _requests.cancelAll();
    _sessions.clear();
    _queued.clear();
    _pending.clear();
  }

  @override
  void initState() {
    super.initState();
    unawaited(_start());
  }

  @override
  void dispose() {
    _generation++;
    _cancelSearches();
    super.dispose();
  }

  Future<void> _start() async {
    final query = _title;
    if (query.isEmpty) {
      setState(() {
        _loaded = true;
        _loadError = '缺少作品名称';
      });
      return;
    }
    final generation = ++_generation;
    _cancelSearches();
    setState(() {
      _loaded = false;
      _sources = [];
      _results.clear();
      _display.clear();
      _errors.clear();
      _failures.clear();
      _verification.clear();
      _loadError = null;
      _actionError = null;
      _autoExpanded = false;
    });
    try {
      final identity = ref.read(animeIdentityRepositoryProvider);
      final subject = await identity.subjectFor(widget.item) ?? widget.item;
      final saved = await identity.links(subject);
      if (!mounted || generation != _generation) return;
      final snapshot = await ref.read(sourcesProvider.future);
      if (!mounted || generation != _generation) return;
      final sources = snapshot.enabledEntries
          .where(
            (entry) =>
                entry.isManageable &&
                entry.descriptor.type == MediaType.anime &&
                entry.source is SearchProvider &&
                entry.supports(SourceCapability.detail) &&
                entry.supports(SourceCapability.content),
          )
          .toList();
      final keywords = <String, String>{
        for (final entry in sources)
          entry.descriptor.id: _aliasFor(saved, entry.descriptor.id) ?? query,
      };
      _subject = subject;
      _saved = saved;
      _sources = sources;
      _keywords
        ..clear()
        ..addAll(keywords);
      setState(() {
        _loaded = true;
        _queued.addAll(keywords.keys);
      });
      await Future.wait(
        sources.map(
          (entry) =>
              _search(entry, generation, query: _keywords[entry.descriptor.id]),
        ),
      );
    } catch (error) {
      if (mounted && generation == _generation) {
        setState(() {
          _loadError = SourceException.sanitizeMessage('$error');
          _loaded = true;
        });
      }
    }
  }

  Future<void> _search(
    SourceEntry entry,
    int generation, {
    String? query,
    bool afterVerification = false,
  }) async {
    if (!mounted || generation != _generation) return;
    final id = entry.descriptor.id;
    final keyword = query ?? _keywordFor(id);
    final session = (_sessions[id] ?? 0) + 1;
    _sessions[id] = session;
    _keywords[id] = keyword;
    setState(() {
      _results.remove(id);
      _errors.remove(id);
      _failures.remove(id);
      _verification.remove(id);
    });
    try {
      final (_, result) = await _requests.run(
        id: id,
        type: MediaType.anime,
        snapshot: () => ref.read(sourcesProvider.future),
        timeout: (_) => _searchTimeout,
        search: (_, provider) {
          if (mounted &&
              generation == _generation &&
              session == _sessions[id]) {
            setState(() {
              _queued.remove(id);
              _pending.add(id);
            });
          }
          return provider.search(keyword);
        },
      );
      if (!mounted || generation != _generation || session != _sessions[id]) {
        return;
      }
      final seen = <String>{};
      final filtered = [
        for (final item in result)
          if (item.sourceId == id &&
              item.type == MediaType.anime &&
              item.remoteId.trim().isNotEmpty &&
              seen.add(item.remoteId))
            item,
      ];
      setState(() {
        _results[id] = filtered;
        if (!_autoExpanded && filtered.isNotEmpty) {
          _autoExpanded = true;
          _display[id] = _SourceDisplay.preview;
        }
      });
    } catch (error) {
      if (mounted && generation == _generation && session == _sessions[id]) {
        if (error is KazumiVerificationRequired) _verification[id] = error;
        _failures[id] = error;
        setState(
          () => _errors[id] = error is KazumiVerificationRequired
              ? (afterVerification ? '本站仍要求验证，请更换来源' : '需要网站验证')
              : error is SourceException
              ? error.userMessage
              : SourceException.sanitizeMessage('$error'),
        );
      }
    } finally {
      if (mounted && generation == _generation && session == _sessions[id]) {
        _queued.remove(id);
        setState(() => _pending.remove(id));
      }
    }
  }

  Future<void> _copyDiagnostic(SourceEntry entry) async {
    final diagnostic = FailureDiagnostic.fromError(
      phase: DiagnosticPhase.sourceSearch,
      sourceName: entry.descriptor.name,
      error: _failures[entry.descriptor.id],
    );
    await Clipboard.setData(ClipboardData(text: diagnostic.format()));
    if (!mounted) return;
    ScaffoldMessenger.maybeOf(context)
        ?.showSnackBar(const SnackBar(content: Text('已复制诊断信息')));
  }

  Future<void> _verify(SourceEntry entry) async {
    final id = entry.descriptor.id;
    final challenge = _verification[id];
    final source = entry.source;
    if (_verifying || challenge == null || source is! KazumiSource) return;
    final generation = _generation;
    final session = _sessions[id];
    setState(() {
      _verifying = true;
      _actionError = null;
    });
    try {
      final saved = await source.openWebSession(url: challenge.url);
      if (!mounted ||
          !saved ||
          generation != _generation ||
          session != _sessions[id]) {
        return;
      }
      final snapshot = await ref.read(sourcesProvider.future);
      if (!mounted || generation != _generation || session != _sessions[id]) {
        return;
      }
      final current = snapshot.enabledEntries
          .where(
            (candidate) =>
                candidate.descriptor.id == id &&
                candidate.descriptor.type == MediaType.anime &&
                candidate.supports(SourceCapability.detail) &&
                candidate.supports(SourceCapability.content),
          )
          .firstOrNull;
      if (current == null) return;
      await _search(
        current,
        generation,
        query: _keywordFor(id),
        afterVerification: true,
      );
    } catch (_) {
      if (mounted && generation == _generation && session == _sessions[id]) {
        setState(() => _actionError = '无法打开站点验证，请改选来源');
      }
    } finally {
      if (mounted) setState(() => _verifying = false);
    }
  }

  Future<void> _openVerificationWebsite(SourceEntry entry) async {
    final challenge = _verification[entry.descriptor.id];
    if (challenge == null) return;
    try {
      if (await platformChannel.launchExternalUrl(
        Uri.parse(challenge.url).origin,
      )) {
        return;
      }
    } catch (_) {
      // Report only an actionable message; never expose a source request URL.
    }
    if (mounted) setState(() => _actionError = '无法打开系统浏览器');
  }

  void _open(MediaItem candidate) {
    if (_selected || ModalRoute.isCurrentOf(context) == false) return;
    _selected = true;
    _cancelSearches();
    Navigator.pop(
      context,
      PlayerArgs.site(item: candidate, subject: _subject ?? widget.item),
    );
  }

  Future<void> _alias(SourceEntry entry) async {
    final id = entry.descriptor.id;
    final generation = _generation;
    var keyword = _keywordFor(id);
    final value = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('${entry.descriptor.name} · 本站别名'),
        content: TextFormField(
          initialValue: keyword,
          onChanged: (value) => keyword = value,
          autofocus: true,
          decoration: const InputDecoration(labelText: '仅用于本站'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, keyword.trim()),
            child: const Text('保存并搜索'),
          ),
        ],
      ),
    );
    if (value == null || !mounted || generation != _generation) return;
    try {
      final subject = _subject ?? widget.item;
      await ref
          .read(animeIdentityRepositoryProvider)
          .saveAlias(subject, id, value);
      final saved = await ref
          .read(animeIdentityRepositoryProvider)
          .links(subject);
      if (!mounted || generation != _generation) return;
      _saved = saved;
      final keyword = value.isEmpty ? _title : value;
      _keywords[id] = keyword;
      await _search(entry, _generation, query: keyword);
    } catch (error) {
      if (mounted && generation == _generation) {
        setState(
          () => _actionError = SourceException.sanitizeMessage('$error'),
        );
      }
    }
  }

  String _statusLabel(SourceEntry entry) {
    final id = entry.descriptor.id;
    if (_queued.contains(id)) return '排队中';
    if (_pending.contains(id)) return '搜索中';
    if (_errors.containsKey(id)) {
      return _verification.containsKey(id) ? '需要验证' : '搜索失败';
    }
    final results = _results[id];
    if (results == null) return '等待';
    return results.isEmpty ? '无结果' : '${results.length} 个结果';
  }

  void _toggleGroup(String id) {
    setState(() {
      _autoExpanded = true;
      _display[id] =
          (_display[id] ?? _SourceDisplay.collapsed) == _SourceDisplay.collapsed
          ? _SourceDisplay.preview
          : _SourceDisplay.collapsed;
    });
  }

  void _showAll(String id, bool showAll) {
    setState(() {
      _autoExpanded = true;
      _display[id] = showAll ? _SourceDisplay.preview : _SourceDisplay.expanded;
    });
  }

  Widget _buildGroup(SourceEntry entry) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final id = entry.descriptor.id;
    final display = _display[id] ?? _SourceDisplay.collapsed;
    final collapsed = display == _SourceDisplay.collapsed;
    final results = _results[id] ?? const <MediaItem>[];
    final hasChallenge = _verification.containsKey(id);

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xs),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Semantics(
                  button: true,
                  expanded: !collapsed,
                  label: '${entry.descriptor.name}，${_statusLabel(entry)}',
                  onTap: () => _toggleGroup(id),
                  excludeSemantics: true,
                  child: InkWell(
                    borderRadius: AppRadius.controlRadius,
                    onTap: () => _toggleGroup(id),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 44),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.xs,
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                entry.descriptor.name,
                                style: theme.textTheme.labelLarge,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(width: AppSpacing.xs),
                            Text(
                              _statusLabel(entry),
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: colors.onSurfaceVariant,
                              ),
                            ),
                            const SizedBox(width: AppSpacing.xxs),
                            Icon(
                              collapsed
                                  ? Icons.expand_more_rounded
                                  : Icons.expand_less_rounded,
                              size: 20,
                              color: colors.onSurfaceVariant,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              PopupMenuButton<_SourceAction>(
                tooltip: '${entry.descriptor.name} 的更多操作',
                icon: const Icon(Icons.more_horiz_rounded, size: 20),
                onSelected: (action) {
                  setState(() => _actionError = null);
                  switch (action) {
                    case _SourceAction.alias:
                      unawaited(_alias(entry));
                    case _SourceAction.retry:
                      unawaited(
                        _search(entry, _generation, query: _keywordFor(id)),
                      );
                    case _SourceAction.verify:
                      unawaited(_verify(entry));
                    case _SourceAction.browser:
                      unawaited(_openVerificationWebsite(entry));
                    case _SourceAction.copyDiagnostic:
                      unawaited(_copyDiagnostic(entry));
                  }
                },
                itemBuilder: (context) => [
                  const PopupMenuItem(
                    value: _SourceAction.alias,
                    child: Text('保存本站别名'),
                  ),
                  const PopupMenuItem(
                    value: _SourceAction.retry,
                    child: Text('重试'),
                  ),
                  if (hasChallenge && collapsed)
                    PopupMenuItem(
                      enabled: !_verifying,
                      value: _SourceAction.verify,
                      child: const Text('打开站点验证'),
                    ),
                  if (hasChallenge)
                    PopupMenuItem(
                      enabled: !_verifying,
                      value: _SourceAction.browser,
                      child: const Text('在浏览器打开'),
                    ),
                  if (_errors.containsKey(id))
                    const PopupMenuItem(
                      value: _SourceAction.copyDiagnostic,
                      child: Text('复制诊断'),
                    ),
                ],
              ),
            ],
          ),
          if (!collapsed) _buildGroupBody(entry, display, results),
        ],
      ),
    );
  }

  Widget _buildGroupBody(
    SourceEntry entry,
    _SourceDisplay display,
    List<MediaItem> results,
  ) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final id = entry.descriptor.id;
    if (results.isEmpty) {
      final error = _errors[id];
      final status = _pending.contains(id) || _queued.contains(id)
          ? '正在搜索…'
          : error ?? (_results.containsKey(id) ? '没有找到匹配结果' : '等待搜索');
      return Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.xs,
          AppSpacing.xxs,
          AppSpacing.xs,
          AppSpacing.xs,
        ),
        child: Row(
          children: [
            if (_pending.contains(id)) ...[
              const SizedBox(
                width: 14,
                height: 14,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
              const SizedBox(width: AppSpacing.xs),
            ],
            Expanded(
              child: Text(
                status,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: error == null ? colors.onSurfaceVariant : colors.error,
                ),
              ),
            ),
            if (_verification.containsKey(id))
              TextButton(
                onPressed: _verifying ? null : () => _verify(entry),
                child: const Text('打开站点验证'),
              )
            else if (error != null)
              TextButton(
                onPressed: () => unawaited(_copyDiagnostic(entry)),
                style: TextButton.styleFrom(
                  minimumSize: const Size(0, 32),
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.xs,
                  ),
                ),
                child: const Text('复制诊断'),
              ),
          ],
        ),
      );
    }

    final showAll = display == _SourceDisplay.expanded;
    final visible = showAll ? results : results.take(_previewCount);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final result in visible)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.xxs),
            child: Material(
              color: colors.surfaceContainerHighest,
              borderRadius: AppRadius.controlRadius,
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: () => _open(result),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 44),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.sm,
                      vertical: AppSpacing.xs,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            result.title,
                            style: theme.textTheme.bodyMedium,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        Icon(
                          Icons.play_arrow_rounded,
                          size: 20,
                          color: colors.primary,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        if (results.length > 1)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              onPressed: () => _showAll(id, showAll),
              style: TextButton.styleFrom(
                minimumSize: const Size(0, 36),
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
              ),
              child: Text(
                showAll
                    ? '收起全部 ${results.length} 个结果'
                    : '展开全部 ${results.length} 个结果',
              ),
            ),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final searching = _pending.length + _queued.length;
    final resultCount = _results.values.fold(
      0,
      (sum, results) => sum + results.length,
    );
    final progress = !_loaded
        ? '正在加载…'
        : _sources.isEmpty
        ? '没有可用来源'
        : searching > 0
        ? '正在搜索 ${_sources.length - searching}/${_sources.length} · $resultCount 个结果'
        : '${_sources.length} 个来源 · $resultCount 个结果';

    return SafeArea(
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * .8,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                0,
                AppSpacing.xs,
                0,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text('播放来源', style: theme.textTheme.titleLarge),
                  ),
                  IconButton(
                    tooltip: '关闭',
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
              child: Text(
                progress,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
            ),
            if (searching > 0)
              const Padding(
                padding: EdgeInsets.only(top: AppSpacing.xs),
                child: LinearProgressIndicator(minHeight: 2),
              ),
            if (_actionError != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.xs,
                  AppSpacing.sm,
                  0,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        _actionError!,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colors.error,
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: () => setState(() => _actionError = null),
                      child: const Text('关闭'),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: AppSpacing.xs),
            Expanded(child: _buildContent()),
          ],
        ),
      ),
    );
  }

  Widget _buildContent() {
    if (!_loaded) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_loadError != null) {
      return ListView(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
        children: [
          Text(_loadError!),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              onPressed: () => unawaited(_start()),
              child: const Text('重试'),
            ),
          ),
        ],
      );
    }
    if (_sources.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('尚未启用番剧播放来源'),
            const SizedBox(height: AppSpacing.xs),
            TextButton.icon(
              onPressed: () {
                Navigator.pop(context);
                context.push('${AppRoutes.sources}?type=anime');
              },
              icon: const Icon(Icons.extension_outlined),
              label: const Text('管理来源'),
            ),
          ],
        ),
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        0,
        AppSpacing.xs,
        AppSpacing.lg,
      ),
      itemCount: _sources.length,
      itemBuilder: (context, index) => _buildGroup(_sources[index]),
    );
  }
}
