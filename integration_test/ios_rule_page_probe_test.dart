import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:triomi/core/models/source_exception.dart';
import 'package:triomi/core/source/http_client.dart';
import 'package:triomi/core/source/js/js_source.dart';
import 'package:triomi/core/source/js/runtime/ios_js_runtime.dart';
import 'package:triomi/core/source/rule_schema.dart';

import 'fixtures/ios_test_binding.dart';

void rulePageProbeTests({required Map<String, Object?> observations}) {
  testWidgets('iOS rule page: HTTPS control, navigation boundary and #10', (
    tester,
  ) async {
    expect(Platform.isIOS, isTrue);
    Future<Map<String, Object?>> probe(
      String url,
      String selector, {
      bool readMarker = false,
    }) async {
      final timer = Stopwatch()..start();
      final http = DioSourceHttpClient();
      final source = JsSource(
        rule: SourceRule.parseMap({
          'id': 'usb-rule-page-probe',
          'name': 'USB rule page probe',
          'type': 'anime',
          'lang': 'zh',
          'baseUrl': Uri.parse(url).origin,
          'engine': 'js',
          'requiresHost': ['js.webview.v1'],
          'script':
              '''
async function search() {
  var response = await triomi.fetch(${jsonEncode(url)}, {
    webViewSelector: ${jsonEncode(selector)}
  });
  return [{remoteId: 'probe', title: JSON.stringify({
    status: response.status,
    ${readMarker ? "marker: await triomi.value(response.body, '#probe', 'text')," : ''}
  })}];
}
''',
        }),
        runtime: IosJsRuntime(),
        http: http,
      );
      try {
        final result = await source.search('probe');
        final response =
            jsonDecode(result.single.title) as Map<String, dynamic>;
        return {...response, 'ms': timer.elapsedMilliseconds};
      } on SourceException catch (error) {
        final message = error.message ?? '';
        final stage = switch (message) {
          final m when m.contains('站点验证阻止') => 'challenge',
          final m when m.contains('网页未出现') => 'selector',
          final m when m.contains('加载超时') => 'navigation-timeout',
          final m when m.contains('跳转超出') => 'navigation-policy',
          final m when m.contains('超过 512 Ki') => 'capture-limit',
          _ => error.type.name,
        };
        return {'stage': stage, 'ms': timer.elapsedMilliseconds};
      } finally {
        source.dispose();
        http.close();
      }
    }

    const iwara = 'https://www.iwara.tv/search?query=test&type=videos';
    final control = observations['httpsControl'] = await probe(
      'https://httpbingo.org/html',
      'h1',
    );
    final redirect = observations['crossOriginNavigation'] = await probe(
      'https://httpbingo.org/redirect-to?url=https%3A%2F%2Fexample.com%2F',
      'h1',
    );
    String fixturePage(String endpoint) {
      final html =
          '''<!doctype html><meta charset="utf-8"><body><script>
fetch(${jsonEncode(endpoint)}).then(async response => {
  const data = await response.json();
  return response.ok && data.url ? 'received' : 'unexpected-response';
}).catch(() => 'request-failed').then(marker => {
  const element = document.createElement('p');
  element.id = 'probe';
  element.textContent = marker;
  document.body.appendChild(element);
});
</script>''';
      return 'https://httpbun.com/base64/${base64Url.encode(utf8.encode(html))}';
    }

    final sameOrigin = observations['sameOriginResource'] = await probe(
      fixturePage('https://httpbun.com/get'),
      '#probe',
      readMarker: true,
    );
    final crossOrigin = observations['crossOriginResource'] = await probe(
      fixturePage('https://httpbingo.org/get'),
      '#probe',
      readMarker: true,
    );
    observations['iwaraDocument'] = await probe(iwara, 'body');
    observations['iwaraSelector'] = await probe(iwara, '.videoTeaser');
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SafeArea(
            child: Text(
              const JsonEncoder.withIndent('  ').convert(observations),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    await captureIosDeviceEvidence('rule-page-probe');
    // A live-site failure is an observation, not a passing compatibility test.
    expect(control, containsPair('status', 200));
    expect(redirect, containsPair('stage', 'navigation-policy'));
    expect(sameOrigin, containsPair('marker', 'received'));
    expect(crossOrigin, containsPair('marker', 'request-failed'));
  }, timeout: const Timeout(Duration(minutes: 4)));
}
