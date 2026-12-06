import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/db/app_database.dart';
import '../../core/models/media_item.dart';
import '../../core/models/media_type.dart';
import '../../core/models/source_descriptor.dart';
import '../../core/models/source_exception.dart';
import '../../core/router/app_router.dart';
import '../../core/source/http_client.dart';
import '../../core/source/kazumi_source.dart';
import '../../core/source/source_api.dart';
import '../../core/source/source_providers.dart';
import '../../core/source/source_registry.dart';
import '../library/data/anime_identity_repository.dart';

Future<MediaItem?> showAnimeSources(
  BuildContext context,
  MediaItem item, {
  bool replacePlayer = false,
}) async {
  final selected = await showModalBottomSheet<MediaItem>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => AnimeSourceSheet(item: item),
  );
  if (selected != null && context.mounted && replacePlayer) {
    context.pushReplacement(AppRoutes.detailFor(selected), extra: selected);
  }
  return selected;
}

class AnimeSourceSheet extends ConsumerStatefulWidget {
  const AnimeSourceSheet({super.key, required this.item});
  final MediaItem item;
  @override
  ConsumerState<AnimeSourceSheet> createState() => _AnimeSourceSheetState();
}

class _AnimeSourceSheetState extends ConsumerState<AnimeSourceSheet> {
  static const _searchTimeout = Duration(seconds: 30);
  static const _maxConcurrentSearches = 4;

  late final _query = TextEditingController(text: widget.item.title);
  List<SourceEntry> _sources = [];
  Set<String> _availableSourceIds = {};
  final _results = <String, List<MediaItem>>{};
  final _errors = <String, String>{};
  final _verification = <String, KazumiVerificationRequired>{};
  final _pending = <String>{};
  final _queued = <String>{};
  final _keywords = <String, String>{};
  final _sessions = <String, int>{};
  final _owners = <String, SourceRequestCancellation>{};
  final _expanded = <String>{};
  List<_RecentCandidate> _recent = [];
  int _generation = 0;
  String? _loadError;
  bool _loaded = false;
  MediaItem? _subject;
  List<AnimeSourceLinkRow> _saved = [];
  Iterable<MediaItem> _visibleResults(String id) {
    final results = _results[id] ?? const <MediaItem>[];
    return _expanded.contains(id) ? results : results.take(3);
  }

  String? _aliasFor(List<AnimeSourceLinkRow> saved, String sourceId) {
    final alias = saved
        .where((link) => link.sourceId == sourceId)
        .firstOrNull
        ?.alias;
    return alias == null || alias.isEmpty ? null : alias;
  }

  String _keywordFor(String sourceId) =>
      _keywords[sourceId] ??
      _aliasFor(_saved, sourceId) ??
      _query.text.trim();

  void _cancelSearches() {
    for (final owner in _owners.values) {
      owner.cancel('搜索已取消');
    }
    _owners.clear();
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
    _query.dispose();
    super.dispose();
  }

  Future<void> _start({bool explicitQuery = false}) async {
    final query = _query.text.trim();
    if (query.isEmpty) return;
    final generation = ++_generation;
    _cancelSearches();
    setState(() {
      _loaded = false;
      _sources = [];
      _availableSourceIds = {};
      _results.clear();
      _expanded.clear();
      _errors.clear();
      _verification.clear();
      _recent = [];
      _loadError = null;
    });
    try {
      final identity = ref.read(animeIdentityRepositoryProvider);
      final subject = await identity.subjectFor(widget.item) ?? widget.item;
      final saved = await identity.links(subject);
      if (!mounted || generation != _generation) return;
      final snapshot = await ref.read(sourcesProvider.future);
      if (!mounted || generation != _generation) return;
      final availableSourceIds = {
        for (final entry in snapshot.enabledEntries)
          if (entry.descriptor.type == MediaType.anime &&
              entry.supports(SourceCapability.detail) &&
              entry.supports(SourceCapability.content))
            entry.descriptor.id,
      };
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
      // Resolve recent candidates once per load, never from build: disabled or
      // removed sources stay in the identity table but are not offered here.
      final recentLinks = saved
          .where(
            (link) =>
                link.remoteId != null &&
                availableSourceIds.contains(link.sourceId),
          )
          .toList();
      final candidates = await Future.wait(
        recentLinks.map(identity.candidateFor),
      );
      if (!mounted || generation != _generation) return;
      final recent = <_RecentCandidate>[
        for (var index = 0; index < recentLinks.length; index++)
          if (candidates[index] != null)
            _RecentCandidate(recentLinks[index], candidates[index]!),
      ];
      final keywords = <String, String>{
        for (final entry in sources)
          entry.descriptor.id: explicitQuery
              ? query
              : _aliasFor(saved, entry.descriptor.id) ?? query,
      };
      _subject = subject;
      _saved = saved;
      _availableSourceIds = availableSourceIds;
      _sources = sources;
      _recent = recent;
      _keywords
        ..clear()
        ..addAll(keywords);
      setState(() {
        _loaded = true;
        _queued.addAll(keywords.keys);
      });
      final queue = List<SourceEntry>.of(sources);
      Future<void> worker() async {
        while (mounted && generation == _generation && queue.isNotEmpty) {
          final entry = queue.removeAt(0);
          final id = entry.descriptor.id;
          if (!_queued.contains(id)) continue;
          await _search(
            entry,
            generation,
            query: _keywords[id],
          );
        }
      }

      await Future.wait(
        List.generate(
          sources.length.clamp(0, _maxConcurrentSearches),
          (_) => worker(),
        ),
      );
    } catch (error) {
      if (mounted && generation == _generation) {
        setState(() {
          _loadError = '$error';
          _loaded = true;
        });
      }
    }
  }

  Future<void> _search(
    SourceEntry entry,
    int generation, {
    String? query,
  }) async {
    if (!mounted || generation != _generation) return;
    final id = entry.descriptor.id;
    final keyword = query ?? _keywordFor(id);
    final session = (_sessions[id] ?? 0) + 1;
    _sessions[id] = session;
    _owners.remove(id)?.cancel('搜索已替换');
    final owner = _owners[id] = SourceRequestCancellation();
    _keywords[id] = keyword;
    setState(() {
      _queued.remove(id);
      _pending.add(id);
      _errors.remove(id);
      _verification.remove(id);
    });
    try {
      final result = await owner
          .run(() => (entry.source as SearchProvider).search(keyword))
          .timeout(
            _searchTimeout,
            onTimeout: () {
              owner.cancel('搜索来源超时');
              throw TimeoutException('搜索来源超时');
            },
          );
      if (!mounted || generation != _generation || session != _sessions[id]) {
        return;
      }
      setState(
        () => _results[id] = result
            .where(
              (item) => item.sourceId == id && item.type == MediaType.anime,
            )
            .toList(),
      );
    } catch (error) {
      if (mounted && generation == _generation && session == _sessions[id]) {
        if (error is KazumiVerificationRequired) _verification[id] = error;
        setState(
          () => _errors[id] = error is SourceException
              ? error.userMessage
              : SourceException.sanitizeMessage('$error'),
        );
      }
    } finally {
      if (mounted && generation == _generation && session == _sessions[id]) {
        _owners.remove(id);
        setState(() => _pending.remove(id));
      }
    }
  }

  Future<void> _verify(SourceEntry entry) async {
    final id = entry.descriptor.id;
    final challenge = _verification[id];
    final source = entry.source;
    if (challenge == null || source is! KazumiSource) return;
    final generation = _generation;
    try {
      final saved = await source.openWebSession(url: challenge.url);
      if (!mounted || generation != _generation || !saved) return;
      final snapshot = await ref.read(sourcesProvider.future);
      if (!mounted || generation != _generation) return;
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
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('当前平台无法打开站点验证；未宣称验证成功，请改选来源')),
        );
      }
    }
  }

  Future<void> _choose(MediaItem candidate) async {
    final generation = _generation;
    try {
      final snapshot = await ref.read(sourcesProvider.future);
      if (!mounted || generation != _generation) return;
      final current = snapshot.enabledEntries
          .where(
            (entry) =>
                entry.descriptor.id == candidate.sourceId &&
                entry.descriptor.type == MediaType.anime &&
                entry.supports(SourceCapability.detail) &&
                entry.supports(SourceCapability.content),
          )
          .firstOrNull;
      if (current == null || candidate.type != MediaType.anime) {
        throw StateError('此播放来源已停用，请选择其他来源');
      }
      final subject = _subject ?? widget.item;
      // Choosing a concrete site work is the explicit identity decision; the
      // mapping remains internal to resume, not a separate binding workflow.
      if (subject.sourceId != candidate.sourceId) {
        await ref
            .read(animeIdentityRepositoryProvider)
            .confirm(subject, candidate);
      }
      if (!mounted || generation != _generation) return;
      Navigator.pop(context, candidate);
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(SourceException.sanitizeMessage('$error'))),
        );
      }
    }
  }

  Future<void> _alias(SourceEntry entry) async {
    final id = entry.descriptor.id;
    final generation = _generation;
    final controller = TextEditingController(
      text: _aliasFor(_saved, id) ?? _query.text,
    );
    final value = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('${entry.descriptor.name} · 搜索别名'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(labelText: '仅用于本站，不证明作品身份'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, controller.text.trim()),
            child: const Text('保存并搜索'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (value == null || !mounted || generation != _generation) return;
    try {
      await ref
          .read(animeIdentityRepositoryProvider)
          .saveAlias(_subject ?? widget.item, id, value);
      final saved = await ref
          .read(animeIdentityRepositoryProvider)
          .links(_subject ?? widget.item);
      if (!mounted || generation != _generation) return;
      _saved = saved;
      final keyword = value.isEmpty ? _query.text.trim() : value;
      _keywords[id] = keyword;
      await _search(
        entry,
        _generation,
        query: keyword,
      );
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('$error')));
      }
    }
  }

  @override
  Widget build(BuildContext context) => SafeArea(
    child: SizedBox(
      height: MediaQuery.sizeOf(context).height * .8,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          16,
          0,
          16,
          MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('选择播放来源', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 8),
            TextField(
              controller: _query,
              onSubmitted: (_) => _start(explicitQuery: true),
              decoration: InputDecoration(
                labelText: '番剧名称或别名',
                suffixIcon: IconButton(
                  tooltip: '搜索所有播放来源',
                  onPressed: () => _start(explicitQuery: true),
                  icon: const Icon(Icons.search),
                ),
              ),
            ),
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 8),
              child: Text('核对季数、年份与标题后选择，搜索结果可能包含同名作品。'),
            ),
            Expanded(
              child: !_loaded
                  ? const Center(child: CircularProgressIndicator())
                  : ListView(
                      children: [
                        for (final recent in _recent.where(
                          (recent) => _availableSourceIds.contains(
                            recent.link.sourceId,
                          ),
                        ))
                          ListTile(
                            title: Text('最近使用 · ${recent.item.title}'),
                            subtitle: const Text('选择作品后查看本站播放列表和剧集'),
                            onTap: () => _choose(recent.item),
                            trailing: IconButton(
                              tooltip: '移除此播放来源记录',
                              icon: const Icon(Icons.link_off),
                              onPressed: () async {
                                final generation = _generation;
                                final confirmed = await showDialog<bool>(
                                  context: context,
                                  builder: (context) => AlertDialog(
                                    title: const Text('移除播放来源记录'),
                                    content: const Text(
                                      '移除本站选择记录，保留收藏、观看历史与下载。',
                                    ),
                                    actions: [
                                      TextButton(
                                        onPressed: () =>
                                            Navigator.pop(context, false),
                                        child: const Text('取消'),
                                      ),
                                      FilledButton(
                                        onPressed: () =>
                                            Navigator.pop(context, true),
                                        child: const Text('移除'),
                                      ),
                                    ],
                                  ),
                                );
                                if (confirmed != true ||
                                    !mounted ||
                                    generation != _generation) {
                                  return;
                                }
                                await ref
                                    .read(animeIdentityRepositoryProvider)
                                    .forget(
                                      _subject ?? widget.item,
                                      recent.link.sourceId,
                                    );
                                if (mounted && generation == _generation) {
                                  await _start();
                                }
                              },
                            ),
                          ),
                        if (_loadError != null)
                          ListTile(
                            title: Text(_loadError!),
                            trailing: TextButton(
                              onPressed: _start,
                              child: const Text('重试'),
                            ),
                          ),
                        if (_sources.isEmpty && _loadError == null)
                          const ListTile(
                            title: Text('尚未启用番剧播放来源'),
                            subtitle: Text('添加番剧规则后，可以在这里跨站搜索。'),
                          ),
                        for (final source in _sources) ...[
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text(source.descriptor.name),
                            subtitle: Text(
                              _queued.contains(source.descriptor.id)
                                  ? '排队中…'
                                  : _pending.contains(source.descriptor.id)
                                  ? '正在搜索…'
                                  : _errors[source.descriptor.id] ??
                                        ((_results[source.descriptor.id] ?? [])
                                                .isEmpty
                                            ? '未找到匹配，试试其他别名'
                                            : '${_results[source.descriptor.id]!.length} 个结果'),
                            ),
                            trailing: _pending.contains(source.descriptor.id)
                                ? const SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : _queued.contains(source.descriptor.id)
                                ? const Icon(Icons.hourglass_empty, size: 20)
                                : Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      if (_verification.containsKey(
                                        source.descriptor.id,
                                      ))
                                        IconButton(
                                          tooltip: '打开站点人工验证',
                                          onPressed: () => _verify(source),
                                          icon: const Icon(
                                            Icons.open_in_browser,
                                          ),
                                        ),
                                      IconButton(
                                        tooltip: '保存本站别名',
                                        onPressed: () => _alias(source),
                                        icon: const Icon(Icons.edit_outlined),
                                      ),
                                      IconButton(
                                        tooltip: '重试此来源',
                                        onPressed: () => _search(
                                          source,
                                          _generation,
                                          query: _keywordFor(
                                            source.descriptor.id,
                                          ),
                                        ),
                                        icon: const Icon(Icons.refresh),
                                      ),
                                    ],
                                  ),
                          ),
                          for (final item in _visibleResults(
                            source.descriptor.id,
                          ))
                            ListTile(
                              title: Text(item.title),
                              trailing: const Icon(Icons.play_circle_outline),
                              onTap: () => _choose(item),
                            ),
                          if ((_results[source.descriptor.id]?.length ?? 0) > 3)
                            TextButton(
                              onPressed: () => setState(() {
                                if (!_expanded.add(source.descriptor.id)) {
                                  _expanded.remove(source.descriptor.id);
                                }
                              }),
                              child: Text(
                                _expanded.contains(source.descriptor.id)
                                    ? '收起结果'
                                    : '展开全部 ${_results[source.descriptor.id]!.length} 个结果',
                              ),
                            ),
                          const Divider(),
                        ],
                      ],
                    ),
            ),
            TextButton.icon(
              onPressed: () {
                Navigator.pop(context);
                context.push('${AppRoutes.sources}?type=anime');
              },
              icon: const Icon(Icons.extension_outlined),
              label: const Text('添加与管理番剧来源'),
            ),
          ],
        ),
      ),
    ),
  );
}

class _RecentCandidate {
  const _RecentCandidate(this.link, this.item);
  final AnimeSourceLinkRow link;
  final MediaItem item;
}
