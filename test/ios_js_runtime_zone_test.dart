import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:triomi/core/models/media_type.dart';
import 'package:triomi/core/models/source_exception.dart';
import 'package:triomi/core/source/http_client.dart';
import 'package:triomi/core/source/js/js_runtime.dart';
import 'package:triomi/core/source/js/js_source.dart';
import 'package:triomi/core/source/js/runtime/ios_js_runtime.dart';
import 'package:triomi/core/source/rule_schema.dart';
import 'package:triomi/features/diagnostics/failure_diagnostic.dart';

import 'fixtures/fake_http_client.dart';

class _RejectingBridge implements JsHostBridge {
  @override
  Future<JsFetchResponse> fetch(JsFetchRequest request) async {
    await Future<void>.delayed(Duration.zero);
    throw const SourceException(
      sourceId: 'zone-source',
      type: SourceErrorType.timeout,
      message: 'origin receive timeout',
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('triomi/ios-js-runtime');
  const codec = StandardMethodCodec();

  test(
    'browser fetch uses the active rule and never falls back to HTTP',
    () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);
      final messenger = binding.defaultBinaryMessenger;
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
      const chapterUrl = 'https://example.com/comic';
      const selector = '#chapters li';
      Map<String, Object?> payload = const {};
      Map<Object?, Object?>? activeCall;
      String? renderError;
      var renders = 0;
      messenger.setMockMethodCallHandler(channel, (call) async {
        switch (call.method) {
          case 'has':
            return true;
          case 'call':
            final args = activeCall = call.arguments as Map<Object?, Object?>;
            final reply = Completer<Object?>();
            await messenger.handlePlatformMessage(
              channel.name,
              codec.encodeMethodCall(
                MethodCall('host', {
                  'session': args['session'],
                  'parentId': args['id'],
                  'payload': {'op': 'fetch', 'url': chapterUrl, ...payload},
                }),
              ),
              (bytes) => reply.complete(codec.decodeEnvelope(bytes!)),
            );
            final envelope = await reply.future as Map;
            if (envelope['error'] case final String message) {
              throw PlatformException(code: 'js_execution', message: message);
            }
            final response = envelope['value'] as Map;
            return [
              {'remoteId': 'comic', 'title': response['body']},
            ];
          case 'renderPage':
            final args = call.arguments as Map;
            expect(args['session'], activeCall!['session']);
            expect(args['id'], activeCall!['id']);
            expect(args['url'], chapterUrl);
            expect(args['selector'], selector);
            renders++;
            if (renderError case final String code) {
              throw PlatformException(
                code: code,
                message: code == 'rule_web_verification'
                    ? '站点验证阻止了后台读取，请更换来源'
                    : 'fixture error',
              );
            }
            return {
              'status': 200,
              'body': 'Rendered chapter list',
              'url': chapterUrl,
            };
          default:
            return null;
        }
      });
      final http = FakeHttpClient(
        (request) async => SourceResponse(
          statusCode: 200,
          body: 'Raw HTTP response',
          url: request.url,
        ),
      );
      JsSource createSource({required bool declared}) {
        final source = JsSource(
          rule: SourceRule.parseMap({
            'id': 'browser-test',
            'name': 'Browser test',
            'type': 'manga',
            'baseUrl': 'https://example.com',
            'script': 'async function search() {}',
            if (declared) 'requiresHost': ['js.webview.v1'],
          }),
          runtime: IosJsRuntime(),
          http: http,
        );
        addTearDown(source.dispose);
        return source;
      }

      final source = createSource(declared: true);
      expect((await source.search('comic')).single.title, 'Raw HTTP response');
      expect(renders, 0);
      payload = {'webViewSelector': selector};
      expect(
        (await source.search('comic')).single.title,
        'Rendered chapter list',
      );
      final permission = isA<SourceException>().having(
        (error) => error.type,
        'type',
        SourceErrorType.permission,
      );
      await expectLater(
        createSource(declared: false).search('comic'),
        throwsA(permission),
      );
      payload = {
        'webViewSelector': selector,
        'url': 'https://other.example.com/comic',
      };
      await expectLater(source.search('comic'), throwsA(permission));
      payload = {
        'webViewSelector': selector,
        'headers': {'Cookie': 'fixture=blocked'},
      };
      await expectLater(
        source.search('comic'),
        throwsA(
          isA<SourceException>().having(
            (error) => error.type,
            'type',
            SourceErrorType.parse,
          ),
        ),
      );
      payload = {'webViewSelector': selector, 'method': 'POST'};
      await expectLater(
        source.search('comic'),
        throwsA(
          isA<SourceException>().having(
            (error) => error.type,
            'type',
            SourceErrorType.parse,
          ),
        ),
      );
      payload = {
        'webViewSelector': selector,
        'url': '$chapterUrl?token=fixture',
      };
      await expectLater(source.search('comic'), throwsA(permission));
      expect(renders, 1);
      payload = {'webViewSelector': selector};
      renderError = 'rule_web_timeout';
      await expectLater(
        source.search('comic'),
        throwsA(
          isA<SourceException>().having(
            (error) => error.type,
            'type',
            SourceErrorType.timeout,
          ),
        ),
      );
      renderError = 'rule_web_verification';
      await expectLater(
        source.search('comic'),
        throwsA(
          permission
              .having(
                (error) => error.userMessage,
                'actionable verification message',
                contains('请更换来源'),
              )
              .having(
                (error) => FailureDiagnostic.fromError(
                  phase: DiagnosticPhase.sourceSearch,
                  sourceName: 'Browser test',
                  error: error,
                ).category,
                'copied diagnostic category',
                FailureDiagnosticCategory.verification,
              ),
        ),
      );
      expect(renders, 3);
      expect(http.requests.single.url, chapterUrl);
    },
  );

  test(
    'iOS host rejection crosses native callback error zones without hanging',
    () async {
      final uncaught = <Object>[];
      final invocationZone = Zone.current.fork(
        specification: ZoneSpecification(
          handleUncaughtError: (_, _, _, error, _) => uncaught.add(error),
        ),
      );
      final callbackZone = Zone.current.fork(
        specification: ZoneSpecification(
          handleUncaughtError: (_, _, _, error, _) => uncaught.add(error),
        ),
      );
      binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, (
        call,
      ) async {
        if (call.method != 'call') return null;
        final arguments = call.arguments as Map;
        final reply = Completer<Object?>();
        callbackZone.run(() {
          binding.defaultBinaryMessenger.handlePlatformMessage(
            channel.name,
            codec.encodeMethodCall(
              MethodCall('host', {
                'session': arguments['session'],
                'parentId': arguments['id'],
                'payload': {
                  'op': 'fetch',
                  'url': 'https://example.com/catalog',
                },
              }),
            ),
            (bytes) => reply.complete(codec.decodeEnvelope(bytes!)),
          );
        });
        final envelope = await reply.future as Map;
        throw PlatformException(
          code: 'js_error',
          message: envelope['error'] as String,
        );
      });
      addTearDown(
        () => binding.defaultBinaryMessenger.setMockMethodCallHandler(
          channel,
          null,
        ),
      );
      final runtime = IosJsRuntime();
      addTearDown(runtime.dispose);
      await runtime.load(
        'async function search() {}',
        name: 'zone-source',
        bridge: _RejectingBridge(),
      );
      final result = Completer<Object?>();
      unawaited(
        invocationZone.run(() async {
          try {
            await runtime.call('search', const []);
            result.complete('unexpected success');
          } catch (error) {
            result.complete(error);
          }
        }),
      );
      final error = await result.future.timeout(const Duration(seconds: 2));
      expect(
        error,
        isA<JsRuntimeError>()
            .having(
              (error) => error.hostError?.type,
              'original classification',
              SourceErrorType.timeout,
            )
            .having(
              (error) => error.hostError?.message,
              'original message',
              'origin receive timeout',
            ),
      );
      expect(uncaught, isEmpty);
    },
  );
}
