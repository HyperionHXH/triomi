import 'dart:io';

import 'package:dio/dio.dart';
import 'package:dio/io.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:integration_test/integration_test.dart';
import 'package:triomi/core/db/database_provider.dart';
import 'package:triomi/core/models/media_item.dart';
import 'package:triomi/core/models/media_type.dart';
import 'package:triomi/core/source/bangumi_ech_adapter.dart';
import 'package:triomi/core/source/bangumi_public_client.dart';
import 'package:triomi/core/source/bangumi_route_policy.dart';
import 'package:triomi/core/source/bangumi_source.dart';
import 'package:triomi/core/source/http_client.dart';
import 'package:triomi/core/source/rule_schema.dart';
import 'package:triomi/core/source/source_providers.dart';
import 'package:triomi/core/source/source_registry.dart';
import 'package:triomi/core/storage/preferences.dart';
import 'package:triomi/core/storage/secure_store.dart';
import 'package:triomi/features/detail/detail_page.dart';
import 'package:triomi/features/discover/widgets/media_item_card.dart';
import 'package:triomi/features/search/search_page.dart';

import '../test/fixtures/fake_preferences.dart';
import '../test/fixtures/test_database.dart';

class _PublicAnime extends SourceRegistryController {
  _PublicAnime(this.source);
  final BangumiSource source;

  @override
  Future<SourceRegistrySnapshot> build() async => SourceRegistrySnapshot(
    entries: [
      SourceEntry(descriptor: source.descriptor, source: source, enabled: true),
    ],
    failures: const [],
  );
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'live Bangumi keyword search and overview open in the app',
    (tester) async {
      final db = openTestDatabase();
      final preferences = memoryPreferences();
      final rule = SourceRule.parseJson(
        await rootBundle.loadString('assets/rules/bangumi-anime.json'),
      );
      late final ProviderContainer scope;
      scope = ProviderContainer(
        overrides: [
          databaseProvider.overrideWithValue(db),
          preferencesProvider.overrideWithValue(preferences),
          secureStoreProvider.overrideWithValue(MemorySecureStore()),
          sourcesProvider.overrideWith(() {
            return _PublicAnime(
              BangumiSource(
                rule: rule,
                http: scope.read(sourceHttpClientProvider),
                publicClient: scope.read(bangumiPublicClientProvider),
              ),
            );
          }),
        ],
      );
      final platform = Platform.operatingSystem;
      debugPrint('BGM_LIVE $platform search and detail');
      final router = GoRouter(
        routes: [
          GoRoute(
            path: '/',
            builder: (_, _) =>
                const SearchPage(type: MediaType.anime, initialQuery: '龙猫'),
          ),
          GoRoute(
            path: '/anime/detail',
            builder: (_, state) => DetailPage(item: state.extra as MediaItem),
          ),
        ],
      );
      try {
        Future<void> until(Finder finder, String operation) async {
          final clock = Stopwatch()..start();
          while (finder.evaluate().isEmpty &&
              clock.elapsed < const Duration(seconds: 28)) {
            await tester.pump(const Duration(milliseconds: 50));
            await Future<void>.delayed(const Duration(milliseconds: 50));
          }
          expect(
            finder,
            findsWidgets,
            reason:
                '$operation; ${tester.widgetList<Text>(find.byType(Text)).map((text) => text.data).whereType<String>().take(30).join(' | ')}',
          );
          debugPrint('BGM_LIVE $operation ${clock.elapsedMilliseconds}ms');
        }

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: scope,
            child: MaterialApp.router(routerConfig: router),
          ),
        );
        final collection = find.byType(MediaItemCollection);
        final results = find.byWidgetPredicate(
          (widget) =>
              widget is MediaItemCollection &&
              widget.items.any((item) => item.remoteId == '302'),
        );
        await until(results, 'search 302');
        final result = find.byWidgetPredicate(
          (widget) => widget is MediaItemCard && widget.item.remoteId == '302',
        );
        await tester.scrollUntilVisible(
          result,
          150,
          scrollable: find
              .descendant(of: collection, matching: find.byType(Scrollable))
              .first,
        );
        await tester.tap(result.hitTestable().first);
        await until(find.byType(DetailPage), 'detail route 302');
        await tester.drag(
          find.byType(CustomScrollView).first,
          const Offset(0, -440),
        );
        await until(find.textContaining('1958'), 'overview 302');
        expect(find.text('资料暂不可用'), findsNothing);
      } finally {
        await tester.pumpWidget(const SizedBox.shrink());
        router.dispose();
        scope.dispose();
        await db.close();
      }
    },
    skip: !Platform.isWindows && !Platform.isAndroid,
    timeout: const Timeout(Duration(minutes: 2)),
  );

  for (final route in BangumiSearchRoute.values.where(
    (route) =>
        route == BangumiSearchRoute.officialNext ||
        route == BangumiSearchRoute.officialV0 &&
            const bool.fromEnvironment('TRIOMI_PROBE_OFFICIAL_V0'),
  )) {
    testWidgets('native direct ECH resolves 龙猫 via ${route.name}', (_) async {
      // Isolate native transport from OS proxy settings without changing them.
      const policy = BangumiRoutePolicy();
      final dio = Dio()
        ..httpClientAdapter = BangumiEchAdapter(
          fallback: IOHttpClientAdapter(
            createHttpClient: () => HttpClient()..findProxy = (_) => 'DIRECT',
          ),
          policy: policy,
          resolveProxy: (_) async => 'DIRECT',
        );
      final http = DioSourceHttpClient(dio: dio, bangumiRoutes: policy);
      final client = BangumiPublicClient(http, routes: policy);
      try {
        final watch = Stopwatch()..start();
        final page = await client.search(keyword: '龙猫', route: route, limit: 2);
        expect(page.rows.any((row) => row['id'] == 302), isTrue);
        debugPrint(
          'BGM_LIVE ${route.name} ECH DIRECT ${watch.elapsedMilliseconds}ms',
        );
      } finally {
        client.dispose();
        http.close();
      }
    }, skip: !Platform.isWindows && !Platform.isAndroid);
  }
}
