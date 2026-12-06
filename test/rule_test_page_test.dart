import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:triomi/core/db/database_provider.dart';
import 'package:triomi/core/models/media_type.dart';
import 'package:triomi/core/source/http_client.dart';
import 'package:triomi/core/source/kazumi_source.dart';
import 'package:triomi/core/source/source_providers.dart';
import 'package:triomi/core/source/source_registry.dart';
import 'package:triomi/core/source/source_repository.dart';
import 'package:triomi/core/storage/preferences.dart';
import 'package:triomi/features/sources/rule_test_page.dart';
import 'package:triomi/features/sources/sources_page.dart';

import 'fixtures/fake_http_client.dart';
import 'fixtures/fake_preferences.dart';
import 'fixtures/test_database.dart';

Map<String, Object?> rule({bool antiCrawler = false}) => <String, Object?>{
  'api': '5',
  'name': '测试番剧源',
  'version': '1.0',
  'type': 'anime',
  'baseURL': 'https://anime.test',
  'searchURL': 'https://anime.test/search?wd=@keyword',
  'searchList': '//li',
  'searchName': '//a',
  'searchResult': '//a',
  'chapterRoads': '//ul',
  'chapterResult': '//li/a',
  if (antiCrawler)
    'antiCrawlerConfig': <String, Object?>{
      'enabled': true,
      'captchaDetectType': 2,
      'captchaDetectValue': '身份验证',
    },
};

String searchHtml(Iterable<String> titles) {
  final rows = StringBuffer();
  var index = 1;
  for (final title in titles) {
    rows.write('<li><a href="/anime/$index">$title</a></li>');
    index++;
  }
  return '<html><body><ul>$rows</ul></body></html>';
}

const chapterHtml = '''
<html><body><ul>
  <li><a href="/play/1">第1集</a></li>
  <li><a href="/video/2.mp4">第2集</a></li>
</ul></body></html>
''';

KazumiSource sourceFor(
  FakeHttpClient http, {
  Map<String, Object?>? raw,
}) => KazumiSource(
  rule: KazumiRule.parse(jsonEncode(raw ?? rule())),
  http: http,
);

Widget pageHarness(KazumiSource source) =>
    MaterialApp(home: KazumiRuleTestPage(source: source));

void testRuleWidgets(
  String description,
  Future<void> Function(WidgetTester tester) body,
) {
  testWidgets(description, (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.linux;
    try {
      await body(tester);
    } finally {
      debugDefaultTargetPlatformOverride = null;
    }
  });
}

class _SnapshotSources extends SourceRegistryController {
  _SnapshotSources(this.snapshot);

  final SourceRegistrySnapshot snapshot;

  @override
  Future<SourceRegistrySnapshot> build() async => snapshot;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testRuleWidgets('anime row opens rule test and shows matches, episodes and routes', (
    tester,
  ) async {
    final http = FakeHttpClient(
      (request) async => SourceResponse(
        statusCode: request.url.contains('/search') ||
                request.url.contains('/anime/1')
            ? 200
            : 404,
        body: request.url.contains('/search')
            ? searchHtml(['作品甲'])
            : request.url.contains('/anime/1')
            ? chapterHtml
            : '未登记地址',
        url: request.url,
      ),
    );
    final source = sourceFor(http);
    final db = openTestDatabase();
    final registry = SourceRegistry(
      repository: SourceRepository(db),
      http: http,
    );
    final preferences = memoryPreferences();
    final snapshot = SourceRegistrySnapshot(
      entries: [
        SourceEntry(
          descriptor: source.descriptor,
          source: source,
          enabled: true,
          ruleText: jsonEncode(rule()),
        ),
      ],
      failures: const [],
    );
    addTearDown(() async {
      registry.dispose();
      await db.close();
    });
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          preferencesProvider.overrideWithValue(preferences),
          sourceRegistryProvider.overrideWithValue(registry),
          sourcesProvider.overrideWith(() => _SnapshotSources(snapshot)),
        ],
        child: const MaterialApp(
          home: SourcesPage(initialType: MediaType.anime),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('测试规则'), findsOneWidget);
    await tester.tap(find.text('测试规则'));
    await tester.pumpAndSettle();
    expect(find.byType(KazumiRuleTestPage), findsOneWidget);

    await tester.enterText(find.byType(TextField), '作品');
    await tester.tap(find.text('搜索'));
    await tester.pumpAndSettle();
    expect(find.text('匹配 1'), findsOneWidget);
    expect(find.text('作品甲'), findsOneWidget);

    await tester.tap(find.text('作品甲'));
    await tester.pumpAndSettle();
    expect(find.text('播放列表 1'), findsOneWidget);
    expect(find.text('第1集'), findsOneWidget);
    expect(find.text('第2集'), findsOneWidget);

    await tester.tap(find.text('第1集'));
    await tester.pumpAndSettle();
    expect(find.text('播放页（需再解析）'), findsOneWidget);
    expect(find.textContaining('未验证可播放或解码'), findsOneWidget);

    await tester.ensureVisible(find.text('第2集'));
    await tester.tap(find.text('第2集'));
    await tester.pumpAndSettle();
    expect(find.text('媒体直链'), findsOneWidget);
  });

  testRuleWidgets('search stage errors show the source failure', (tester) async {
    final http = FakeHttpClient(
      (request) async => SourceResponse(
        statusCode: 500,
        body: 'server failed',
        url: request.url,
      ),
    );
    await tester.pumpWidget(pageHarness(sourceFor(http)));
    await tester.enterText(find.byType(TextField), '作品');
    await tester.tap(find.text('搜索'));
    await tester.pumpAndSettle();
    expect(find.text('搜索失败'), findsOneWidget);
    expect(find.textContaining('HTTP 500'), findsOneWidget);
    expect(http.requests, hasLength(1));
  });

  testRuleWidgets('episode stage errors stay separate from search', (tester) async {
    final http = FakeHttpClient(
      (request) async => request.url.contains('/search')
          ? SourceResponse(
              statusCode: 200,
              body: searchHtml(['作品甲']),
              url: request.url,
            )
          : SourceResponse(
              statusCode: 500,
              body: 'episode failed',
              url: request.url,
            ),
    );
    await tester.pumpWidget(pageHarness(sourceFor(http)));
    await tester.enterText(find.byType(TextField), '作品');
    await tester.tap(find.text('搜索'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('作品甲'));
    await tester.pumpAndSettle();
    expect(find.text('选集失败'), findsOneWidget);
    expect(find.textContaining('HTTP 500'), findsOneWidget);
    expect(find.text('搜索失败'), findsNothing);
    expect(http.requests, hasLength(2));
  });

  testRuleWidgets('captcha challenge asks for manual site verification', (
    tester,
  ) async {
    final http = FakeHttpClient(
      (request) async => SourceResponse(
        statusCode: 200,
        body: '<html><body>身份验证</body></html>',
        url: request.url,
      ),
    );
    await tester.pumpWidget(
      pageHarness(sourceFor(http, raw: rule(antiCrawler: true))),
    );
    await tester.enterText(find.byType(TextField), '作品');
    await tester.tap(find.text('搜索'));
    await tester.pumpAndSettle();
    expect(find.textContaining('网站要求人工验证'), findsOneWidget);
    expect(find.textContaining('打开站点与验证'), findsOneWidget);
    expect(http.requests, hasLength(1));
  });

  testRuleWidgets('stopping ignores a late search response', (tester) async {
    final owners = <SourceRequestCancellation?>[];
    final first = Completer<SourceResponse>();
    var calls = 0;
    final http = FakeHttpClient((request) async {
      owners.add(SourceRequestCancellation.current);
      calls++;
      if (calls == 1) return first.future;
      return SourceResponse(
        statusCode: 200,
        body: searchHtml(['新作品']),
        url: request.url,
      );
    });
    await tester.pumpWidget(pageHarness(sourceFor(http)));
    await tester.enterText(find.byType(TextField), '旧关键词');
    await tester.tap(find.text('搜索'));
    await tester.pump();
    expect(find.text('停止'), findsOneWidget);
    await tester.tap(find.text('停止'));
    await tester.pump();
    expect(owners.single!.cancelled, isTrue);

    await tester.enterText(find.byType(TextField), '新关键词');
    await tester.tap(find.text('搜索'));
    await tester.pumpAndSettle();
    expect(find.text('新作品'), findsOneWidget);

    first.complete(
      SourceResponse(
        statusCode: 200,
        body: searchHtml(['旧作品']),
        url: 'https://anime.test/search?wd=old',
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('旧作品'), findsNothing);
    expect(find.text('新作品'), findsOneWidget);
  });

  testRuleWidgets('large search result sets are bounded', (tester) async {
    final http = FakeHttpClient(
      (request) async => SourceResponse(
        statusCode: 200,
        body: searchHtml([for (var i = 1; i <= 55; i++) '作品$i']),
        url: request.url,
      ),
    );
    await tester.pumpWidget(pageHarness(sourceFor(http)));
    await tester.enterText(find.byType(TextField), '作品');
    await tester.tap(find.text('搜索'));
    await tester.pumpAndSettle();
    expect(find.text('匹配 55'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('仅显示前 50 项'),
      400,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('仅显示前 50 项'), findsOneWidget);
  });
}
