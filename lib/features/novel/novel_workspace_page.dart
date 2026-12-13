import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/models/media_type.dart';
import '../../core/router/app_router.dart';
import '../../core/storage/preferences.dart';
import '../../core/widgets/page_scaffold.dart';
import 'local/local_novel_picker.dart';
import 'local/local_novel_ui.dart';
import 'novel_discovery_view.dart';
import 'novel_shelf_view.dart';

/// Novel discovery and authenticated collections retain independent positions.
class NovelWorkspacePage extends ConsumerStatefulWidget {
  const NovelWorkspacePage({super.key});

  @override
  ConsumerState<NovelWorkspacePage> createState() => _NovelWorkspacePageState();
}

class _NovelWorkspacePageState extends ConsumerState<NovelWorkspacePage> {
  int _tab = 0;
  bool _openedShelf = false;
  bool _importing = false;
  bool _importCancelled = false;
  bool _dropEnabled = false;
  bool _branchActive = false;
  GoRouter? _router;
  StreamSubscription<List<PickedLocalNovel>>? _drops;

  @override
  void initState() {
    super.initState();
    _tab = (ref.read(preferencesProvider).get<int>('novel.workspace.tab') ?? 0)
        .clamp(0, 1);
    _openedShelf = _tab == 1;
    if (defaultTargetPlatform == TargetPlatform.windows) {
      _drops = localNovelDrops.listen((files) {
        if (mounted &&
            _dropEnabled &&
            !Navigator.of(context, rootNavigator: true).canPop()) {
          unawaited(_import(files: files));
        }
      });
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (defaultTargetPlatform != TargetPlatform.windows) return;
    _branchActive = TickerMode.valuesOf(context).enabled;
    final router = GoRouter.maybeOf(context);
    if (!identical(router, _router)) {
      _router?.routerDelegate.removeListener(_updateDrop);
      _router = router;
      router?.routerDelegate.addListener(_updateDrop);
    }
    _updateDrop();
  }

  void _updateDrop() {
    if (!mounted || _drops == null) return;
    final location =
        _router?.routerDelegate.currentConfiguration.last.matchedLocation;
    final enabled =
        _tab == 1 &&
        _branchActive &&
        !_importing &&
        (location == null || location == AppRoutes.novel);
    if (_dropEnabled == enabled) return;
    _dropEnabled = enabled;
    unawaited(setLocalNovelDropEnabled(enabled));
  }

  Future<void> _chooseImport() async {
    final directory = await showModalBottomSheet<bool>(
      context: context,
      useSafeArea: true,
      builder: (context) => SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.description_outlined),
              title: const Text('选择文件'),
              onTap: () => Navigator.pop(context, false),
            ),
            if (defaultTargetPlatform == TargetPlatform.android ||
                defaultTargetPlatform == TargetPlatform.windows)
              ListTile(
                leading: const Icon(Icons.folder_open),
                title: const Text('导入文件夹'),
                onTap: () => Navigator.pop(context, true),
              ),
          ],
        ),
      ),
    );
    if (mounted && directory != null) await _import(directory: directory);
  }

  Future<void> _import({
    List<PickedLocalNovel>? files,
    bool directory = false,
  }) async {
    if (_importing) return;
    setState(() {
      _importing = true;
      _importCancelled = false;
    });
    _updateDrop();
    try {
      await importLocalNovels(
        context,
        ref,
        files: files,
        directory: directory,
        isCancelled: () => _importCancelled || !mounted,
      );
    } finally {
      if (mounted) {
        setState(() => _importing = false);
        _updateDrop();
      }
    }
  }

  @override
  void dispose() {
    _router?.routerDelegate.removeListener(_updateDrop);
    unawaited(_drops?.cancel());
    if (_dropEnabled) unawaited(setLocalNovelDropEnabled(false));
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PageScaffold(
      title: '小说',
      actions: [
        if (_tab == 0)
          IconButton(
            tooltip: '搜索小说',
            onPressed: () => context.push(AppRoutes.searchFor(MediaType.novel)),
            icon: const Icon(Icons.search),
          )
        else
          IconButton(
            tooltip: _importing ? '取消导入' : '导入本地小说',
            onPressed: _importing
                ? (_importCancelled
                      ? null
                      : () {
                          setState(() => _importCancelled = true);
                          unawaited(cancelLocalNovelPick());
                        })
                : _chooseImport,
            icon: _importing
                ? (_importCancelled
                      ? const SizedBox.square(
                          dimension: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.stop_circle_outlined))
                : const Icon(Icons.add),
          ),
        IconButton(
          tooltip: '小说设置',
          icon: const Icon(Icons.settings_outlined),
          onPressed: () =>
              context.push(AppRoutes.workspaceSettingsFor(MediaType.novel)),
        ),
      ],
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(kTextTabBarHeight),
        child: DefaultTabController(
          length: 2,
          initialIndex: _tab,
          child: TabBar(
            tabs: const [
              Tab(text: '发现'),
              Tab(text: '书架'),
            ],
            onTap: (index) {
              if (_tab == index) return;
              setState(() {
                _tab = index;
                if (index == 1) _openedShelf = true;
              });
              _updateDrop();
              unawaited(
                ref.read(preferencesProvider).set('novel.workspace.tab', index),
              );
            },
          ),
        ),
      ),
      // Retain independent discovery and shelf positions when changing tabs.
      child: IndexedStack(
        index: _tab,
        children: [
          const NovelDiscoveryView(),
          if (_openedShelf)
            NovelShelfView(
              active: _tab == 1,
              onImportLocal: _importing ? null : _chooseImport,
            )
          else
            const SizedBox.shrink(),
        ],
      ),
    );
  }
}

/// The chooser routes to the existing permission-aware detail implementation.
/// It neither starts downloads nor exports automatically (especially for LNS).
Future<void> showNovelExportChooser(BuildContext context) async {
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    constraints: const BoxConstraints(maxWidth: 640),
    builder: (context) => const NovelExportChooser(),
  );
}
