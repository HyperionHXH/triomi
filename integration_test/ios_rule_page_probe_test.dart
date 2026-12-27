import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:triomi/core/models/source_exception.dart';
import 'package:triomi/core/source/http_client.dart';
import 'package:triomi/core/source/js/js_source.dart';
import 'package:triomi/core/source/js/runtime/ios_js_runtime.dart';
import 'package:triomi/core/source/rule_schema.dart';

import 'fixtures/ios_test_binding.dart';

Future<Map<String, Object?>> _documentHeaders(String url) async {
  const deadline = Duration(seconds: 8);
  final client = HttpClient()..connectionTimeout = deadline;
  final timer = Stopwatch()..start();
  var stage = 'connect-or-tls';
  try {
    final request = await client.headUrl(Uri.parse(url)).timeout(deadline);
    request.followRedirects = false;
    stage = 'response-headers';
    final response = await request.close().timeout(deadline);
    return {
      'status': response.statusCode,
      'challenge':
          response.headers.value('cf-mitigated')?.toLowerCase() == 'challenge',
      'ms': timer.elapsedMilliseconds,
    };
  } on SocketException catch (error) {
    return {
      'stage': stage,
      'error': 'socket',
      'errno': ?error.osError?.errorCode,
      'ms': timer.elapsedMilliseconds,
    };
  } on HandshakeException {
    return {'stage': 'tls', 'ms': timer.elapsedMilliseconds};
  } on TimeoutException {
    return {
      'stage': stage,
      'error': 'timeout',
      'ms': timer.elapsedMilliseconds,
    };
  } on HttpException {
    return {'stage': stage, 'error': 'http', 'ms': timer.elapsedMilliseconds};
  } finally {
    client.close(force: true);
  }
}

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
    const controlUrl = 'https://httpbingo.org/html';
    final [controlHeaders, iwaraHeaders] = await Future.wait([
      _documentHeaders(controlUrl),
      _documentHeaders(iwara),
    ]);
    observations['httpsTransport'] = {
      'control': controlHeaders,
      'iwara': iwaraHeaders,
    };
    final control = observations['httpsControl'] = await probe(
      controlUrl,
      'h1',
    );
    final redirect = observations['crossOriginNavigation'] = await probe(
      'https://httpbingo.org/redirect-to?url=https%3A%2F%2Fexample.com%2F',
      'h1',
    );
    String fixture(String html) =>
        'https://httpbun.com/base64/${base64Url.encode(utf8.encode(html))}';

    String fixturePage(String endpoint) =>
        fixture('''<!doctype html><meta charset="utf-8"><body><script>
fetch(${jsonEncode(endpoint)}).then(async response => {
  const data = await response.json();
  return response.ok && data.url ? 'received' : 'unexpected-response';
}).catch(() => 'request-failed').then(marker => {
  const element = document.createElement('p');
  element.id = 'probe';
  element.textContent = marker;
  document.body.appendChild(element);
});
</script>''');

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
    final beforeResources = observations['captureBeforeResourceLoad'] =
        await probe(
          fixture('''<!doctype html><meta charset="utf-8"><body>
<img src="/delay/8" alt="">
<script>
document.addEventListener('DOMContentLoaded', () => {
  const marker = document.createElement('p');
  marker.id = 'probe';
  marker.textContent = 'dom-ready';
  document.body.appendChild(marker);
});
window.addEventListener('load', () => {
  document.getElementById('probe').textContent = 'load-finished';
});
</script>'''),
          '#probe',
          readMarker: true,
        );
    final challenged = observations['challengeMarkup'] = await probe(
      fixture('<p id="challenge-stage">Challenge fixture</p>'),
      '#challenge-stage',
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
    expect(controlHeaders, containsPair('status', 200));
    expect(control, containsPair('status', 200));
    expect(redirect, containsPair('stage', 'navigation-policy'));
    expect(sameOrigin, containsPair('marker', 'received'));
    expect(crossOrigin, containsPair('marker', 'request-failed'));
    expect(beforeResources, containsPair('marker', 'dom-ready'));
    expect(challenged, containsPair('stage', 'challenge'));

    // Open the reported URL as an ordinary user navigation. Do not inspect
    // browser storage, solve challenges, or send browser data back to Triomi.
    final opened = await const MethodChannel('triomi/platform')
        .invokeMethod<bool>('launchExternalUrl', {'url': iwara});
    expect(opened, isTrue, reason: 'iOS accepted the external URL');
    await captureIosDeviceEvidence('rule-page-system-browser');
  }, timeout: const Timeout(Duration(minutes: 4)));
}
