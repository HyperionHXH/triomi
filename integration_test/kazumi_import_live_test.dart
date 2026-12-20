import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:triomi/core/db/database_provider.dart';
import 'package:triomi/core/models/media_type.dart';
import 'package:triomi/core/source/http_client.dart';
import 'package:triomi/core/source/kazumi_source.dart';
import 'package:triomi/core/source/source_providers.dart';
import 'package:triomi/core/source/source_registry.dart';
import 'package:triomi/core/source/source_repository.dart';
import 'package:triomi/core/storage/preferences.dart';
import 'package:triomi/core/storage/secure_store.dart';
import 'package:triomi/features/sources/sources_page.dart';

import '../test/fixtures/fake_http_client.dart';
import '../test/fixtures/fake_preferences.dart';
import '../test/fixtures/test_database.dart';

const _ruleName = 'Manual API 10 fixture';
const _ruleUrl = 'https://anime.test/fixture.json';
const _show = 'Fixture animation';
const _episode = 'Fixture episode';
const _video = 'https://anime.test/open/sample.mp4';
const _rule = {
  'api': '10',
  'name': _ruleName,
  'version': '1.0',
  'baseURL': 'https://anime.test/',
  'searchMode': 'api',
  'searchApiConfig': {
    'request': {
      'method': 'POST',
      'url': 'https://anime.test/search',
      'bodyType': 'json',
      'body': {'term': '@keyword'},
    },
    'listPath': r'$.data[*]',
    'namePath': r'$.name',
    'sourcePath': r'$.id',
  },
  'chapterMode': 'api',
  'chapterApiConfig': {
    'request': {'url': 'https://anime.test/shows/@source'},
    'roadsPath': '',
    'episodesPath': r'$.episodes[*]',
    'episodeNamePath': r'$.title',
    'episodeUrlPath': '',
    'episodePage': {'url': '/open/sample.mp4'},
  },
};

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  binding.allTestsPassed.future.then(
    (ok) => debugPrint('TRIOMI_KAZUMI_IMPORT_RESULT=$ok'),
  );
  kazumiImportTests();
}

void kazumiImportTests() {
  for (final remote in [false, true]) {
    testWidgets(
      'manually import API 10 by ${remote ? 'URL' : 'JSON'} and search',
      (tester) async {
        final db = openTestDatabase();
        final prefs = memoryPreferences();
        await prefs.set('kazumi.repositories', <String, bool>{});
        await prefs.set(
          'sources.seededBuiltins',
          SourceRegistry.builtinRuleAssets,
        );
        final repository = SourceRepository(db);
        final http = FakeHttpClient((request) async {
          final uri = Uri.parse(request.url);
          expect(uri.host, 'anime.test');
          return switch (uri.path) {
            '/fixture.json' => SourceResponse(
              statusCode: 200,
              body: jsonEncode(_rule),
            ),
            '/search' => SourceResponse(
              statusCode: 200,
              body: jsonEncode({
                'data': [
                  {'id': '42', 'name': _show},
                ],
              }),
            ),
            '/shows/42' => SourceResponse(
              statusCode: 200,
              body: jsonEncode({
                'episodes': [
                  {'title': _episode},
                ],
              }),
            ),
            _ => throw StateError('Unexpected fixture request: ${uri.path}'),
          };
        });
        final scope = ProviderContainer(
          overrides: [
            databaseProvider.overrideWithValue(db),
            preferencesProvider.overrideWithValue(prefs),
            secureStoreProvider.overrideWithValue(MemorySecureStore()),
            sourceHttpClientProvider.overrideWithValue(http),
            sourceRegistryProvider.overrideWith((ref) {
              final registry = SourceRegistry(
                repository: repository,
                http: http,
              );
              ref.onDispose(registry.dispose);
              return registry;
            }),
          ],
        );
        Future<void> waitFor(Finder finder) async {
          for (var i = 0; i < 100 && finder.evaluate().isEmpty; i++) {
            await tester.pump(const Duration(milliseconds: 35));
          }
          expect(finder, findsOneWidget);
        }

        Future<void> tap(Finder finder) async {
          await waitFor(finder);
          await tester.ensureVisible(finder);
          await tester.pump();
          await tester.tap(finder);
          await tester.pumpAndSettle();
        }

        try {
          await tester.pumpWidget(
            UncontrolledProviderScope(
              container: scope,
              child: const MaterialApp(
                home: SourcesPage(initialType: MediaType.anime),
              ),
            ),
          );
          await tap(find.text('添加插件来源').hitTestable());
          await tap(find.text('手动导入规则'));
          if (remote) {
            await tester.enterText(find.byType(TextField).last, _ruleUrl);
            await tap(find.text('拉取'));
          } else {
            await tester.enterText(
              find.byType(TextField).first,
              jsonEncode(_rule),
            );
            await tap(find.text('导入'));
          }
          final id = KazumiRule.idForName(_ruleName);
          final record = await repository.byId(id);
          expect(record?.repoUrl, remote ? _ruleUrl : 'manual');
          expect(record?.enabled, isTrue);
          await waitFor(find.text(_ruleName));
          await tap(find.text('测试规则'));
          await tester.enterText(find.byType(TextField), 'Fixture');
          await tap(find.text('搜索'));
          await tap(find.text(_show));
          await tap(find.text(_episode));
          await waitFor(find.text('媒体直链'));
          expect(jsonDecode(http.requests[remote ? 1 : 0].body!), {
            'term': 'Fixture',
          });
          expect(http.requests.last.url, 'https://anime.test/shows/42');
          expect(find.text(_video), findsWidgets);
        } finally {
          await tester.pumpWidget(const SizedBox.shrink());
          scope.dispose();
          await db.close();
        }
      },
    );
  }
}
