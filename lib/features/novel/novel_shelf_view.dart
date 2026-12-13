import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/db/database_provider.dart';
import '../../core/models/media_item.dart';
import '../../core/models/media_type.dart';
import '../../core/models/source_descriptor.dart';
import '../../core/models/source_exception.dart';
import '../../core/router/app_router.dart';
import '../../core/source/source_api.dart';
import '../../core/source/source_providers.dart';
import '../../core/source/source_registry.dart';
import '../../core/storage/preferences.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/page_scaffold.dart';
import '../library/data/library_providers.dart';
import '../library/data/library_repository.dart';
import '../sources/source_account_entries.dart';
import '../sources/sources_page.dart';
import 'data/lk/lk_source.dart';
import 'lk/lk_account_page.dart';
import 'lns/lns_account_page.dart';
import 'local/local_novel_library.dart';
import 'local/local_novel_ui.dart';
import 'novel_book_card.dart';
import 'novel_book_list.dart';
import 'reader/chapter_font.dart';

enum _NovelShelfFilter { all, downloaded, local }

class _LocalNovel {
  const _LocalNovel(this.item, {this.canReadOffline = false});
  final MediaItem item;
  final bool canReadOffline;
}

/// Local shelf inspection never watches the executable source registry. Chapter
/// bodies and portable fonts, not a completed task flag, establish availability.
final _localNovelsProvider = StreamProvider<List<_LocalNovel>>((ref) {
  final db = ref.watch(databaseProvider);
  final repository = ref.watch(libraryRepositoryProvider);
  return db
      .customSelect(
        '''
    SELECT m.source_id, m.remote_id FROM media_items m
    WHERE m.type = 'novel' AND (
      EXISTS (SELECT 1 FROM library_entries l
        WHERE l.source_id = m.source_id AND l.remote_id = m.remote_id)
      OR EXISTS (SELECT 1 FROM chapters c
        WHERE c.item_source_id = m.source_id AND c.item_remote_id = m.remote_id
        AND c.content_json IS NOT NULL)
    )
  ''',
        readsFrom: {db.mediaItems, db.libraryEntries, db.chapters},
      )
      .watch()
      .asyncMap((rows) async {
        final result = <_LocalNovel>[];
        final fonts = <String, bool>{};
        for (final row in rows) {
          final sourceId = row.read<String>('source_id');
          final remoteId = row.read<String>('remote_id');
          final item = await repository.itemByKey(sourceId, remoteId);
          if (item == null || item.type != MediaType.novel) continue;
          if (sourceId == localNovelSourceId) {
            if (LocalNovelLibrary.formatOf(item) != null) {
              result.add(_LocalNovel(item));
            }
            continue;
          }
          final chapters = await repository.loadChapters(sourceId, remoteId);
          var canReadOffline = false;
          for (final chapter in chapters) {
            final body = chapter.content;
            if (chapter.locked ||
                body == null ||
                ((body.html?.trim().isEmpty ?? true) &&
                    (body.text?.trim().isEmpty ?? true))) {
              continue;
            }
            if (body.fontFamily?.isNotEmpty == true) {
              final data = body.fontData;
              if (data == null ||
                  !fonts.putIfAbsent(data, () {
                    try {
                      ChapterFont.decode(data);
                      return true;
                    } catch (_) {
                      return false;
                    }
                  })) {
                continue;
              }
            }
            canReadOffline = true;
            break;
          }
          result.add(_LocalNovel(item, canReadOffline: canReadOffline));
        }
        return result;
      });
});

class NovelShelfView extends ConsumerStatefulWidget {
  const NovelShelfView({super.key, this.active = true, this.onImportLocal});

  final bool active;
  final VoidCallback? onImportLocal;

  @override
  ConsumerState<NovelShelfView> createState() => _NovelShelfViewState();
}

class _NovelShelfViewState extends ConsumerState<NovelShelfView> {
  late _NovelShelfFilter _filter;
  bool get _downloaded => _filter == _NovelShelfFilter.downloaded;
  bool get _showRemote => _filter == _NovelShelfFilter.all;
  bool _refreshing = false;
  Set<String>? _selectedLocal;
  bool _removingLocal = false;

  void _toggleLocalBook(String id) {
    if (_removingLocal) return;
    setState(() {
      final selected = _selectedLocal ??= <String>{};
      if (!selected.add(id)) selected.remove(id);
    });
  }

  Future<void> _removeLocalBooks(List<MediaItem> items) async {
    if (_removingLocal) return;
    setState(() => _removingLocal = true);
    try {
      final failed = await removeLocalNovelCopies(context, ref, items);
      if (mounted && failed != null) {
        setState(() => _selectedLocal = failed.isEmpty ? null : failed);
      }
    } finally {
      if (mounted) setState(() => _removingLocal = false);
    }
  }

  int _refreshGeneration = 0;
  bool _registryChanged = false;
  bool _remoteRegistryFailed = false;
  final _remoteSummary = <String, String>{};
  final _remoteAccountRoutes = <String, String>{};
  // Membership is an authenticated session snapshot, not a local favourite.
  final _remoteShelves = <String, List<MediaItem>>{};
  final _remoteProviders = <String, RemoteShelfProvider>{};
  final _remoteStale = <String>{};
  final _remoteEpochs = <String, int>{};

  void _clearRemote(String sourceId) {
    _remoteShelves.remove(sourceId);
    _remoteProviders.remove(sourceId);
    _remoteStale.remove(sourceId);
    _remoteEpochs[sourceId] = (_remoteEpochs[sourceId] ?? 0) + 1;
  }

  void _observeRemoteAccounts(
    AsyncValue<SourceRegistrySnapshot>? previous,
    AsyncValue<SourceRegistrySnapshot> next,
  ) {
    if (!mounted) return;
    // Login/logout invalidates the registry, even when an adapter is reused.
    // Never retain an authenticated collection across that transition.
    if (next.isLoading && previous?.asData != null) {
      _registryChanged = true;
      setState(() {
        for (final id in _remoteProviders.keys.toList()) {
          _clearRemote(id);
        }
        _remoteSummary.clear();
        _remoteAccountRoutes.clear();
        _refreshGeneration++;
        _refreshing = false;
      });
      return;
    }
    final snapshot = next.asData?.value;
    if (snapshot == null) return;
    final revoked = _remoteProviders.keys.where((id) {
      final source = snapshot.enabledEntries
          .where((entry) => entry.descriptor.id == id)
          .firstOrNull
          ?.source;
      return !identical(source, _remoteProviders[id]) ||
          source is! RemoteShelfProvider ||
          !source.isLoggedIn;
    }).toList();
    if (revoked.isNotEmpty) {
      setState(() {
        for (final id in revoked) {
          _clearRemote(id);
        }
      });
    }
    final needsRefresh = _registryChanged || revoked.isNotEmpty;
    _registryChanged = false;
    if (needsRefresh && widget.active && _showRemote) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && widget.active && _showRemote) {
          unawaited(_refreshRemote());
        }
      });
    }
  }

  @override
  void initState() {
    super.initState();
    final prefs = ref.read(preferencesProvider);
    _filter =
        _NovelShelfFilter.values.asNameMap()[prefs.get<String>(
          'novel.shelf.filter',
        )] ??
        (prefs.get<bool>('novel.shelf.downloaded') == true
            ? _NovelShelfFilter.downloaded
            : _NovelShelfFilter.all);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && widget.active && _showRemote) {
        unawaited(_refreshRemote());
      }
    });
  }

  @override
  void didUpdateWidget(covariant NovelShelfView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.active && !oldWidget.active && _showRemote) {
      unawaited(_refreshRemote());
    }
  }

  Future<void> _refresh() async {
    if (!mounted) return;
    ref.invalidate(_localNovelsProvider);
    await Future.wait([
      ref.read(_localNovelsProvider.future),
      if (_showRemote) _refreshRemote(),
    ]);
  }

  Future<void> _openAccount(String route) async {
    await openWorkspaceConfig(
      context,
      route: route,
      fallback: (_) => route == AppRoutes.lkAccount
          ? const LkAccountPage()
          : route == AppRoutes.lnsAccount
          ? const LnsAccountPage()
          : const SourcesPage(initialType: MediaType.novel),
    );
    if (mounted) await _refreshRemote();
  }

  Widget? _remoteAccountAction(String source) {
    final route = _remoteAccountRoutes[source];
    if (route == null) return null;
    return TextButton(
      onPressed: () => _openAccount(route),
      child: Text(
        route.startsWith(AppRoutes.sources) ? '小说来源与账号' : '$source账号',
      ),
    );
  }

  Future<void> _refreshRemote() async {
    if (!mounted || _refreshing) return;
    final refreshGeneration = ++_refreshGeneration;
    setState(() {
      _refreshing = true;
      _remoteRegistryFailed = false;
      _remoteSummary.clear();
      _remoteAccountRoutes.clear();
    });
    try {
      final snapshot = await ref.read(sourcesProvider.future);
      if (!mounted || _refreshGeneration != refreshGeneration) return;
      final entries = snapshot
          .enabledWith(SourceCapability.remoteShelf)
          .where(
            (entry) =>
                entry.descriptor.type == MediaType.novel &&
                entry.source is RemoteShelfProvider,
          )
          .toList();
      if (entries.isEmpty) {
        setState(() {
          _remoteSummary['小说来源'] = '没有已启用的站点书架来源';
          _remoteAccountRoutes['小说来源'] = '${AppRoutes.sources}?type=novel';
        });
      }
      await Future.wait(
        entries.map((entry) async {
          final provider = entry.source as RemoteShelfProvider;
          final sourceId = entry.descriptor.id;
          final name = entry.descriptor.name;
          if (!provider.isLoggedIn) {
            if (mounted) {
              setState(() {
                _clearRemote(sourceId);
                _remoteSummary[name] = '未登录，登录后显示本站收藏';
                _remoteAccountRoutes[name] = accountRouteFor(sourceId);
              });
            }
            return;
          }
          setState(() => _remoteProviders[sourceId] = provider);
          final epoch = _remoteEpochs[sourceId] ?? 0;
          bool currentSession() =>
              mounted &&
              (_remoteEpochs[sourceId] ?? 0) == epoch &&
              identical(_remoteProviders[sourceId], provider) &&
              _refreshGeneration == refreshGeneration;
          bool current() => currentSession() && provider.isLoggedIn;
          final repository = ref.read(libraryRepositoryProvider);
          final warnings = <String>[];
          int? shelfCount;
          var directoryCount = 0;
          var authenticationFailed = false;
          try {
            final books = await provider.remoteShelf();
            if (!current()) return;
            final cached = <MediaItem>[];
            final ids = <String>{};
            String? keep(String? incoming, String? local) =>
                incoming?.trim().isNotEmpty == true ? incoming : local;
            for (final book in books) {
              if (!current()) return;
              if (book.sourceId != sourceId ||
                  book.type != MediaType.novel ||
                  !ids.add(book.remoteId)) {
                continue;
              }
              MediaItem? existing;
              try {
                existing = await repository.itemByKey(sourceId, book.remoteId);
              } catch (error) {
                warnings.add('${book.title}本地资料读取失败：${_describe(error)}');
              }
              if (!current()) return;
              final item = MediaItem(
                sourceId: sourceId,
                remoteId: book.remoteId,
                type: MediaType.novel,
                title: book.title.trim().isEmpty
                    ? existing?.title ?? book.title
                    : book.title,
                url: keep(book.url, existing?.url),
                coverUrl: keep(book.coverUrl, existing?.coverUrl),
                author: keep(book.author, existing?.author),
                description: keep(book.description, existing?.description),
                tags: book.tags.isEmpty
                    ? existing?.tags ?? const []
                    : book.tags,
                status: keep(book.status, existing?.status),
                rating: book.rating ?? existing?.rating,
              );
              // Cache public book metadata only. Refresh never grants consent to
              // create a local favourite or write to the remote collection.
              try {
                await repository.cacheItem(item);
              } catch (error) {
                warnings.add('${book.title}资料缓存失败：${_describe(error)}');
              }
              cached.add(item);
            }
            if (!current()) return;
            shelfCount = cached.length;
            setState(() {
              _remoteShelves[sourceId] = cached;
              _remoteStale.remove(sourceId);
            });
          } catch (error) {
            authenticationFailed =
                error is SourceException && error.type == SourceErrorType.auth;
            warnings.add(
              '站点收藏失败：${_describe(error)}'
              '${!authenticationFailed && _remoteShelves.containsKey(sourceId) ? '（保留上次成功结果）' : ''}',
            );
            if (currentSession()) {
              setState(() {
                if (authenticationFailed) {
                  _remoteShelves.remove(sourceId);
                  _remoteSummary[name] = warnings.join('；');
                  _remoteAccountRoutes[name] = accountRouteFor(sourceId);
                } else {
                  _remoteStale.add(sourceId);
                }
              });
            }
          }
          if (!current()) return;
          var authoritativeUnread = sourceId == LkSource.id;
          if (!authenticationFailed) {
            try {
              final counts = await provider.remoteUnreadCounts();
              if (!current()) return;
              authoritativeUnread = authoritativeUnread || counts.isNotEmpty;
              await repository.applyRemoteUnreadCounts(
                sourceId: sourceId,
                counts: counts,
              );
            } catch (error) {
              warnings.add('站点未读失败：${_describe(error)}（保留原值）');
              authenticationFailed =
                  error is SourceException &&
                  error.type == SourceErrorType.auth;
              if (authenticationFailed && currentSession()) {
                setState(() {
                  _remoteSummary[name] = warnings.join('；');
                  _remoteAccountRoutes[name] = accountRouteFor(sourceId);
                  if (!provider.isLoggedIn) {
                    _remoteShelves.remove(sourceId);
                  }
                });
              }
            }
          }
          // LNS and other non-authoritative sources use the existing local
          // directory baseline. Refresh each local favourite independently.
          if (!authoritativeUnread &&
              !authenticationFailed &&
              provider is DetailProvider) {
            try {
              final local = await repository.listLibrary(
                type: MediaType.novel,
                revealHidden: true,
              );
              for (final view in local.where(
                (view) => view.item.sourceId == sourceId,
              )) {
                if (!current()) return;
                try {
                  final fresh = await (provider as DetailProvider).chapters(
                    view.item.sourceSnapshot,
                  );
                  if (!current()) return;
                  if (fresh.isEmpty) throw StateError('站点返回空目录，保留本地目录');
                  final existing = await repository.loadChapters(
                    sourceId,
                    view.item.remoteId,
                  );
                  if (!current()) return;
                  final freshIds = fresh
                      .map((chapter) => chapter.remoteId)
                      .toSet();
                  // Keep already downloaded historical chapters if the station
                  // removes them; saveChapters preserves bodies for retained IDs.
                  final retained = existing.where(
                    (chapter) =>
                        chapter.content != null &&
                        !freshIds.contains(chapter.remoteId),
                  );
                  await repository.saveChapters(
                    itemSourceId: sourceId,
                    itemRemoteId: view.item.remoteId,
                    chapters: [...fresh, ...retained],
                  );
                  directoryCount++;
                } catch (error) {
                  warnings.add(
                    '${view.item.title}目录失败：${_describe(error)}（保留本地）',
                  );
                }
              }
            } catch (error) {
              warnings.add('本地目录刷新失败：${_describe(error)}（保留本地）');
            }
          }
          if (!current()) return;
          setState(() {
            if (authenticationFailed) {
              _remoteAccountRoutes[name] = accountRouteFor(sourceId);
            } else {
              _remoteAccountRoutes.remove(name);
            }
            _remoteSummary[name] = [
              if (shelfCount != null) '站点收藏 $shelfCount 本',
              if (!authoritativeUnread &&
                  !authenticationFailed &&
                  provider is DetailProvider)
                '已刷新 $directoryCount 本本机收藏的目录基线',
              ...warnings,
            ].join('；');
          });
        }),
      );
    } catch (error) {
      if (mounted && _refreshGeneration == refreshGeneration) {
        setState(() {
          _remoteRegistryFailed = true;
          _remoteSummary['小说来源'] = '无法刷新：${_describe(error)}；本地书架仍可使用';
        });
      }
    } finally {
      if (mounted && _refreshGeneration == refreshGeneration) {
        setState(() => _refreshing = false);
      }
    }
  }

  String _describe(Object error) => error is SourceException
      ? error.userMessage
      : SourceException.sanitizeMessage('$error');

  Future<void> _markRead(
    List<_LocalNovel> books,
    Map<(String, String), LibraryItemView> entries,
  ) async {
    final keys = <(String, String)>{
      for (final book in books)
        if ((entries[(book.item.sourceId, book.item.remoteId)]
                    ?.entry
                    .unreadCount ??
                0) >
            0)
          (book.item.sourceId, book.item.remoteId),
    };
    if (keys.isEmpty) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('当前小说结果标为已读？'),
        content: Text('清除 ${keys.length} 本小说的本地未读数，站点进度保持不变；刷新后可能重新显示站点未读数。'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('确认'),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      await ref
          .read(libraryRepositoryProvider)
          .markEntriesRead(keys, type: MediaType.novel);
    }
  }

  @override
  Widget build(BuildContext context) {
    if ((widget.active && _showRemote) || _remoteProviders.isNotEmpty) {
      ref.listen(sourcesProvider, _observeRemoteAccounts);
    }
    final library = ref.watch(libraryByTypeProvider(MediaType.novel));
    final categoryState = ref.watch(
      libraryCategoriesForTypeProvider(MediaType.novel),
    );
    final local = ref.watch(_localNovelsProvider);
    final labels = ref.watch(librarySourceLabelsProvider);
    final categories = categoryState.asData?.value;
    final raw = library.asData?.value ?? const <LibraryItemView>[];
    final entries = <(String, String), LibraryItemView>{
      for (final view in raw) (view.item.sourceId, view.item.remoteId): view,
    };
    final combined = <(String, String), _LocalNovel>{
      for (final book in local.asData?.value ?? <_LocalNovel>[])
        (book.item.sourceId, book.item.remoteId): book,
    };
    final remoteKeys = <(String, String)>{};
    for (final shelf in _remoteShelves.entries) {
      if (_remoteProviders[shelf.key]?.isLoggedIn != true) continue;
      for (final item in shelf.value) {
        final key = (item.sourceId, item.remoteId);
        remoteKeys.add(key);
        combined.putIfAbsent(key, () => _LocalNovel(item));
      }
    }
    final filtered = combined.values.where((book) {
      final key = (book.item.sourceId, book.item.remoteId);
      final entry = entries[key];
      if (book.item.sourceId == localNovelSourceId) {
        return !_downloaded && entry != null;
      }
      if (_filter == _NovelShelfFilter.local) return false;
      if (_downloaded) {
        return book.canReadOffline &&
            (entry == null || categories?.matches(entry) == true);
      }
      // A cached body or reading history is not consent to collect a book.
      // Remote membership is owned by the current source session, not SQLite.
      return remoteKeys.contains(key) ||
          (entry != null && categories?.matches(entry) == true);
    }).toList();
    final imports = filtered
        .where((book) => book.item.sourceId == localNovelSourceId)
        .toList();
    if (imports.isNotEmpty) {
      final lastRead = ref
          .watch(libraryLastReadProvider(MediaType.novel))
          .asData
          ?.value;
      DateTime sortStamp(_LocalNovel book) {
        final key = (book.item.sourceId, book.item.remoteId);
        return lastRead?[key] ?? entries[key]!.entry.addedAt;
      }

      imports.sort((a, b) => sortStamp(b).compareTo(sortStamp(a)));
      filtered.removeWhere((book) => book.item.sourceId == localNovelSourceId);
      filtered.insertAll(0, imports);
    }
    final selected = _selectedLocal;
    final selection = selected == null
        ? const <MediaItem>[]
        : [
            for (final book in imports)
              if (selected.contains(book.item.remoteId)) book.item,
          ];
    final allSelected =
        imports.isNotEmpty && selection.length == imports.length;
    final error = local.error ?? library.error ?? categoryState.error;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: Wrap(
            spacing: 12,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (selected != null) ...[
                IconButton(
                  tooltip: '退出选择',
                  onPressed: _removingLocal
                      ? null
                      : () => setState(() => _selectedLocal = null),
                  icon: const Icon(Icons.close),
                ),
                Text('已选 ${selection.length}'),
                IconButton(
                  tooltip: allSelected ? '取消全选' : '全选',
                  onPressed: _removingLocal || imports.isEmpty
                      ? null
                      : () => setState(() {
                          _selectedLocal = allSelected
                              ? <String>{}
                              : {
                                  for (final book in imports)
                                    book.item.remoteId,
                                };
                        }),
                  icon: const Icon(Icons.select_all),
                ),
                IconButton(
                  tooltip: '移除所选',
                  onPressed: _removingLocal || selection.isEmpty
                      ? null
                      : () => unawaited(_removeLocalBooks(selection)),
                  icon: const Icon(Icons.delete_outline),
                ),
              ] else ...[
                SegmentedButton<_NovelShelfFilter>(
                  showSelectedIcon: false,
                  segments: const [
                    ButtonSegment(
                      value: _NovelShelfFilter.all,
                      label: Text('全部'),
                    ),
                    ButtonSegment(
                      value: _NovelShelfFilter.downloaded,
                      label: Text('已下载'),
                    ),
                    ButtonSegment(
                      value: _NovelShelfFilter.local,
                      label: Text('本地'),
                    ),
                  ],
                  selected: {_filter},
                  onSelectionChanged: (value) {
                    setState(() => _filter = value.single);
                    unawaited(
                      ref
                          .read(preferencesProvider)
                          .set('novel.shelf.filter', _filter.name),
                    );
                    if (_showRemote) unawaited(_refreshRemote());
                  },
                ),
                if (imports.isNotEmpty)
                  IconButton(
                    tooltip: '选择本地书籍',
                    onPressed: () =>
                        setState(() => _selectedLocal = <String>{}),
                    icon: const Icon(Icons.checklist),
                  ),
                if (_showRemote &&
                    filtered.any(
                      (book) =>
                          book.item.sourceId != localNovelSourceId &&
                          entries.containsKey((
                            book.item.sourceId,
                            book.item.remoteId,
                          )),
                    ))
                  PopupMenuButton<void>(
                    tooltip: '书架操作',
                    itemBuilder: (_) => [
                      PopupMenuItem<void>(
                        onTap: () => unawaited(_markRead(filtered, entries)),
                        child: const Text('本机收藏标为已读'),
                      ),
                    ],
                  ),
              ],
            ],
          ),
        ),
        const Divider(),
        Expanded(
          child: RefreshIndicator(
            onRefresh: _refresh,
            child: NovelBookList(
              storageKey: PageStorageKey('novel-shelf-${_filter.name}'),
              itemCount: filtered.length,
              header: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (_showRemote && _remoteSummary.isNotEmpty)
                    AppCard(
                      padding: EdgeInsets.zero,
                      child: ExpansionTile(
                        key: const PageStorageKey('novel-shelf-site-status'),
                        title: const Text('站点书架'),
                        leading: const Icon(Icons.cloud_outlined),
                        initiallyExpanded: filtered.isEmpty,
                        children: [
                          for (final summary in _remoteSummary.entries)
                            ListTile(
                              dense: true,
                              title: Text(summary.key),
                              subtitle: Text(summary.value),
                              trailing: _remoteAccountAction(summary.key),
                            ),
                        ],
                      ),
                    ),
                  if (error != null)
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        children: [
                          Text('本机收藏 / 下载加载失败：$error'),
                          OutlinedButton(
                            onPressed: () {
                              ref.invalidate(_localNovelsProvider);
                              ref.invalidate(
                                libraryByTypeProvider(MediaType.novel),
                              );
                              ref.invalidate(
                                libraryCategoriesForTypeProvider(
                                  MediaType.novel,
                                ),
                              );
                            },
                            child: const Text('重试'),
                          ),
                        ],
                      ),
                    )
                  else if (filtered.isEmpty &&
                      !_refreshing &&
                      (local.isLoading ||
                          library.isLoading ||
                          categoryState.isLoading))
                    const Padding(
                      padding: EdgeInsets.all(24),
                      child: Center(child: CircularProgressIndicator()),
                    )
                  else if (filtered.isEmpty &&
                      _filter == _NovelShelfFilter.local)
                    Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('还没有本地小说'),
                          const SizedBox(height: 12),
                          FilledButton(
                            onPressed: widget.onImportLocal,
                            child: const Text('导入小说'),
                          ),
                        ],
                      ),
                    )
                  else if (filtered.isEmpty &&
                      !_refreshing &&
                      !local.isLoading &&
                      !library.isLoading &&
                      !categoryState.isLoading &&
                      (_downloaded ||
                          (!_remoteRegistryFailed &&
                              _remoteStale.isEmpty &&
                              _remoteAccountRoutes.isEmpty)))
                    Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _downloaded
                                ? '暂无可离线阅读的小说。下载章节正文与所需字体后显示在这里。'
                                : '书架暂无收藏。登录站点同步收藏，或在作品详情加入本机收藏。',
                          ),
                          if (!_downloaded) ...[
                            const SizedBox(height: 12),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                OutlinedButton(
                                  onPressed: () => _openAccount(
                                    '${AppRoutes.sources}?type=novel',
                                  ),
                                  child: const Text('小说来源与账号'),
                                ),
                                TextButton(
                                  onPressed: () =>
                                      _openAccount(AppRoutes.lkAccount),
                                  child: const Text('轻之国度账号'),
                                ),
                                TextButton(
                                  onPressed: () =>
                                      _openAccount(AppRoutes.lnsAccount),
                                  child: const Text('轻书架账号'),
                                ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                ],
              ),
              itemBuilder: (context, index) {
                final book = filtered[index];
                if (book.item.sourceId == localNovelSourceId) {
                  return LocalNovelBookCard(
                    key: ValueKey(book.item.remoteId),
                    view: entries[(book.item.sourceId, book.item.remoteId)]!,
                    selected: selected?.contains(book.item.remoteId),
                    onSelect: () => _toggleLocalBook(book.item.remoteId),
                  );
                }
                return ExcludeFocus(
                  excluding: selected != null,
                  child: IgnorePointer(
                    ignoring: selected != null,
                    child: NovelBookCard(
                      item: book.item,
                      onReturn: _refresh,
                      sourceLabel:
                          labels[book.item.sourceId] ??
                          switch (book.item.sourceId) {
                            'light-novel-kingdom' => '轻之国度',
                            'light-novel-shelf' => '轻书架',
                            _ => book.item.sourceId,
                          },
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}

/// Reuses the permission-aware detail actions rather than creating another
/// exporter or bypassing the LNS official-download restriction.
class NovelExportChooser extends ConsumerWidget {
  const NovelExportChooser({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final local = ref.watch(_localNovelsProvider);
    final library = ref.watch(libraryByTypeProvider(MediaType.novel));
    final categories = ref.watch(
      libraryCategoriesForTypeProvider(MediaType.novel),
    );
    final entries = {
      for (final view in library.asData?.value ?? <LibraryItemView>[])
        (view.item.sourceId, view.item.remoteId): view,
    };
    final AsyncValue<List<_LocalNovel>> books =
        library.hasError || categories.hasError
        ? AsyncValue.error(
            library.error ?? categories.error!,
            library.asError?.stackTrace ?? categories.asError!.stackTrace,
          )
        : library.isLoading || categories.isLoading
        ? const AsyncValue.loading()
        : local.whenData(
            (items) => items.where((book) {
              final entry = entries[(book.item.sourceId, book.item.remoteId)];
              return categories.asData != null &&
                  library.asData != null &&
                  (entry == null || categories.asData!.value.matches(entry));
            }).toList(),
          );
    return SizedBox(
      height: MediaQuery.sizeOf(context).height * .8,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 16, 12, 8),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    '选择小说 · 导出',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                IconButton(
                  tooltip: '关闭',
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 24, vertical: 8),
            child: Text(
              '在详情选择章节缓存，或通过导出菜单导出 EPUB / TXT；'
              '仅可导出有权限的正文，轻书架官方整书下载仍受站点权限限制。',
            ),
          ),
          Expanded(
            child: books.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, _) => EmptyStateView(
                icon: Icons.error_outline,
                title: '本地小说加载失败',
                message: '$error',
                action: OutlinedButton(
                  onPressed: () => ref.invalidate(_localNovelsProvider),
                  child: const Text('重试'),
                ),
              ),
              data: (items) => items.isEmpty
                  ? const EmptyStateView(
                      icon: Icons.menu_book_outlined,
                      title: '还没有本地小说',
                      message: '先从小说发现或搜索打开作品、收藏或阅读，再在作品详情缓存章节或导出。',
                    )
                  : ListView.builder(
                      itemCount: items.length,
                      itemBuilder: (context, index) {
                        final item = items[index].item;
                        return ListTile(
                          title: Text(item.title),
                          subtitle: Text(
                            [
                              if (item.author != null) item.author!,
                              ref.watch(
                                    librarySourceLabelsProvider,
                                  )[item.sourceId] ??
                                  item.sourceId,
                            ].join(' · '),
                          ),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () {
                            final router = GoRouter.of(context);
                            Navigator.pop(context);
                            router.push(AppRoutes.detailFor(item), extra: item);
                          },
                        );
                      },
                    ),
            ),
          ),
        ],
      ),
    );
  }
}
