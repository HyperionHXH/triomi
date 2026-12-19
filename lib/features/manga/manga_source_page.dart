import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:path/path.dart' as p;

import '../../core/db/app_database.dart' hide MediaItemRow;
import '../../core/db/database_provider.dart';
import '../../core/models/media_item.dart';
import '../../core/models/media_type.dart';
import '../../core/models/source_exception.dart';
import '../../core/platform/platform_channel.dart';
import '../../core/router/app_router.dart';
import '../../core/source/http_client.dart';
import '../../core/source/mihon_source.dart';
import '../../core/source/source_api.dart';
import '../../core/source/source_providers.dart';
import '../../core/source/source_registry.dart';
import '../../core/source/tag_search.dart';
import '../../core/storage/preferences.dart';
import '../../core/storage/storage_paths.dart';
import '../../core/widgets/scroll_pagination.dart';
import '../discover/manga_feed_repository.dart';
import '../discover/widgets/media_item_card.dart';
import '../library/batch_collection_page.dart';
import '../library/data/batch_collection_service.dart';
import '../library/data/library_providers.dart';
import '../local/local_comic_library_page.dart';
import '../local/local_comic_open.dart';
import '../local/local_manga_source.dart';
import '../sources/sources_page.dart';
import 'manga_extension_details_page.dart';
import 'manga_filter_snapshot.dart';
import 'manga_filters_dialog.dart';
import 'manga_item_actions.dart';
import 'manga_source_actions.dart';
import 'manga_source_layout.dart';

class MangaSourcePage extends ConsumerStatefulWidget {
  const MangaSourcePage({
    super.key,
    required this.sourceId,
    this.listing = 'popular',
    this.query = '',
    this.filtersJson,
    this.initialTags = const [],
    this.searchPage = false,
  });
  final String sourceId, listing, query;
  final String? filtersJson;
  final List<String> initialTags;
  final bool searchPage;
  static String location(
    String sourceId, {
    String listing = 'popular',
    String query = '',
    String? filtersJson,
    Iterable<String> tags = const [],
  }) => Uri(
    pathSegments: ['', 'manga', 'source', sourceId],
    queryParameters: {
      'listing': listing,
      if (query.isNotEmpty) 'query': query,
      'filters': ?filtersJson,
      if (tags.isNotEmpty) 'tag': tags.toList(),
    },
  ).toString();

  @override
  ConsumerState<MangaSourcePage> createState() => _MangaSourcePageState();
}

class _MangaSourcePageState extends ConsumerState<MangaSourcePage>
    with WidgetsBindingObserver {
  bool get _searchOnly =>
      widget.searchPage ||
      widget.listing == 'search' ||
      widget.query.isNotEmpty ||
      widget.initialTags.isNotEmpty;

  late final _search = TextEditingController(text: widget.query);
  late String _listing =
      widget.searchPage ||
          widget.query.isNotEmpty ||
          widget.initialTags.isNotEmpty
      ? 'search'
      : widget.listing;
  late String _query = widget.query;
  late List<String> _tags = List.of(widget.initialTags);
  List<Map<String, Object?>> _filters = [];
  List<Map<String, Object?>> _filterDefaults = [];
  int _filterEditEpoch = 0;
  final _items = <MediaItem>[];
  final _scroll = ScrollController();
  int _page = 0, _epoch = 0;
  bool _busy = false, _more = true, _sessionBusy = false;
  bool _pullRefreshing = false, _retryReset = false;
  final _selected = <String>{};
  bool _selecting = false, _batchBusy = false;
  MangaSourceLayout _layout = MangaSourceLayout.comfortable;
  late bool _submitted = !_searchOnly;
  late bool _showSearch =
      widget.searchPage ||
      widget.query.isNotEmpty ||
      widget.initialTags.isNotEmpty ||
      widget.listing == 'search';
  String? _error, _filterError, _localRootPath;
  SourceRequestCancellation? _request, _filterRequest;

  String get _filtersKey => 'manga.source.filters.${widget.sourceId}';

  void _restoreFilters({String? snapshot}) {
    _filters = [];
    _filterError = null;
    try {
      _filters = decodeMangaFilters(
        snapshot ??
            ref.read(preferencesProvider).get<String>(_filtersKey) ??
            '[]',
      );
    } on Object catch (error) {
      _filterError = '保存的筛选无法读取：$error。原记录保留，请打开筛选重新选择。';
    }
  }

  void _persistFilters() {
    unawaited(
      ref
          .read(preferencesProvider)
          .set(_filtersKey, jsonEncode(_filters))
          .catchError((Object error) {
            _toast('筛选已更新，但未能保存：$error');
          }),
    );
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final savedLayout = ref
        .read(preferencesProvider)
        .get<String>('manga.source.layout');
    _layout =
        MangaSourceLayout.values
            .where((value) => value.name == savedLayout)
            .firstOrNull ??
        (ref.read(preferencesProvider).get<bool>('manga.source.layout.list') ==
                true
            ? MangaSourceLayout.list
            : MangaSourceLayout.comfortable);
    _restoreFilters(snapshot: widget.filtersJson);
    if (widget.filtersJson != null && _filters.isNotEmpty) _listing = 'search';
    if (!_searchOnly ||
        _query.isNotEmpty ||
        _tags.isNotEmpty ||
        _filters.isNotEmpty ||
        _filterError != null) {
      unawaited(_load(reset: true));
    } else {
      _more = false;
    }
  }

  @override
  void didUpdateWidget(MangaSourcePage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.sourceId == widget.sourceId &&
        oldWidget.listing == widget.listing &&
        oldWidget.query == widget.query &&
        oldWidget.filtersJson == widget.filtersJson &&
        oldWidget.searchPage == widget.searchPage &&
        listEquals(oldWidget.initialTags, widget.initialTags)) {
      return;
    }
    if (oldWidget.sourceId != widget.sourceId) {
      _selecting = false;
      _selected.clear();
    }
    _query = widget.query;
    _tags = List.of(widget.initialTags);
    _search.text = _query;
    _listing = widget.searchPage || _query.isNotEmpty || _tags.isNotEmpty
        ? 'search'
        : widget.listing;
    _showSearch =
        widget.searchPage || _query.isNotEmpty || _listing == 'search';
    _restoreFilters(snapshot: widget.filtersJson);
    if (widget.filtersJson != null && _filters.isNotEmpty) _listing = 'search';
    if (_scroll.hasClients) _scroll.jumpTo(0);
    unawaited(_load(reset: true));
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _epoch++;
    _request?.cancel('已离开来源目录');
    _filterRequest?.cancel('已离开来源目录');
    _search.dispose();
    _scroll.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed ||
        !mounted ||
        _searchOnly ||
        widget.sourceId != localMangaSourceId ||
        _busy) {
      return;
    }
    // The selected folder or linked files can change outside the app.
    unawaited(_load(reset: true, keepItems: true));
  }

  void _toast(String message, {SnackBarAction? action}) {
    if (mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(message), action: action));
    }
  }

  Future<void> _load({
    bool reset = false,
    bool keepItems = false,
    bool pull = false,
    bool persistValidatedFilters = false,
  }) async {
    if ((_busy || !_more) && !reset) return;
    final epoch = reset ? ++_epoch : _epoch;
    _request?.cancel('目录条件已改变');
    if (reset) _filterRequest?.cancel('目录条件已改变');
    final owner = SourceRequestCancellation();
    _request = owner;
    final sourceId = widget.sourceId;
    final listing = _listing, query = _query;
    final tags = List<String>.of(_tags);
    final filters = listing == 'search' && tags.isEmpty
        ? copyMangaFilters(_filters)
        : <Map<String, Object?>>[];
    final nextPage = reset ? 1 : _page + 1;
    setState(() {
      _submitted = true;
      _busy = true;
      _pullRefreshing = pull;
      _error = null;
      if (reset) {
        _page = 0;
        _more = true;
        if (!keepItems) {
          _items.clear();
          _filterDefaults = [];
          _selecting = false;
          _selected.clear();
        }
      }
    });
    try {
      final loaded = await owner
          .run(() async {
            if (listing == 'search' && tags.isEmpty && _filterError != null) {
              throw FormatException(_filterError!);
            }
            final snapshot = await ref.read(sourcesProvider.future);
            if (!mounted ||
                epoch != _epoch ||
                owner.cancelled ||
                widget.sourceId != sourceId) {
              return null;
            }
            final source = snapshot.enabledEntries
                .where(
                  (e) =>
                      e.descriptor.id == sourceId &&
                      e.descriptor.type == MediaType.manga,
                )
                .firstOrNull
                ?.source;
            if (source == null) {
              throw StateError('来源已停用或移除，配置保留。请检查来源信任及平台支持。');
            }
            final defaults = source is MihonSource && filters.isNotEmpty
                ? await source.searchFilters()
                : <Map<String, Object?>>[];
            if (!mounted ||
                epoch != _epoch ||
                owner.cancelled ||
                widget.sourceId != sourceId) {
              return null;
            }
            if (filters.isNotEmpty) {
              restoreMangaFilters(defaults, filters);
              setState(() => _filterDefaults = defaults);
            }
            if (persistValidatedFilters) _persistFilters();
            final ({List<MediaItem> items, bool hasMore}) result;
            if (listing == 'search' &&
                tags.isNotEmpty &&
                source is MihonSource) {
              result = await source.searchTaggedPage(
                query,
                tags: tags,
                page: nextPage,
              );
            } else if (listing == 'search' &&
                tags.isNotEmpty &&
                source is TagSearchProvider) {
              final items = await source.searchTagged(
                query,
                tags: tags,
                page: nextPage,
              );
              result = (items: items, hasMore: items.isNotEmpty);
            } else {
              result = await ref
                  .read(mangaFeedRepositoryProvider)
                  .cataloguePage(
                    snapshot: snapshot,
                    sourceId: sourceId,
                    listing: listing,
                    query: tags.isNotEmpty
                        ? [query, ...tags].where((v) => v.isNotEmpty).join(' ')
                        : query,
                    filters: filters,
                    filterDefaults: defaults,
                    page: nextPage,
                  );
            }
            return (result: result, source: source);
          })
          .timeout(
            const Duration(seconds: 150),
            onTimeout: () {
              owner.cancel('来源目录请求超时');
              throw TimeoutException('来源目录请求超时，请重试或检查来源设置');
            },
          );
      if (loaded == null || owner.cancelled) return;
      final result = loaded.result, source = loaded.source;
      String? localRootPath;
      if (source is LocalMangaSource) {
        localRootPath =
            source.lastResolvedRootPath ?? await source.localRootPath();
      }
      if (!mounted || epoch != _epoch) return;
      setState(() {
        if (localRootPath != null) _localRootPath = localRootPath;
        if (reset) _items.clear();
        final ids = _items.map((item) => item.remoteId).toSet();
        final added = result.items
            .where(
              (item) =>
                  item.type == MediaType.manga &&
                  item.sourceId == sourceId &&
                  ids.add(item.remoteId),
            )
            .toList();
        _items.addAll(added);
        if (_selected.isNotEmpty) {
          final visible = _items.map((item) => item.remoteId).toSet();
          _selected.removeWhere((id) => !visible.contains(id));
          if (_selected.isEmpty) _selecting = false;
        }
        _page = nextPage;
        _more = result.hasMore;
        // Legacy adapters may return a fixed snapshot for every page. Stop only
        // that adapter on a repeated page, never override native hasNextPage.
        if (source is! MihonSource && nextPage > 1 && added.isEmpty) {
          _more = false;
        }
      });
    } on Object catch (error) {
      if (mounted && epoch == _epoch) {
        final activeSource = ref
            .read(sourcesProvider)
            .asData
            ?.value
            .entries
            .where(
              (e) =>
                  e.descriptor.id == sourceId &&
                  e.descriptor.type == MediaType.manga,
            )
            .firstOrNull
            ?.source;
        final message = error is SourceException
            ? (activeSource is LocalMangaSource &&
                      error.type != SourceErrorType.permission &&
                      error.message != null &&
                      error.message!.isNotEmpty
                  ? error.message!
                  : error.userMessage)
            : '$error';
        setState(() {
          if (activeSource is LocalMangaSource) {
            _localRootPath = activeSource.lastResolvedRootPath;
          }
          _error = message;
          _retryReset = reset;
        });
      }
    } finally {
      if (mounted && epoch == _epoch) setState(() => _busy = false);
      if (identical(_request, owner)) _request = null;
    }
  }

  void _selectListing(String listing) {
    setState(() {
      _listing = listing;
      _query = '';
      _search.clear();
      _tags = [];
    });
    if (_scroll.hasClients) _scroll.jumpTo(0);
    unawaited(_load(reset: true));
  }

  void _submit(String query) {
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _query = query.trim();
      _listing = 'search';
    });
    if (_scroll.hasClients) _scroll.jumpTo(0);
    unawaited(_load(reset: true));
  }

  Future<void> _openSearch() async {
    FocusManager.instance.primaryFocus?.unfocus();
    final sourceId = widget.sourceId;
    final query = _query, tags = List<String>.of(_tags);
    final filtersJson = _filterError == null
        ? jsonEncode(_filters)
        : widget.filtersJson ??
              ref.read(preferencesProvider).get<String>(_filtersKey);
    final before = mangaFilterFingerprint(_filters);
    var changed = false;
    final subscription = ref
        .read(preferencesProvider)
        .watch(_filtersKey)
        .skip(1)
        .listen((_) => changed = true);
    try {
      await Navigator.of(context).push<void>(
        MaterialPageRoute<void>(
          builder: (_) => MangaSourcePage(
            sourceId: sourceId,
            listing: 'search',
            query: query,
            initialTags: tags,
            filtersJson: filtersJson,
            searchPage: true,
          ),
        ),
      );
    } finally {
      unawaited(subscription.cancel());
    }
    if (!mounted || widget.sourceId != sourceId || !changed) return;
    setState(_restoreFilters);
    if (_listing == 'search' && before != mangaFilterFingerprint(_filters)) {
      unawaited(_load(reset: true));
    }
  }

  void _saved(MangaFeedRow row) {
    try {
      final filters = decodeMangaFilters(row.filtersJson);
      setState(() {
        _listing = 'search';
        _query = row.query;
        _tags = [];
        _search.text = row.query;
        _filters = filters;
        _filterError = null;
        _showSearch = true;
      });
    } on Object catch (error) {
      setState(() {
        _filterError = '$error';
        _listing = 'search';
        _query = row.query;
        _tags = [];
        _search.text = row.query;
        _filters = [];
        _showSearch = true;
      });
    }
    unawaited(
      _load(reset: true, persistValidatedFilters: _filterError == null),
    );
  }

  Future<void> _editFilters(SourceEntry entry) async {
    final source = entry.source;
    if (source is! MihonSource) return;
    final sourceId = widget.sourceId, epoch = _epoch;
    final editEpoch = ++_filterEditEpoch;
    _filterRequest?.cancel('已重新打开筛选');
    final owner = SourceRequestCancellation();
    _filterRequest = owner;
    final saved = copyMangaFilters(_filters);
    try {
      final fresh = await owner
          .run(source.searchFilters)
          .timeout(
            const Duration(seconds: 150),
            onTimeout: () {
              owner.cancel('来源筛选请求超时');
              throw TimeoutException('来源筛选请求超时，请重试');
            },
          );
      if (!mounted ||
          owner.cancelled ||
          epoch != _epoch ||
          editEpoch != _filterEditEpoch ||
          widget.sourceId != sourceId) {
        return;
      }
      var changed = false;
      await showDialog<void>(
        context: context,
        builder: (_) => MangaFiltersDialog(
          fresh: fresh,
          saved: saved,
          onChanged: (selected) {
            if (!mounted ||
                owner.cancelled ||
                epoch != _epoch ||
                editEpoch != _filterEditEpoch ||
                widget.sourceId != sourceId) {
              return;
            }
            changed = true;
            setState(() {
              _filters =
                  mangaFilterFingerprint(selected) ==
                      mangaFilterFingerprint(fresh)
                  ? []
                  : copyMangaFilters(selected);
              _tags = [];
              _filterDefaults = copyMangaFilters(fresh);
              _filterError = null;
              _listing = 'search';
            });
            _persistFilters();
          },
        ),
      );
      if (!mounted ||
          owner.cancelled ||
          !changed ||
          epoch != _epoch ||
          editEpoch != _filterEditEpoch ||
          widget.sourceId != sourceId) {
        return;
      }
      unawaited(_load(reset: true));
    } on Object catch (error) {
      if (mounted &&
          epoch == _epoch &&
          editEpoch == _filterEditEpoch &&
          widget.sourceId == sourceId) {
        _toast('来源筛选不可用，原条件保留：$error');
      }
    } finally {
      if (identical(_filterRequest, owner)) _filterRequest = null;
    }
  }

  Future<void> _saveSearch(SourceEntry entry) async {
    if (_filterError != null) {
      _toast('请先重新选择并应用有效筛选；原记录保留');
      return;
    }
    if (_listing != 'search') return;
    try {
      // Validate against the current APK shape before persisting a snapshot.
      if (entry.source case final MihonSource source) {
        if (_filters.isNotEmpty) {
          restoreMangaFilters(await source.searchFilters(), _filters);
        }
      }
      final generated = _query.isNotEmpty
          ? '${entry.descriptor.name} · $_query'
          : '${entry.descriptor.name} · 筛选搜索';
      if (!mounted) return;
      final name = TextEditingController(text: generated);
      final selected = await showDialog<String>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('保存搜索'),
          content: TextField(
            controller: name,
            decoration: InputDecoration(
              labelText: '名称（可选）',
              hintText: generated,
              helperText: '保存已应用的关键词与来源筛选',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('取消'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, name.text.trim()),
              child: const Text('保存'),
            ),
          ],
        ),
      );
      name.dispose();
      if (selected == null || !mounted) return;
      await ref
          .read(mangaFeedRepositoryProvider)
          .save(
            sourceId: widget.sourceId,
            name: selected.isEmpty ? generated : selected,
            kind: 'search',
            query: _query,
            filters: copyMangaFilters(_filters),
          );
      _toast('已保存搜索；相同条件保留已有行');
    } on Object catch (error) {
      _toast('未保存搜索：$error');
    }
  }

  Future<void> _sourceAction(
    SourceEntry entry,
    MangaSourceAction action,
  ) async {
    if (_sessionBusy) return;
    setState(() => _sessionBusy = true);
    try {
      await performMangaSourceAction(context, entry, action);
      if (mounted && action == MangaSourceAction.settings) {
        _filterDefaults = [];
        await _load(reset: true);
      }
    } finally {
      if (mounted) setState(() => _sessionBusy = false);
    }
  }

  Object? _executionIdentity(SourceEntry? entry) {
    if (entry == null) return null;
    final source = entry.source;
    return (
      entry.enabled,
      entry.descriptor.version,
      source,
      entry.ruleText,
      source is MihonSource ? source.versionCode : null,
      source is MihonSource ? source.apkPath : null,
      source is MihonSource ? source.signerSha256 : null,
    );
  }

  Future<void> _checkSourceAfterManagement(
    SourceEntry? before,
    String sourceId,
    int epoch,
  ) async {
    if (!mounted || widget.sourceId != sourceId || epoch != _epoch) return;
    final snapshot = await ref.read(sourcesProvider.future);
    if (!mounted || widget.sourceId != sourceId || epoch != _epoch) return;
    final current = snapshot.entries
        .where(
          (entry) =>
              entry.descriptor.id == sourceId &&
              entry.descriptor.type == MediaType.manga,
        )
        .firstOrNull;
    if (_executionIdentity(before) != _executionIdentity(current)) {
      _filterDefaults = [];
      await _load(reset: true);
    }
  }

  void _removeFilter(MangaFilterSummary summary) {
    final changed = copyMangaFilters(_filters);
    List<Object?> rows = changed;
    Map<String, Object?>? row;
    for (var i = 0; i < summary.path.length; i++) {
      row = rows[summary.path[i]] as Map<String, Object?>;
      if (i < summary.path.length - 1) rows = row['state'] as List<Object?>;
    }
    if (row == null) return;
    row['state'] = summary.selectedValue == null
        ? summary.defaultState
        : ([...(row['state'] as List)]..remove(summary.selectedValue));
    setState(() {
      _filters =
          mangaFilterFingerprint(changed) ==
              mangaFilterFingerprint(_filterDefaults)
          ? []
          : changed;
      _filterError = null;
    });
    _persistFilters();
    unawaited(_load(reset: true));
  }

  bool get _androidPlatform =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  bool get _windowsPlatform =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.windows;

  bool get _canPickLocalRoot => _androidPlatform || _windowsPlatform;

  String get _localFolderLabel => _androidPlatform ? '选择漫画文件夹' : '选择漫画目录';

  Future<void> _openLocalMangaFiles() async {
    try {
      final linked = await pickAndLinkLocalComicFiles(ref);
      if (!mounted || linked.isEmpty) return;
      if (linked.length == 1) {
        await openLocalMangaReader(context, ref, linked.single);
        if (!mounted) return;
      }
      setState(() => _localRootPath = null);
      await _load(reset: true, keepItems: true);
    } on Object catch (error) {
      if (mounted) _toast('$error');
    }
  }

  Future<void> _chooseLocalMangaRoot() async {
    if (_androidPlatform) return _chooseAndroidMangaFolder();
    final String? picked;
    try {
      picked = await platformChannel.pickDirectory();
    } on Object catch (_) {
      if (!mounted) return;
      _toast(
        '无法打开目录选择器',
        action: SnackBarAction(
          label: '重试',
          onPressed: () => unawaited(_chooseLocalMangaRoot()),
        ),
      );
      return;
    }
    if (!mounted || picked == null || picked.trim().isEmpty) return;
    final trimmed = picked.trim();
    if (trimmed.startsWith('content://') || !p.isAbsolute(trimmed)) {
      _toast('所选目录不支持直接扫描');
      return;
    }
    final normalized = storagePathIdentity(trimmed);
    await _saveLocalMangaRoot(normalized);
  }

  Future<void> _chooseAndroidMangaFolder() async {
    final Map<String, Object?>? selected;
    try {
      selected = await localComicChannel.invokeMapMethod<String, Object?>(
        'pickLocalComic',
        const <String, Object?>{'directory': true},
      );
    } on Object catch (error) {
      if (!mounted) return;
      _toast(
        '无法打开文件夹选择器：$error',
        action: SnackBarAction(
          label: '重试',
          onPressed: () => unawaited(_chooseLocalMangaRoot()),
        ),
      );
      return;
    }
    if (!mounted || selected == null) return;
    final raw = selected['paths'];
    if (raw is! List || raw.isEmpty) return;
    final uri = '${raw.first}'.trim();
    if (uri.isEmpty) return;
    try {
      await activeLocalMangaSource(ref).setDocumentRoot(uri);
    } on Object catch (error) {
      if (!mounted) return;
      _toast(
        '无法保存所选文件夹：$error',
        action: SnackBarAction(
          label: '重试',
          onPressed: () => unawaited(_chooseLocalMangaRoot()),
        ),
      );
      return;
    }
    if (!mounted) return;
    setState(() => _localRootPath = null);
    await _load(reset: true);
  }

  Future<void> _saveLocalMangaRoot(String normalized) async {
    final prefs = ref.read(preferencesProvider);
    final previous = prefs.get<String>(localMangaRootPathKey);
    try {
      await prefs.set(localMangaRootPathKey, normalized);
      await prefs.flush();
    } on Object catch (_) {
      try {
        if (previous == null) {
          await prefs.remove(localMangaRootPathKey);
        } else {
          await prefs.set(localMangaRootPathKey, previous);
        }
      } catch (_) {}
      if (!mounted) return;
      setState(() {});
      _toast(
        '本地目录保存失败',
        action: SnackBarAction(
          label: '重试',
          onPressed: () => unawaited(_saveLocalMangaRoot(normalized)),
        ),
      );
      return;
    }
    if (!mounted) return;
    setState(() => _localRootPath = null);
    await _load(reset: true);
  }

  Future<void> _resetLocalMangaRoot() async {
    if (_androidPlatform) {
      try {
        await activeLocalMangaSource(ref).setDocumentRoot(null);
      } on Object catch (error) {
        if (!mounted) return;
        _toast(
          '恢复默认目录失败：$error',
          action: SnackBarAction(
            label: '重试',
            onPressed: () => unawaited(_resetLocalMangaRoot()),
          ),
        );
        return;
      }
      if (!mounted) return;
      setState(() => _localRootPath = null);
      await _load(reset: true);
      return;
    }
    final prefs = ref.read(preferencesProvider);
    final previous = prefs.get<String>(localMangaRootPathKey);
    try {
      await prefs.remove(localMangaRootPathKey);
      await prefs.flush();
    } on Object catch (_) {
      try {
        if (previous != null) {
          await prefs.set(localMangaRootPathKey, previous);
        }
      } catch (_) {}
      if (!mounted) return;
      setState(() {});
      _toast(
        '恢复默认目录失败',
        action: SnackBarAction(
          label: '重试',
          onPressed: () => unawaited(_resetLocalMangaRoot()),
        ),
      );
      return;
    }
    if (!mounted) return;
    setState(() => _localRootPath = null);
    await _load(reset: true);
  }

  /// Selected works are always resolved from the live catalog, so a refresh
  /// cannot act on an item that is no longer listed.
  List<MediaItem> get _selectedItems => [
    for (final item in _items)
      if (_selected.contains(item.remoteId)) item,
  ];

  bool get _allSelected =>
      _items.isNotEmpty && _selected.length == _items.length;

  void _selectAll() {
    setState(() {
      if (_allSelected) {
        _selecting = false;
        _selected.clear();
      } else {
        _selecting = true;
        _selected
          ..clear()
          ..addAll(_items.map((item) => item.remoteId));
      }
    });
  }

  void _toggleSelected(MediaItem item) {
    setState(() {
      _selecting = true;
      if (!_selected.remove(item.remoteId)) _selected.add(item.remoteId);
      if (_selected.isEmpty) _selecting = false;
    });
  }

  void _startSelection(MediaItem item) {
    setState(() {
      _selecting = true;
      _selected.add(item.remoteId);
    });
  }

  void _exitSelection() {
    if (!_selecting && _selected.isEmpty) return;
    setState(() {
      _selecting = false;
      _selected.clear();
    });
  }

  void _openItem(MediaItem item) {
    if (_selecting) {
      _toggleSelected(item);
      return;
    }
    unawaited(context.push(AppRoutes.detailFor(item), extra: item));
  }

  /// Online sources keep their existing single-work action sheet. Multi-select
  /// is a local-catalog operation: it hides works from the app while the
  /// original files, reading progress and restore route stay on this device.
  void _longPressItem(MediaItem item, {required bool local}) {
    if (!local) {
      unawaited(_showItemActions(item, null));
      return;
    }
    if (_selecting) {
      _toggleSelected(item);
    } else {
      _startSelection(item);
    }
  }

  Widget _selectable(MediaItem item, Widget child) {
    if (!_selecting) return child;
    final selected = _selected.contains(item.remoteId);
    final color = Theme.of(context).colorScheme;
    return Stack(
      children: [
        child,
        if (selected)
          Positioned.fill(
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  border: Border.all(color: color.primary, width: 2),
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
          ),
        Positioned(
          top: 4,
          right: 4,
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: selected ? color.primary : color.surface,
                shape: BoxShape.circle,
                border: Border.all(color: color.primary, width: 1.5),
              ),
              child: Padding(
                padding: const EdgeInsets.all(2),
                child: Icon(
                  selected ? Icons.check : Icons.circle_outlined,
                  size: 16,
                  color: selected ? color.onPrimary : color.primary,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Future<bool> _confirmSelection(String title, String message) async =>
      await showDialog<bool>(
        context: context,
        builder: (dialog) => AlertDialog(
          scrollable: true,
          title: Text(title),
          content: Text(message),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialog, false),
              child: const Text('取消'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialog, true),
              child: const Text('确认'),
            ),
          ],
        ),
      ) ??
      false;

  Future<void> _addSelected() async {
    if (_batchBusy) return;
    final items = _selectedItems;
    if (items.isEmpty) {
      _exitSelection();
      return;
    }
    if (!await _confirmSelection(
      '加入书架',
      '将选中的 ${items.length} 部漫画加入书架？已有收藏、阅读进度、下载文件和自定义资料保留。',
    )) {
      return;
    }
    if (!mounted) return;
    setState(() => _batchBusy = true);
    try {
      final result = await BatchCollectionService(
        ref.read(databaseProvider),
      ).add(items, type: MediaType.manga);
      for (final item in items) {
        ref.invalidate(
          inLibraryProvider((sourceId: item.sourceId, remoteId: item.remoteId)),
        );
      }
      if (!mounted) return;
      setState(() {
        _selecting = false;
        _selected.clear();
      });
      _toast('已加入书架 ${result.added} 部；已在书架 ${result.kept} 部。');
    } on Object catch (error) {
      if (mounted) _toast('批量加入书架失败：$error');
    } finally {
      if (mounted) setState(() => _batchBusy = false);
    }
  }

  Future<void> _removeSelected(LocalMangaSource? local) async {
    if (_batchBusy) return;
    final items = _selectedItems;
    if (items.isEmpty) {
      _exitSelection();
      return;
    }
    final localCatalog = local != null;
    if (!await _confirmSelection(
      localCatalog ? '移出本地来源' : '移出书架',
      localCatalog
          ? '从本地来源和应用目录移出选中的 ${items.length} 部作品？'
                '原文件、阅读进度与自定义资料保留，可在「已移除作品」恢复。'
          : '将选中的 ${items.length} 部漫画移出书架？阅读历史、下载文件和自定义资料保留。',
    )) {
      return;
    }
    if (!mounted) return;
    setState(() => _batchBusy = true);
    try {
      final keys = {
        for (final item in items) (item.sourceId, item.remoteId),
      };
      // Persist the catalog exclusion before touching membership so a reload
      // during the transaction cannot bring the works back.
      if (local != null) await local.hideManyFromCatalog(items);
      await ref
          .read(libraryRepositoryProvider)
          .removeSelectedFromLibrary(keys, type: MediaType.manga);
      for (final key in keys) {
        ref.invalidate(inLibraryProvider((sourceId: key.$1, remoteId: key.$2)));
      }
      if (!mounted) return;
      setState(() {
        _items.removeWhere(
          (item) => keys.contains((item.sourceId, item.remoteId)),
        );
        _selecting = false;
        _selected.clear();
      });
      _toast(
        localCatalog
            ? '已移出 ${items.length} 部；原文件未删除，可从「已移除作品」恢复。'
            : '已移出书架 ${items.length} 部漫画。',
      );
      if (local != null) await _load(reset: true, keepItems: true);
    } on Object catch (error) {
      if (mounted) _toast('批量移出失败：$error');
    } finally {
      if (mounted) setState(() => _batchBusy = false);
    }
  }

  Widget _selectionToolbar(LocalMangaSource? local) => SafeArea(
    top: false,
    child: Material(
      color: Theme.of(context).colorScheme.surfaceContainer,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            TextButton.icon(
              onPressed: _batchBusy ? null : _addSelected,
              icon: const Icon(Icons.library_add_outlined),
              label: const Text('加入书架'),
            ),
            TextButton.icon(
              onPressed: _batchBusy
                  ? null
                  : () => unawaited(_removeSelected(local)),
              icon: Icon(
                local == null
                    ? Icons.bookmark_remove_outlined
                    : Icons.hide_source,
              ),
              label: Text(local == null ? '移出书架' : '移出本地来源'),
            ),
            if (_selected.length == 1)
              TextButton.icon(
                onPressed: _batchBusy
                    ? null
                    : () => unawaited(
                        _showItemActions(_selectedItems.single, local),
                      ),
                icon: const Icon(Icons.more_horiz),
                label: const Text('单部操作'),
              ),
          ],
        ),
      ),
    ),
  );

  Future<void> _showItemActions(MediaItem item, LocalMangaSource? local) async {
    if (local == null) {
      await showMangaItemActions(context, ref, item);
      return;
    }
    await showMangaItemActions(
      context,
      ref,
      item,
      removeFromLocalCatalog: () async {
        final repository = ref.read(libraryRepositoryProvider);
        await local.hideFromCatalog(item);
        await repository.removeFromLibrary(
          item.sourceId,
          item.remoteId,
          type: MediaType.manga,
        );
        if (!mounted) return;
        ref.invalidate(
          inLibraryProvider((sourceId: item.sourceId, remoteId: item.remoteId)),
        );
        await _load(reset: true);
      },
    );
  }

  Future<void> _restoreLocalManga(LocalMangaSource source) async {
    final entries = source.hiddenWorks.entries.toList();
    if (entries.isEmpty || !mounted) return;
    final keys = await showModalBottomSheet<Set<String>>(
      context: context,
      showDragHandle: true,
      builder: (sheet) => SafeArea(
        child: ListView.builder(
          shrinkWrap: true,
          itemCount: entries.length + 2,
          itemBuilder: (_, index) {
            if (index == 0) return const ListTile(title: Text('已移除作品'));
            if (index == 1) {
              return ListTile(
                leading: const Icon(Icons.restore_page),
                title: const Text('恢复全部'),
                onTap: () => Navigator.pop(sheet, {
                  for (final entry in entries) entry.key,
                }),
              );
            }
            final entry = entries[index - 2];
            return ListTile(
              title: Text(entry.value),
              trailing: const Icon(Icons.restore),
              onTap: () => Navigator.pop(sheet, {entry.key}),
            );
          },
        ),
      ),
    );
    if (keys == null || keys.isEmpty || !mounted) return;
    try {
      final restored = await source.restoreManyToCatalog(keys);
      if (!mounted) return;
      await _load(reset: true);
      if (mounted) _toast('已恢复 $restored 部作品。');
    } catch (error) {
      if (mounted) _toast('无法恢复作品：$error');
    }
  }

  Future<void> _action(String value, SourceEntry? entry) async {
    final sourceId = widget.sourceId, epoch = _epoch;
    switch (value) {
      case 'refresh':
        await _load(reset: true);
      case 'local-root':
        await _chooseLocalMangaRoot();
      case 'local-root-reset':
        await _resetLocalMangaRoot();
      case 'local-removed':
        if (entry?.source case final LocalMangaSource source) {
          await _restoreLocalManga(source);
        }
      case 'save':
        if (entry != null) await _saveSearch(entry);
      case 'web':
        if (entry != null) {
          await _sourceAction(entry, MangaSourceAction.session);
        }
      case 'browser':
        if (entry != null) {
          await _sourceAction(entry, MangaSourceAction.browser);
        }
      case 'plugin':
        if (entry?.source case final MihonSource source) {
          await Navigator.push(
            context,
            MaterialPageRoute<void>(
              builder: (_) =>
                  MangaExtensionDetailsPage(packageName: source.packageName),
            ),
          );
          if (mounted) await _load(reset: true);
        }
      case 'manage':
        await Navigator.push(
          context,
          MaterialPageRoute<void>(
            builder: (_) => const SourcesPage(initialType: MediaType.manga),
          ),
        );
        await _checkSourceAfterManagement(entry, sourceId, epoch);
      case 'settings':
        if (entry != null) {
          await _sourceAction(entry, MangaSourceAction.settings);
          await _checkSourceAfterManagement(entry, sourceId, _epoch);
        } else {
          _toast('此来源当前不可用；请在扩展管理或来源管理中检查插件状态');
        }
      case 'batch':
        await Navigator.push(
          context,
          MaterialPageRoute<void>(
            builder: (_) => BatchCollectionPage(
              type: MediaType.manga,
              candidates: List.of(_items),
            ),
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final snapshot = ref.watch(sourcesProvider).asData?.value;
    final entry = snapshot?.entries
        .where(
          (e) =>
              e.descriptor.id == widget.sourceId &&
              e.descriptor.type == MediaType.manga,
        )
        .firstOrNull;
    final source = entry?.source;
    final feeds = source is DiscoverProvider ? source.feeds : <DiscoverFeed>[];
    final saved =
        ref
            .watch(mangaFeedsProvider)
            .asData
            ?.value
            .where(
              (row) => row.sourceId == widget.sourceId && row.kind == 'search',
            )
            .toList() ??
        <MangaFeedRow>[];
    final searchable = entry?.enabled == true && source is SearchProvider;
    final localSource = source is LocalMangaSource ? source : null;
    final hasCustomLocalRoot =
        localSource != null &&
        (_androidPlatform
            ? localSource.hasDocumentRoot
            : (ref
                          .watch(preferencesProvider)
                          .get<String>(localMangaRootPathKey) ??
                      '')
                  .trim()
                  .isNotEmpty);
    return Scaffold(
      appBar: AppBar(
        leading: _selecting
            ? IconButton(
                tooltip: '退出多选',
                onPressed: _exitSelection,
                icon: const Icon(Icons.close),
              )
            : null,
        title: Text(
          _selecting
              ? '已选 ${_selected.length}'
              : _searchOnly
              ? '搜索 · ${entry?.descriptor.name ?? widget.sourceId}'
              : entry?.descriptor.name ?? widget.sourceId,
        ),
        actions: _selecting
            ? [
                TextButton(
                  onPressed: _selectAll,
                  child: Text(_allSelected ? '取消全选' : '全选'),
                ),
              ]
            : [
          if (!_searchOnly)
            IconButton(
              tooltip: '搜索当前来源',
              onPressed: searchable ? () => unawaited(_openSearch()) : null,
              icon: const Icon(Icons.search),
            ),
          if (entry != null && source is LocalMangaSource) ...[
            IconButton(
              tooltip: '打开漫画文件',
              onPressed: () => unawaited(_openLocalMangaFiles()),
              icon: const Icon(Icons.file_open_outlined),
            ),
            IconButton(
              tooltip: '本地文件管理',
              icon: const Icon(Icons.folder_open_outlined),
              onPressed: () async {
                await Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const LocalComicLibraryPage(),
                  ),
                );
                if (mounted) await _load(reset: true);
              },
            ),
          ],
          if (entry != null && source is! LocalMangaSource)
            IconButton(
              tooltip: mangaSourceSettingsLabel(entry),
              icon: const Icon(Icons.settings_outlined),
              onPressed: _sessionBusy
                  ? null
                  : () => unawaited(_action('settings', entry)),
            ),
          if (entry != null &&
              (source is MihonSource || entry.descriptor.baseUrl != null))
            PopupMenuButton<String>(
              tooltip: '打开来源网站',
              icon: const Icon(Icons.language),
              enabled: !_sessionBusy,
              onSelected: (value) => unawaited(_action(value, entry)),
              itemBuilder: (_) => [
                const PopupMenuItem(value: 'browser', child: Text('在外部浏览器打开')),
                if (mangaSourceSupportsSession(entry))
                  const PopupMenuItem(
                    value: 'web',
                    child: Text('应用内网页 / 会话验证'),
                  ),
              ],
            ),
          PopupMenuButton<String>(
            tooltip: '来源更多',
            onSelected: (value) => unawaited(_action(value, entry)),
            itemBuilder: (_) => [
              const PopupMenuItem(value: 'refresh', child: Text('刷新目录')),
              if (source is LocalMangaSource && _canPickLocalRoot)
                PopupMenuItem(
                  value: 'local-root',
                  child: Text(_localFolderLabel),
                ),
              if (source is LocalMangaSource && hasCustomLocalRoot)
                const PopupMenuItem(
                  value: 'local-root-reset',
                  child: Text('恢复默认目录'),
                ),
              if (source is LocalMangaSource && source.hiddenWorks.isNotEmpty)
                const PopupMenuItem(
                  value: 'local-removed',
                  child: Text('已移除作品'),
                ),
              if (entry?.enabled == true &&
                  _listing == 'search' &&
                  _tags.isEmpty)
                const PopupMenuItem(value: 'save', child: Text('保存搜索')),
              if (source is MihonSource)
                const PopupMenuItem(value: 'plugin', child: Text('插件详情')),
              if (_items.isNotEmpty)
                const PopupMenuItem(value: 'batch', child: Text('批量收藏当前结果')),
            ],
          ),
        ],
      ),
      body: PopScope(
        canPop: !_selecting,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop && _selecting) _exitSelection();
        },
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
            child: Text(
              source is LocalMangaSource
                  ? '漫画目录 · ${_localRootPath ?? source.lastResolvedRootPath ?? 'local'}'
                  : '${entry?.descriptor.lang ?? '语言未知'} · ${entry == null
                        ? '来源不可用，配置保留'
                        : !entry.enabled
                        ? '已停用'
                        : searchable
                        ? '搜索仅限此来源'
                        : '此来源不支持搜索，可浏览频道'}',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
          if (_showSearch)
            Padding(
              padding: const EdgeInsets.all(12),
              child: TextField(
                controller: _search,
                autofocus: _searchOnly && _query.isEmpty,
                enabled: searchable,
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  labelText: '在此来源搜索',
                  border: const OutlineInputBorder(),
                  suffixIcon: IconButton(
                    tooltip: '提交来源搜索',
                    onPressed: searchable ? () => _submit(_search.text) : null,
                    icon: const Icon(Icons.search),
                  ),
                ),
                onSubmitted: searchable ? _submit : null,
              ),
            ),
          if (_tags.isNotEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Wrap(
                spacing: 8,
                children: [
                  for (final tag in _tags)
                    InputChip(
                      label: Text(tag),
                      deleteButtonTooltipMessage: '移除标签 $tag',
                      onDeleted: () {
                        setState(() => _tags.remove(tag));
                        unawaited(_load(reset: true));
                      },
                    ),
                ],
              ),
            ),
          if (!_searchOnly)
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  for (final feed in feeds)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(feed.id == 'latest' ? '最近更新' : feed.name),
                        selected: _listing == feed.id,
                        onSelected: (_) => _selectListing(feed.id),
                      ),
                    ),
                  for (final row in saved)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ActionChip(
                        label: Text(row.name),
                        onPressed: () => _saved(row),
                      ),
                    ),
                ],
              ),
            ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    '${_listing == 'search' ? '搜索：${_query.isEmpty ? '来源筛选' : _query}' : feeds.where((f) => f.id == _listing).firstOrNull?.name ?? _listing} · ${_items.length} 部',
                    maxLines: 2,
                  ),
                ),
                if (source is MihonSource && entry?.enabled == true)
                  TextButton.icon(
                    onPressed: () => _editFilters(entry!),
                    icon: const Icon(Icons.filter_list),
                    label: Text(
                      _listing == 'search' &&
                              _tags.isEmpty &&
                              _filters.isNotEmpty
                          ? '筛选 · 已应用'
                          : '筛选',
                    ),
                  ),
                PopupMenuButton<MangaSourceLayout>(
                  tooltip: '显示布局',
                  icon: Icon(_layout.icon),
                  initialValue: _layout,
                  onSelected: (value) async {
                    setState(() => _layout = value);
                    await ref
                        .read(preferencesProvider)
                        .set('manga.source.layout', value.name);
                  },
                  itemBuilder: (_) => [
                    for (final value in MangaSourceLayout.values)
                      CheckedPopupMenuItem(
                        value: value,
                        checked: _layout == value,
                        child: Text(value.label),
                      ),
                  ],
                ),
              ],
            ),
          ),
          if (_listing == 'search' && _tags.isEmpty && _filters.isNotEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 120),
                child: SingleChildScrollView(
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      for (final summary in mangaFilterSummaries(
                        _filters,
                        _filterDefaults,
                      ))
                        InputChip(
                          label: Text(summary.label),
                          onDeleted: () => _removeFilter(summary),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () => _load(reset: true, keepItems: true, pull: true),
              child: LoadMoreOnScroll(
                onLoadMore: () {
                  if (_error == null && _page > 0) unawaited(_load());
                },
                child: CustomScrollView(
                  key: PageStorageKey('manga-source:${widget.sourceId}'),
                  controller: _scroll,
                  physics: const AlwaysScrollableScrollPhysics(),
                  slivers: [
                    if (_items.isEmpty &&
                        ((_busy && !_pullRefreshing) || _sessionBusy))
                      const SliverToBoxAdapter(
                        child: Padding(
                          padding: EdgeInsets.all(24),
                          child: Center(
                            child: SizedBox.square(
                              dimension: 24,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                          ),
                        ),
                      ),
                    if (_error != null)
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            children: [
                              Text(_error!),
                              const SizedBox(height: 8),
                              Wrap(
                                spacing: 12,
                                children: [
                                  TextButton(
                                    onPressed: () => _load(
                                      reset: _retryReset,
                                      keepItems: _retryReset,
                                    ),
                                    child: const Text('重试当前来源'),
                                  ),
                                  if (source is LocalMangaSource &&
                                      _canPickLocalRoot)
                                    TextButton(
                                      onPressed: () =>
                                          unawaited(_chooseLocalMangaRoot()),
                                      child: const Text('更换漫画目录'),
                                    ),
                                  if (source is LocalMangaSource &&
                                      hasCustomLocalRoot)
                                    TextButton(
                                      onPressed: () =>
                                          unawaited(_resetLocalMangaRoot()),
                                      child: const Text('恢复默认目录'),
                                    ),
                                  if (source is MihonSource)
                                    TextButton(
                                      onPressed: () => _editFilters(entry!),
                                      child: const Text('重新选择筛选'),
                                    ),
                                  TextButton(
                                    onPressed: () => _action('manage', entry),
                                    child: const Text('来源管理'),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    if (_items.isEmpty && !_busy && _error == null)
                      SliverFillRemaining(
                        hasScrollBody: false,
                        child: Center(
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child:
                                source is LocalMangaSource &&
                                    _listing != 'search'
                                ? Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Text('未发现本地漫画'),
                                      const SizedBox(height: 8),
                                      Text(
                                        '放入 CBZ、ZIP 或作品文件夹',
                                        textAlign: TextAlign.center,
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodySmall,
                                      ),
                                      const SizedBox(height: 12),
                                      Wrap(
                                        spacing: 8,
                                        children: [
                                          FilledButton.tonal(
                                            onPressed: () =>
                                                unawaited(_load(reset: true)),
                                            child: const Text('刷新目录'),
                                          ),
                                          OutlinedButton(
                                            onPressed: () => unawaited(
                                              _openLocalMangaFiles(),
                                            ),
                                            child: const Text('打开漫画文件'),
                                          ),
                                          if (_canPickLocalRoot)
                                            OutlinedButton(
                                              onPressed: () => unawaited(
                                                _chooseLocalMangaRoot(),
                                              ),
                                              child: Text(_localFolderLabel),
                                            ),
                                        ],
                                      ),
                                    ],
                                  )
                                : Text(
                                    _submitted
                                        ? (source is LocalMangaSource
                                              ? '没有匹配的本地漫画'
                                              : '此来源没有返回作品')
                                        : '输入关键词，搜索当前来源',
                                  ),
                          ),
                        ),
                      ),
                    if (_layout == MangaSourceLayout.list)
                      SliverList.builder(
                        itemCount: _items.length,
                        itemBuilder: (context, index) {
                          final raw = _items[index];
                          final item = raw.withMangaMetadata(
                            ref
                                    .watch(
                                      mangaItemMetadataProvider((
                                        raw.sourceId,
                                        raw.remoteId,
                                      )),
                                    )
                                    .asData
                                    ?.value ??
                                raw.localMangaMetadata,
                          );
                          return _selectable(
                            item,
                            MediaItemRow(
                              item: item,
                              sourceName: entry?.descriptor.name ?? '',
                              onLongPress: () => _longPressItem(
                                item,
                                local: source is LocalMangaSource,
                              ),
                              onTap: () => _openItem(item),
                            ),
                          );
                        },
                      )
                    else
                      SliverPadding(
                        padding: const EdgeInsets.all(12),
                        sliver: SliverLayoutBuilder(
                          builder: (context, constraints) {
                            final scale =
                                MediaQuery.textScalerOf(context).scale(14) / 14;
                            final width = constraints.crossAxisExtent;
                            final columns = width < 600
                                ? (width < 280 || scale > 1.8 ? 1 : 2)
                                : ((width + 12) /
                                          (160 * scale.clamp(1.0, 1.6) + 12))
                                      .floor()
                                      .clamp(2, 8);
                            final cardWidth =
                                (width - 12 * (columns - 1)) / columns;
                            return SliverGrid(
                              delegate: SliverChildBuilderDelegate((
                                context,
                                index,
                              ) {
                                final raw = _items[index];
                                final item = raw.withMangaMetadata(
                                  ref
                                          .watch(
                                            mangaItemMetadataProvider((
                                              raw.sourceId,
                                              raw.remoteId,
                                            )),
                                          )
                                          .asData
                                          ?.value ??
                                      raw.localMangaMetadata,
                                );
                                return _selectable(
                                  item,
                                  MangaSourceCard(
                                    key: ValueKey((
                                      item.sourceId,
                                      item.remoteId,
                                    )),
                                    item: item,
                                    layout: _layout,
                                    onTap: () => _openItem(item),
                                    onLongPress: () => _longPressItem(
                                      item,
                                      local: source is LocalMangaSource,
                                    ),
                                  ),
                                );
                              }, childCount: _items.length),
                              gridDelegate:
                                  SliverGridDelegateWithFixedCrossAxisCount(
                                    crossAxisCount: columns,
                                    crossAxisSpacing: 12,
                                    mainAxisSpacing: 12,
                                    mainAxisExtent:
                                        cardWidth * 1.5 +
                                        (_layout == MangaSourceLayout.compact
                                            ? 0
                                            : MediaQuery.textScalerOf(context)
                                                          .scale(13) *
                                                      2.8 +
                                                  8),
                                  ),
                            );
                          },
                        ),
                      ),
                    if (_error == null)
                      SliverToBoxAdapter(
                        child: PageTail(
                          loading:
                              ((_busy && !_pullRefreshing) || _sessionBusy) &&
                              _items.isNotEmpty,
                          ended: !_more && _items.isNotEmpty,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
          ],
        ),
      ),
      bottomNavigationBar: _selecting ? _selectionToolbar(localSource) : null,
    );
  }
}
