import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../core/db/database_provider.dart';
import '../../core/models/media_item.dart';
import '../../core/models/media_type.dart';
import '../../core/source/source_providers.dart';
import '../../core/storage/preferences.dart';
import '../../core/widgets/page_scaffold.dart';
import '../detail/detail_page.dart';
import '../downloads/data/download_repository.dart';
import '../library/data/library_providers.dart';
import 'local_comic_importer.dart';
import 'local_comic_open.dart';
import 'local_manga_source.dart';

/// Local comic workspace: linked original files are read in place and legacy
/// copies (from the old import flow) remain visible and removable.
class LocalComicLibraryPage extends ConsumerStatefulWidget {
  const LocalComicLibraryPage({super.key});
  @override
  ConsumerState<LocalComicLibraryPage> createState() =>
      _LocalComicLibraryPageState();
}

class _LocalComicLibraryPageState extends ConsumerState<LocalComicLibraryPage>
    with WidgetsBindingObserver {
  Map<String, String> _linked = const <String, String>{};
  final _selectedLinked = <String>{};
  bool _busy = false, _linkedSelecting = false, _unlinking = false;
  String? _notice;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _linked = _readLinked();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) _refreshLinked();
  }

  Map<String, String> _readLinked() {
    try {
      return activeLocalMangaSource(ref).linkedFiles;
    } catch (_) {
      return const <String, String>{};
    }
  }

  void _refreshLinked() {
    if (!mounted) return;
    setState(() {
      _linked = _readLinked();
      _selectedLinked.removeWhere((id) => !_linked.containsKey(id));
      if (_selectedLinked.isEmpty) _linkedSelecting = false;
    });
  }

  void _toggleLinked(String remoteId) {
    setState(() {
      _linkedSelecting = true;
      if (!_selectedLinked.remove(remoteId)) _selectedLinked.add(remoteId);
      if (_selectedLinked.isEmpty) _linkedSelecting = false;
    });
  }

  void _selectAllLinked() {
    setState(() {
      if (_linkedSelecting && _selectedLinked.length == _linked.length) {
        _linkedSelecting = false;
        _selectedLinked.clear();
      } else {
        _linkedSelecting = true;
        _selectedLinked
          ..clear()
          ..addAll(_linked.keys);
      }
    });
  }

  Future<void> _unlinkSelected() async {
    if (_busy || _unlinking) return;
    final ids = [
      for (final id in _selectedLinked)
        if (_linked.containsKey(id)) id,
    ];
    if (ids.isEmpty) {
      setState(() {
        _linkedSelecting = false;
        _selectedLinked.clear();
      });
      return;
    }
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: Text('取消关联 ${ids.length} 个文件？'),
        content: const Text('将从本地来源移除选中的文件关联；原始文件和其他作品保留。'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog, false),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialog, true),
            child: const Text('确认取消关联'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _unlinking = true);
    try {
      await activeLocalMangaSource(ref).unlinkFiles(ids);
      if (!mounted) return;
      setState(() {
        _linked = _readLinked();
        _linkedSelecting = false;
        _selectedLinked.clear();
        _notice = '已取消关联 ${ids.length} 个文件；原始文件未删除。';
      });
    } catch (error) {
      if (mounted) setState(() => _notice = '$error');
    } finally {
      if (mounted) setState(() => _unlinking = false);
    }
  }

  Future<LocalComicImporter> _importer() async {
    final documents = await getApplicationDocumentsDirectory();
    final custom = ref
        .read(preferencesProvider)
        .get<String>('downloads.storageRootPath');
    final base = custom != null && custom.isNotEmpty ? custom : documents.path;
    return LocalComicImporter(
      database: ref.read(databaseProvider),
      downloadRoot: Directory(p.join(base, 'downloads')),
      additionalDownloadRoots: [
        if (base != documents.path)
          Directory(p.join(documents.path, 'downloads')),
      ],
    );
  }

  Future<void> _pickFiles() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _notice = null;
    });
    List<MediaItem> linked;
    try {
      linked = await pickAndLinkLocalComicFiles(ref);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _notice = '$error';
      });
      return;
    }
    if (!mounted) return;
    setState(() {
      _busy = false;
      _linked = _readLinked();
      if (linked.isNotEmpty) {
        _notice = '已关联 ${linked.length} 个本地文件；原件保留。';
      }
    });
    if (linked.isEmpty) return;
    if (linked.length == 1) {
      try {
        await openLocalMangaReader(context, ref, linked.single);
      } catch (error) {
        if (mounted) setState(() => _notice = '$error');
      }
    }
    if (mounted) _refreshLinked();
  }

  Future<void> _openLinked(String remoteId, String title) async {
    if (_busy) return;
    final item = MediaItem(
      sourceId: localMangaSourceId,
      remoteId: remoteId,
      type: MediaType.manga,
      title: title,
    );
    try {
      await openLocalMangaReader(context, ref, item);
    } catch (error) {
      if (mounted) setState(() => _notice = '$error');
    }
  }

  Future<void> _unlink(String remoteId, String title) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: const Text('取消关联此文件？'),
        content: Text('将从本地来源移除「$title」的关联；原始文件和其他作品保留。'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog, false),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialog, true),
            child: const Text('确认取消关联'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _busy = true);
    try {
      await activeLocalMangaSource(ref).unlinkFile(remoteId);
      if (mounted) {
        setState(() {
          _linked = _readLinked();
          _notice = '已取消关联；原始文件未删除。';
        });
      }
    } catch (error) {
      if (mounted) setState(() => _notice = '$error');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _remove(MediaItem item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: const Text('移除此本地导入？'),
        content: Text(
          '删除「${item.title}」的导入图片、目录、收藏及历史。\n身份：${item.remoteId}\n\n原始文件与其他作品保留。此操作不可撤销。',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog, false),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialog, true),
            child: const Text('确认移除此导入'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _busy = true);
    try {
      await (await _importer()).remove(item.remoteId);
      if (mounted) setState(() => _notice = '已移除此导入；原始文件未删除。');
    } catch (error) {
      if (mounted) {
        setState(() => _notice = '$error');
      }
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final database = ref.watch(databaseProvider);
    final library = ref.watch(libraryRepositoryProvider);
    return Scaffold(
      appBar: AppBar(
        leading: _linkedSelecting
            ? IconButton(
                tooltip: '退出多选',
                onPressed: () => setState(() {
                  _linkedSelecting = false;
                  _selectedLinked.clear();
                }),
                icon: const Icon(Icons.close),
              )
            : null,
        title: Text(
          _linkedSelecting ? '已选 ${_selectedLinked.length} 个文件' : '本地漫画文件库',
        ),
        actions: [
          if (_linkedSelecting)
            TextButton(
              onPressed: _selectAllLinked,
              child: Text(
                _selectedLinked.length == _linked.length ? '取消全选' : '全选',
              ),
            ),
        ],
      ),
      bottomNavigationBar: _linkedSelecting
          ? SafeArea(
              top: false,
              child: Material(
                color: Theme.of(context).colorScheme.surfaceContainer,
                child: Row(
                  children: [
                    TextButton.icon(
                      onPressed: _busy || _unlinking ? null : _unlinkSelected,
                      icon: const Icon(Icons.link_off_outlined),
                      label: const Text('取消关联'),
                    ),
                  ],
                ),
              ),
            )
          : null,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _busy ? null : _pickFiles,
        icon: const Icon(Icons.file_open_outlined),
        label: const Text('打开漫画文件'),
      ),
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            if (_busy)
              const SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: 16),
                  child: Column(
                    children: [
                      LinearProgressIndicator(),
                      SizedBox(height: 6),
                      Text('正在处理本地漫画'),
                    ],
                  ),
                ),
              ),
            if (_notice != null)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(_notice!),
                ),
              ),
            if (_linked.isNotEmpty) ...[
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                  child: Text(
                    '已关联文件 · ${_linked.length}',
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                ),
              ),
              SliverList.builder(
                itemCount: _linked.length,
                itemBuilder: (context, index) {
                  final entry = _linked.entries.elementAt(index);
                  final selected = _selectedLinked.contains(entry.key);
                  return GestureDetector(
                    onSecondaryTap: _busy
                        ? null
                        : () => _toggleLinked(entry.key),
                    child: ListTile(
                      leading: Icon(
                        !_linkedSelecting
                            ? Icons.link_outlined
                            : selected
                            ? Icons.check_circle
                            : Icons.radio_button_unchecked,
                      ),
                      title: Text(
                        entry.value,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      onTap: _busy
                          ? null
                          : () => _linkedSelecting
                                ? _toggleLinked(entry.key)
                                : _openLinked(entry.key, entry.value),
                      onLongPress: _busy
                          ? null
                          : () => _toggleLinked(entry.key),
                      trailing: _linkedSelecting
                          ? null
                          : IconButton(
                              tooltip: '取消关联',
                              icon: const Icon(Icons.link_off_outlined),
                              onPressed: _busy
                                  ? null
                                  : () => _unlink(entry.key, entry.value),
                            ),
                    ),
                  );
                },
              ),
            ],
            StreamBuilder(
              // Shelf removal does not remove an import or its private files.
              stream:
                  (database.select(database.mediaItems)..where(
                        (table) => table.sourceId.equals(localComicSourceId),
                      ))
                      .watch()
                      .asyncMap(
                        (rows) async => [
                          for (final row in rows)
                            if (await library.itemByKey(
                                  row.sourceId,
                                  row.remoteId,
                                )
                                case final MediaItem item)
                              item,
                        ],
                      ),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return SliverFillRemaining(
                    hasScrollBody: false,
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 96),
                      child: EmptyStateView(
                        icon: Icons.error_outline,
                        title: '无法读取本地漫画',
                        message: '${snapshot.error}',
                      ),
                    ),
                  );
                }
                if (!snapshot.hasData) {
                  return const SliverToBoxAdapter(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: Center(child: CircularProgressIndicator()),
                    ),
                  );
                }
                final items = snapshot.data!;
                if (items.isEmpty) {
                  if (_linked.isNotEmpty) {
                    return const SliverToBoxAdapter(
                      child: SizedBox(height: 96),
                    );
                  }
                  return const SliverFillRemaining(
                    hasScrollBody: false,
                    child: Padding(
                      padding: EdgeInsets.only(bottom: 96),
                      child: EmptyStateView(
                        icon: Icons.menu_book_outlined,
                        title: '尚未打开本地漫画',
                      ),
                    ),
                  );
                }
                return SliverMainAxisGroup(
                  slivers: [
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                        child: Text(
                          '旧版导入副本 · ${items.length}',
                          style: Theme.of(context).textTheme.titleSmall,
                        ),
                      ),
                    ),
                    SliverPadding(
                      padding: const EdgeInsets.only(bottom: 96),
                      sliver: SliverList.builder(
                        itemCount: items.length,
                        itemBuilder: (context, index) {
                          final item = items[index];
                          return ListTile(
                            leading: const Icon(Icons.offline_pin_outlined),
                            title: Text(
                              item.title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                            subtitle: FutureBuilder(
                              future: DownloadRepository(
                                ref.read(databaseProvider),
                              ).listForItem(localComicSourceId, item.remoteId),
                              builder: (context, rows) {
                                final entries = rows.data;
                                final done =
                                    entries
                                        ?.where((row) => row.status == 'done')
                                        .length ??
                                    0;
                                return Text(
                                  entries == null
                                      ? '本地漫画 · 离线'
                                      : done == entries.length && done > 0
                                      ? '本地漫画 · 离线 · $done章'
                                      : '本地漫画 · 仅目录 / 图片缺失；恢复包含媒体的备份',
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                );
                              },
                            ),
                            onTap: _busy
                                ? null
                                : () => Navigator.of(context).push(
                                    MaterialPageRoute<void>(
                                      builder: (_) => DetailPage(item: item),
                                    ),
                                  ),
                            trailing: IconButton(
                              tooltip: '移除此本地导入',
                              icon: const Icon(Icons.delete_outline),
                              onPressed: _busy ? null : () => _remove(item),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
