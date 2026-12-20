import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/router/app_router.dart';
import '../../core/widgets/page_scaffold.dart';
import '../library/data/library_providers.dart';
import '../player/episode_selector.dart';
import '../player/player_page.dart';
import 'local_video_library.dart';

class LocalVideoPage extends ConsumerStatefulWidget {
  const LocalVideoPage({super.key});

  @override
  ConsumerState<LocalVideoPage> createState() => _LocalVideoPageState();
}

class _LocalVideoPageState extends ConsumerState<LocalVideoPage> {
  List<LocalVideoWork> _works = const [];
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    unawaited(_load((library) => library.scan()));
  }

  Future<void> _load(
    Future<List<LocalVideoWork>?> Function(LocalVideoLibrary) operation,
  ) async {
    if (_busy) return;
    final library = ref.read(localVideoLibraryProvider);
    setState(() => _busy = true);
    try {
      final works = await operation(library);
      if (!mounted || works == null) return;
      setState(() {
        _works = works;
        _error = null;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _works = const [];
        _error = switch (error) {
          FormatException(:final message) => message,
          PlatformException(:final code) when code == 'picker_failed' =>
            '无法打开文件夹选择器',
          _ => '无法读取目录，请重新选择',
        };
      });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _open(LocalVideoWork work) async {
    final route = ModalRoute.of(context);
    final last = await ref
        .read(libraryRepositoryProvider)
        .lastReadOf(work.item.sourceId, work.item.remoteId);
    if (!mounted || route?.isCurrent == false) return;
    final lastIndex = last == null
        ? -1
        : work.chapters.indexWhere(
            (chapter) => chapter.remoteId == last.chapterRemoteId,
          );
    final index = work.chapters.length == 1
        ? 0
        : await showModalBottomSheet<int>(
            context: context,
            builder: (context) => SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: EpisodeSelector(
                  chapters: work.chapters,
                  currentIndex: lastIndex < 0 ? null : lastIndex,
                  onSelected: (index) => Navigator.pop(context, index),
                ),
              ),
            ),
          );
    if (!mounted || index == null) return;
    await openLocalVideo(context, ref, work, index);
  }

  @override
  Widget build(BuildContext context) {
    final library = ref.watch(localVideoLibraryProvider);
    final name = library.visibleDirectoryName;
    return PageScaffold(
      title: '本地番剧',
      actions: [
        IconButton(
          tooltip: '选择文件夹',
          icon: const Icon(Icons.create_new_folder_outlined),
          onPressed: _busy
              ? null
              : () => _load((library) => library.selectDirectory()),
        ),
        if (library.directoryName != null)
          IconButton(
            tooltip: '移除文件夹',
            icon: const Icon(Icons.folder_off_outlined),
            onPressed: _busy
                ? null
                : () => _load((library) async {
                    await library.removeDirectory();
                    return library.scan();
                  }),
          ),
      ],
      child: Column(
        children: [
          if (_busy) const LinearProgressIndicator(),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () => _load((library) => library.scan()),
              child: ListView.builder(
                physics: const AlwaysScrollableScrollPhysics(),
                itemCount: _works.length + 1,
                itemBuilder: (context, index) {
                  if (index == 0) {
                    final text = _error ?? name ?? (_busy ? null : '未选择文件夹');
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (text != null)
                          ListTile(
                            leading: const Icon(Icons.folder_outlined),
                            title: Text(text),
                          ),
                        if (_works.isEmpty &&
                            !_busy &&
                            _error == null &&
                            name != null)
                          const ListTile(title: Text('没有可播放的视频')),
                      ],
                    );
                  }
                  final work = _works[index - 1];
                  return ListTile(
                    leading: const Icon(Icons.video_library_outlined),
                    title: Text(work.item.title),
                    subtitle: Text('${work.chapters.length} 集'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: _busy ? null : () => _open(work),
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

Future<void> openLocalVideo(
  BuildContext context,
  WidgetRef ref,
  LocalVideoWork work,
  int index,
) async {
  final route = ModalRoute.of(context);
  try {
    await ref.read(libraryRepositoryProvider).cacheItem(work.item);
  } catch (_) {
    if (context.mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('无法保存观看记录，请检查可用空间')));
    }
    return;
  }
  if (!context.mounted || route?.isCurrent == false) return;
  await context.push<void>(
    AppRoutes.player,
    extra: PlayerArgs(
      item: work.item,
      chapters: work.chapters,
      initialIndex: index,
      offlineOnly: true,
    ),
  );
}
