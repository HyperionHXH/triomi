import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:triomi/core/db/database_provider.dart';
import 'package:triomi/core/models/media_item.dart';
import 'package:triomi/core/models/media_type.dart';
import 'package:triomi/core/models/source_descriptor.dart';
import 'package:triomi/core/router/app_router.dart';
import 'package:triomi/core/source/source_api.dart';
import 'package:triomi/core/source/source_providers.dart';
import 'package:triomi/core/source/source_registry.dart';
import 'package:triomi/core/storage/preferences.dart';
import 'package:triomi/features/anime/anime_follows_page.dart';
import 'package:triomi/features/manga/manga_workspace_page.dart';
import 'package:triomi/features/novel/novel_discovery_view.dart';
import 'package:triomi/features/novel/novel_shelf_view.dart';
import 'package:triomi/features/search/search_page.dart';

import 'fixtures/fake_preferences.dart';
import 'fixtures/test_database.dart';

class _MutableSources extends SourceRegistryController {
  _MutableSources(this._snapshot);
  SourceRegistrySnapshot _snapshot;

  @override
  Future<SourceRegistrySnapshot> build() async => _snapshot;

  void replace(SourceRegistrySnapshot next) {
    _snapshot = next;
    state = AsyncValue.data(next);
  }
}

class _SimpleSearchSource implements SearchProvider {
  _SimpleSearchSource(this.id, this.type);
  final String id;
  final MediaType type;
  final queries = <String>[];

  @override
  SourceDescriptor get descriptor => SourceDescriptor(
    id: id,
    name: '已启用源',
    type: type,
    kind: SourceKind.plugin,
    capabilities: const {SourceCapability.search},
  );

  @override
  bool get isReady => true;

  @override
  Future<List<MediaItem>> search(String keyword, {int page = 1}) async {
    queries.add(keyword);
    return [
      MediaItem(
        sourceId: id,
        remoteId: 'r1',
        type: type,
        title: '匹配结果：$keyword',
      ),
    ];
  }
}

void main() {
  Future<void> settleAsync(WidgetTester tester, {int rounds = 8}) async {
    for (var i = 0; i < rounds; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 10)),
      );
      await tester.pump();
    }
  }

  testWidgets(
    'SearchPage empty sources links directly to source config without losing query and re-searches on return',
    (tester) async {
      final db = openTestDatabase();
      final prefs = memoryPreferences();
      final sourcesController = _MutableSources(
        const SourceRegistrySnapshot(entries: [], failures: []),
      );
      final newlyEnabled = _SimpleSearchSource('enabled-manga', MediaType.manga);
      final openedRoutes = <String>[];

      final router = GoRouter(
        initialLocation: '/manga/search',
        routes: [
          GoRoute(
            path: '/manga/search',
            builder: (_, _) => const SearchPage(type: MediaType.manga),
          ),
          GoRoute(
            path: AppRoutes.sources,
            builder: (context, state) {
              openedRoutes.add(state.uri.toString());
              return Scaffold(
                body: Center(
                  child: FilledButton(
                    onPressed: () {
                      sourcesController.replace(
                        SourceRegistrySnapshot(
                          entries: [
                            SourceEntry(
                              descriptor: newlyEnabled.descriptor,
                              source: newlyEnabled,
                              enabled: true,
                            ),
                          ],
                          failures: const [],
                        ),
                      );
                      Navigator.of(context).pop();
                    },
                    child: const Text('模拟启用来源并返回'),
                  ),
                ),
              );
            },
          ),
        ],
      );

      final container = ProviderContainer(
        overrides: [
          databaseProvider.overrideWithValue(db),
          preferencesProvider.overrideWithValue(prefs),
          sourcesProvider.overrideWith(() => sourcesController),
        ],
      );
      addTearDown(() async {
        await tester.pumpWidget(const SizedBox.shrink());
        router.dispose();
        container.dispose();
        await db.close();
      });

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp.router(routerConfig: router),
        ),
      );
      await settleAsync(tester);

      await tester.enterText(find.byType(TextField), '星际牛仔');
      await tester.tap(find.byTooltip('搜索'));
      await settleAsync(tester);

      expect(find.text('没有可搜索的漫画来源'), findsOneWidget);
      expect(find.text('配置漫画来源'), findsOneWidget);
      expect(await db.select(db.sources).get(), isEmpty);

      await tester.tap(find.text('配置漫画来源'));
      await tester.pumpAndSettle();
      expect(openedRoutes, ['${AppRoutes.sources}?type=manga']);

      // User manually enables a source and returns; query is preserved and searched.
      await tester.tap(find.text('模拟启用来源并返回'));
      await settleAsync(tester);

      final textField = tester.widget<TextField>(find.byType(TextField));
      expect(textField.controller?.text, '星际牛仔');
      expect(newlyEnabled.queries, ['星际牛仔']);
      expect(find.text('匹配结果：星际牛仔'), findsOneWidget);
    },
  );

  testWidgets(
    'first-run MangaWorkspacePage library and browse tabs link directly to source and tracking config',
    (tester) async {
      final db = openTestDatabase();
      final prefs = memoryPreferences();
      final openedRoutes = <String>[];

      final router = GoRouter(
        routes: [
          GoRoute(
            path: '/',
            builder: (_, _) => const MangaWorkspacePage(),
          ),
          GoRoute(
            path: AppRoutes.sources,
            builder: (_, state) {
              openedRoutes.add(state.uri.toString());
              return const Scaffold(body: Text('来源配置页'));
            },
          ),
          GoRoute(
            path: AppRoutes.tracking,
            builder: (_, state) {
              openedRoutes.add(state.uri.toString());
              return const Scaffold(body: Text('追踪账号页'));
            },
          ),
        ],
      );

      final container = ProviderContainer(
        overrides: [
          databaseProvider.overrideWithValue(db),
          preferencesProvider.overrideWithValue(prefs),
          sourcesProvider.overrideWith(
            () => _MutableSources(
              const SourceRegistrySnapshot(entries: [], failures: []),
            ),
          ),
          sourceRegistryProvider.overrideWith(
            (ref) => throw StateError('Library tab must not initialize runtimes'),
          ),
        ],
      );
      addTearDown(() async {
        await tester.pumpWidget(const SizedBox.shrink());
        router.dispose();
        container.dispose();
        await db.close();
      });

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp.router(routerConfig: router),
        ),
      );
      await tester.pumpAndSettle();

      // Tab 0 (书库): empty first-run library exposes direct source & tracking links.
      await tester.tap(find.text('配置漫画来源'));
      await tester.pumpAndSettle();
      expect(openedRoutes.last, '${AppRoutes.sources}?type=manga');
      router.pop();
      await tester.pumpAndSettle();

      await tester.tap(find.text('追踪账号'));
      await tester.pumpAndSettle();
      expect(openedRoutes.last, '${AppRoutes.tracking}?type=manga');
      router.pop();
      await tester.pumpAndSettle();

      // Tab 2 (浏览): empty manga sources exposes direct rule/source config link.
      await tester.tap(find.text('浏览'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('漫画规则与来源'));
      await tester.pumpAndSettle();
      expect(openedRoutes.last, '${AppRoutes.sources}?type=manga');
      expect(await db.select(db.sources).get(), isEmpty);
    },
  );

  testWidgets(
    'first-run AnimeFollowsPage links directly to anime sources and tracking config',
    (tester) async {
      final db = openTestDatabase();
      final prefs = memoryPreferences();
      final openedRoutes = <String>[];

      final router = GoRouter(
        routes: [
          GoRoute(
            path: '/',
            builder: (_, _) => const Scaffold(body: AnimeFollowsPage()),
          ),
          GoRoute(
            path: AppRoutes.sources,
            builder: (_, state) {
              openedRoutes.add(state.uri.toString());
              return const Scaffold(body: Text('番剧来源页'));
            },
          ),
          GoRoute(
            path: AppRoutes.tracking,
            builder: (_, state) {
              openedRoutes.add(state.uri.toString());
              return const Scaffold(body: Text('追番追踪页'));
            },
          ),
        ],
      );

      final container = ProviderContainer(
        overrides: [
          databaseProvider.overrideWithValue(db),
          preferencesProvider.overrideWithValue(prefs),
        ],
      );
      addTearDown(() async {
        await tester.pumpWidget(const SizedBox.shrink());
        router.dispose();
        container.dispose();
        await db.close();
      });

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp.router(routerConfig: router),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('在动画详情中加入收藏。'), findsOneWidget);
      await tester.tap(find.text('番剧来源'));
      await tester.pumpAndSettle();
      expect(openedRoutes.last, '${AppRoutes.sources}?type=anime');
      router.pop();
      await tester.pumpAndSettle();

      await tester.tap(find.text('追踪账号'));
      await tester.pumpAndSettle();
      expect(openedRoutes.last, '${AppRoutes.tracking}?type=anime');
    },
  );

  testWidgets(
    'first-run NovelDiscoveryView and NovelShelfView link directly to novel source and account routes',
    (tester) async {
      final db = openTestDatabase();
      final prefs = memoryPreferences();
      final openedRoutes = <String>[];

      final router = GoRouter(
        routes: [
          GoRoute(
            path: '/',
            builder: (_, _) => const Scaffold(
              body: Column(
                children: [
                  Expanded(child: NovelDiscoveryView()),
                  Expanded(child: NovelShelfView()),
                ],
              ),
            ),
          ),
          for (final route in [
            AppRoutes.sources,
            AppRoutes.lkAccount,
            AppRoutes.lnsAccount,
          ])
            GoRoute(
              path: route,
              builder: (_, state) {
                openedRoutes.add(state.uri.toString());
                return Scaffold(body: Text('dest:${state.uri}'));
              },
            ),
        ],
      );

      final container = ProviderContainer(
        overrides: [
          databaseProvider.overrideWithValue(db),
          preferencesProvider.overrideWithValue(prefs),
          sourcesProvider.overrideWith(
            () => _MutableSources(
              const SourceRegistrySnapshot(entries: [], failures: []),
            ),
          ),
        ],
      );
      addTearDown(() async {
        await tester.pumpWidget(const SizedBox.shrink());
        router.dispose();
        container.dispose();
        await db.close();
      });

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp.router(routerConfig: router),
        ),
      );
      await settleAsync(tester);

      // Discovery empty state: direct links to sources, LK account, LNS account.
      await tester.tap(find.text('小说来源与账号').first);
      await tester.pumpAndSettle();
      expect(openedRoutes.last, '${AppRoutes.sources}?type=novel');
      router.pop();
      await tester.pumpAndSettle();

      await tester.tap(find.text('轻之国度账号').first);
      await tester.pumpAndSettle();
      expect(openedRoutes.last, AppRoutes.lkAccount);
      router.pop();
      await tester.pumpAndSettle();

      await tester.tap(find.text('轻书架账号').first);
      await tester.pumpAndSettle();
      expect(openedRoutes.last, AppRoutes.lnsAccount);
      router.pop();
      await tester.pumpAndSettle();

      // Shelf empty remote sources also links directly to novel sources.
      final shelfSourcesLink = find.descendant(
        of: find.byType(NovelShelfView),
        matching: find.text('小说来源与账号'),
      );
      expect(shelfSourcesLink, findsWidgets);
      await tester.tap(shelfSourcesLink.first);
      await tester.pumpAndSettle();
      expect(openedRoutes.last, '${AppRoutes.sources}?type=novel');
    },
  );
}
