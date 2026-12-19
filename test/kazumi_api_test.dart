import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:triomi/core/models/media_type.dart';
import 'package:triomi/core/models/source_exception.dart';
import 'package:triomi/core/source/http_client.dart';
import 'package:triomi/core/source/kazumi_source.dart';
import 'package:triomi/core/source/rule_schema.dart';

import 'fixtures/fake_http_client.dart';

Map<String, Object?> apiRule() => {
  'api': '8',
  'name': 'API番剧',
  'version': '1.0',
  'baseURL': 'https://anime.test/',
  'searchMode': 'api',
  'chapterMode': 'api',
  'searchApiConfig': {
    'request': {
      'method': 'POST',
      'url': 'https://anime.test/search',
      'bodyType': 'json',
      'body': {'query': '@keyword', 'limit': 10},
      'headers': {'Accept': 'application/json'},
    },
    'listPath': r'$.data[*]',
    'namePath': r'$.name',
    'sourcePath': r'$.id',
  },
  'chapterApiConfig': {
    'request': {'url': 'https://anime.test/subjects/@source'},
    'roadsPath': r'$.roads[*]',
    'roadNamePath': r'$.name',
    'episodesPath': r'$.episodes[*]',
    'episodeNamePath': r'$.title',
    'episodeUrlPath': '',
    'variables': {'slug': r'$.slug'},
    'episodePage': {
      'url': 'https://anime.test/watch/@slug',
      'query': {'road': '@roadIndex', 'episode': '@episodeIndex'},
    },
  },
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('API数值作品身份、JSON POST、嵌套线路和模板索引保持归属', () async {
    final http = FakeHttpClient(
      (r) async => SourceResponse(
        statusCode: 200,
        body: jsonEncode(
          r.url.endsWith('/search')
              ? {
                  'data': [
                    {'id': 42, 'name': '动画第一季'},
                    {'id': 43, 'name': '动画第二季'},
                  ],
                }
              : {
                  'slug': '动画/一',
                  'roads': [
                    {
                      'name': '主线',
                      'episodes': [
                        {'title': '第1集'},
                        {'title': '第2集'},
                      ],
                    },
                    {
                      'name': '备用',
                      'episodes': [
                        {'title': '第1集'},
                      ],
                    },
                  ],
                },
        ),
      ),
    );
    final source = KazumiSource(
      rule: KazumiRule.parse(jsonEncode(apiRule())),
      http: http,
    );
    final items = await source.search('龙 & 女仆');
    expect(items.map((i) => i.remoteId), ['42', '43']);
    expect(jsonDecode(http.requests.first.body!), {
      'query': '龙 & 女仆',
      'limit': 10,
    });
    final chapters = await source.chapters(items.first);
    expect(http.requests.last.url, 'https://anime.test/subjects/42');
    expect(chapters.map((c) => c.volumeTitle), ['主线', '主线', '备用']);
    expect(chapters.map((c) => c.remoteId).toSet().length, 3);
    expect(Uri.parse(chapters.last.url!).queryParameters, {
      'road': '1',
      'episode': '0',
    });
    expect(Uri.parse(chapters.last.url!).pathSegments.last, '动画/一');
    expect(
      (await source.content(chapters.last)).playSources.single.webPage,
      isTrue,
    );
    expect(items.first.type, MediaType.anime);
  });

  test('分隔格式线路保留同集归属、URL内部字段分隔符与直链播放', () async {
    final raw = apiRule();
    raw['chapterApiConfig'] = {
      'request': {'url': 'https://anime.test/subjects/@source'},
      'format': 'delimited',
      'roadNamesPath': r'$.names',
      'roadEpisodesPath': r'$.episodes',
    };
    final http = FakeHttpClient(
      (r) async => SourceResponse(
        statusCode: 200,
        body: jsonEncode(
          r.url.endsWith('/search')
              ? {
                  'data': [
                    {'id': 'a', 'name': '作品'},
                  ],
                }
              : {
                  'names': r'线路A$$$线路B',
                  'episodes': r'第1集$/a.mp4?x=$value#第2集$/b.m3u8$$$第1集$/c.mp4',
                },
        ),
      ),
    );
    final source = KazumiSource(
      rule: KazumiRule.parse(jsonEncode(raw)),
      http: http,
    );
    final chapters = await source.chapters((await source.search('作品')).single);
    expect(chapters.map((c) => c.volumeTitle), ['线路A', '线路A', '线路B']);
    expect(chapters.first.url, r'https://anime.test/a.mp4?x=$value');
    expect(
      (await source.content(chapters.first)).playSources.single.webPage,
      isFalse,
    );
  });

  test('API 9 sourceTemplate opens the detail page and preserves raw API IDs', () async {
    for (final template in [
      'https://anime.test/index.php/vod/detail/id/@source.html',
      'https://anime.test/GV@source/',
      'https://anime.test/view/@source?again=@source',
      'https://anime.test/anime/@source.html',
      '',
    ]) {
      final raw = apiRule();
      raw['api'] = '9';
      raw['baseURL'] = 'https://anime.test/media/';
      raw['chapterMode'] = 'xpath';
      raw['chapterRoads'] = "//ul[@class='episodes']";
      raw['chapterResult'] = '//li/a';
      (raw['searchApiConfig']! as Map)['sourceTemplate'] = template;
      final http = FakeHttpClient(
        (request) async => SourceResponse(
          statusCode: 200,
          body: Uri.parse(request.url).path == '/search'
              ? '{"data":[{"id":"42","name":"result"}]}'
              : '<ul class="episodes"><li><a href="/play/42/1">1</a></li></ul>',
        ),
      );
      final source = KazumiSource(
        rule: KazumiRule.parse(jsonEncode(raw)),
        http: http,
      );
      final item = (await source.search('result')).single;
      final expectedUrl = template.isEmpty
          ? 'https://anime.test/media/42'
          : template.replaceAll('@source', '42');
      expect(item.remoteId, template.isEmpty ? '42' : expectedUrl);
      expect(item.url, expectedUrl);
      expect(await source.detail(item), same(item));
      final chapters = await source.chapters(item);
      expect(http.requests.last.url, expectedUrl);
      expect(chapters.single.url, 'https://anime.test/play/42/1');
      await source.content(chapters.single);
      expect(
        http.requests,
        hasLength(2),
        reason: 'detail/content need no extra request',
      );
    }
  });

  test('sourceTemplate encodes IDs once and rejects unsafe or missing placeholders', () async {
    final raw = apiRule();
    (raw['searchApiConfig']! as Map)['sourceTemplate'] =
        'https://anime.test/GV@source/';
    final source = KazumiSource(
      rule: KazumiRule.parse(jsonEncode(raw)),
      http: FakeHttpClient(
        (_) async => const SourceResponse(
          statusCode: 200,
          body: '{"data":[{"id":"a/b &?#","name":"result"}]}',
        ),
      ),
    );
    final item = (await source.search('result')).single;
    final uri = Uri.parse(item.remoteId);
    expect(uri.pathSegments, ['GVa/b &?#', '']);
    expect(uri.hasQuery, isFalse);
    expect(uri.hasFragment, isFalse);
    for (final template in [
      'https://anime.test/detail',
      'http://anime.test/@source',
      'https://user:password@anime.test/@source',
      'javascript:@source',
    ]) {
      (raw['searchApiConfig']! as Map)['sourceTemplate'] = template;
      expect(
        () => KazumiRule.parse(jsonEncode(raw)),
        throwsA(isA<RuleFormatException>()),
      );
    }
  });

  test('dalvdm API 9 replay requests the official detail template instead of a 404 ID path', () async {
    // Observed official response: list[0].id=236; /236 returns 404,
    // /index.php/vod/detail/id/236.html returns playlist3 episode links.
    final raw = {
      ...apiRule(),
      'api': '9',
      'name': 'dalvdm',
      'baseURL': 'https://www.sbdl.cc/',
      'searchApiConfig': {
        'request': {
          'url': 'https://www.sbdl.cc/index.php/ajax/suggest',
          'query': {'mid': '1', 'wd': '@keyword'},
        },
        'listPath': r'$.list[*]',
        'namePath': r'$.name',
        'sourcePath': r'$.id',
        'sourceTemplate':
            'https://www.sbdl.cc/index.php/vod/detail/id/@source.html',
      },
      'chapterMode': 'xpath',
      'chapterRoads':
          "//div[starts-with(@id, 'playlist')][contains(@class, 'lists-box')]",
      'chapterResult': ".//a[contains(@href, '/index.php/vod/play/')]",
    };
    final http = FakeHttpClient((request) async {
      final path = Uri.parse(request.url).path;
      return switch (path) {
        '/index.php/ajax/suggest' => const SourceResponse(
          statusCode: 200,
          body: '{"list":[{"id":236,"name":"result"}]}',
        ),
        '/index.php/vod/detail/id/236.html' => const SourceResponse(
          statusCode: 200,
          body:
              '<div id="playlist3" class="tab-pane lists-box fade in">'
              '<div class="listitem"><a href="/index.php/vod/play/id/236/sid/3/nid/1.html">1</a></div>'
              '</div>',
        ),
        _ => const SourceResponse(statusCode: 404, body: ''),
      };
    });
    final source = KazumiSource(
      rule: KazumiRule.parse(jsonEncode(raw)),
      http: http,
    );
    final item = (await source.search('result')).single;
    final chapters = await source.chapters(item);
    expect(
      chapters.single.url,
      'https://www.sbdl.cc/index.php/vod/play/id/236/sid/3/nid/1.html',
    );
    expect(http.requests.map((request) => Uri.parse(request.url).path), [
      '/index.php/ajax/suggest',
      '/index.php/vod/detail/id/236.html',
    ]);
  });

  test('JSONPath脚本/HTTP地址拒绝，跨站重定向不泄漏头，降级拒绝', () async {
    final badPath = apiRule();
    (badPath['searchApiConfig']! as Map)['listPath'] = r'$.data[?(@.secret)]';
    expect(
      () => KazumiRule.parse(jsonEncode(badPath)),
      throwsA(isA<RuleFormatException>()),
    );
    final raw = apiRule();
    final request = ((raw['searchApiConfig']! as Map)['request']! as Map);
    request['headers'] = {
      'Authorization': 'local-fixture-token',
      'Cookie': 'fixture=yes',
    };
    final http = FakeHttpClient(
      (r) async => r.url.contains('anime.test')
          ? const SourceResponse(
              statusCode: 303,
              body: '',
              headers: {'location': 'https://other.test/result'},
            )
          : const SourceResponse(
              statusCode: 200,
              body: '{"data":[{"id":1,"name":"结果"}]}',
            ),
    );
    final source = KazumiSource(
      rule: KazumiRule.parse(jsonEncode(raw)),
      http: http,
    );
    expect((await source.search('作品')).single.remoteId, '1');
    expect(http.requests.last.method, 'GET');
    expect(http.requests.last.body, isNull);
    expect(
      http.requests.last.headers.keys.map((k) => k.toLowerCase()),
      isNot(contains('authorization')),
    );
    expect(
      http.requests.last.headers.keys.map((k) => k.toLowerCase()),
      isNot(contains('cookie')),
    );
    final unsafe = KazumiSource(
      rule: source.rule,
      http: FakeHttpClient(
        (_) async => const SourceResponse(
          statusCode: 302,
          body: '',
          headers: {'location': 'http://unsafe.test'},
        ),
      ),
    );
    await expectLater(unsafe.search('作品'), throwsA(isA<SourceException>()));
  });

  test('same-origin redirects retain explicit auth but cross-origin return never resurrects it', () async {
    final raw = apiRule();
    final request = ((raw['searchApiConfig']! as Map)['request']! as Map);
    request['headers'] = {'Authorization': 'consumer-fixture-token'};
    final http = FakeHttpClient((r) async {
      if (r.url.endsWith('/private/result')) {
        expect(r.headers['Authorization'], 'consumer-fixture-token');
      } else if (r.url.contains('other.test') || r.url.endsWith('/final')) {
        expect(
          r.headers.keys.map((key) => key.toLowerCase()),
          isNot(contains('authorization')),
        );
      }
      if (r.url.endsWith('/search')) {
        return const SourceResponse(
          statusCode: 307,
          body: '',
          headers: {'location': '/private/result'},
        );
      }
      if (r.url.endsWith('/private/result')) {
        return const SourceResponse(
          statusCode: 303,
          body: '',
          headers: {'location': 'https://other.test/redirect'},
        );
      }
      if (r.url.contains('other.test')) {
        return const SourceResponse(
          statusCode: 302,
          body: '',
          headers: {'location': 'https://anime.test/final'},
        );
      }
      return const SourceResponse(
        statusCode: 200,
        body: '{"data":[{"id":1,"name":"result"}]}',
      );
    });
    final source = KazumiSource(
      rule: KazumiRule.parse(jsonEncode(raw)),
      http: http,
    );
    expect((await source.search('query')).single.remoteId, '1');
    expect(http.requests[1].url, 'https://anime.test/private/result');
    expect(http.requests[1].method, 'POST');
    expect(http.requests[1].body, http.requests[0].body);
    for (final request in http.requests.skip(2)) {
      expect(
        request.headers.keys.map((key) => key.toLowerCase()),
        isNot(contains('authorization')),
      );
    }
  });

  test('验证码仅报告人工验证，认证和限流分别呈现，不执行规则脚本', () async {
    final raw = apiRule();
    raw['antiCrawlerConfig'] = {
      'enabled': true,
      'captchaType': 3,
      'captchaScript': 'while(true){}',
      'captchaDetectType': 2,
      'captchaDetectValue': '请人工验证',
    };
    final challenge = KazumiSource(
      rule: KazumiRule.parse(jsonEncode(raw)),
      http: FakeHttpClient(
        (_) async => const SourceResponse(statusCode: 403, body: '请人工验证'),
      ),
    );
    await expectLater(
      challenge.search('作品'),
      throwsA(isA<KazumiVerificationRequired>()),
    );
    for (final entry in {
      401: SourceErrorType.auth,
      429: SourceErrorType.rateLimited,
    }.entries) {
      final source = KazumiSource(
        rule: challenge.rule,
        http: FakeHttpClient(
          (_) async => SourceResponse(statusCode: entry.key, body: 'denied'),
        ),
      );
      await expectLater(
        source.search('作品'),
        throwsA(
          isA<SourceException>().having((e) => e.type, 'type', entry.value),
        ),
      );
    }
  });

  // 以下用例直接加载随包的“真实形态”规则快照，钉住 API 10 的声明格式：
  // bnl(xpath/api)、xzh(api10 纯 XPath)、ciyuancheng(相对播放页)、cyfz(分隔+播放页模板)。
  String realRule(String name) =>
      File('test/fixtures/kazumi_api10/$name.json').readAsStringSync();

  test('API 10 真实规则 bnl：单线路嵌套与 @episodeUrl 播放页', () async {
    final rule = KazumiRule.parse(realRule('bnl'));
    expect(rule.raw['api'], '10');
    expect(rule.descriptor.name, 'bnl');
    final http = FakeHttpClient(
      (r) async => switch (true) {
        _ when r.url.contains('/api/animes/search') => const SourceResponse(
          statusCode: 200,
          body: '{"data":{"list":[{"id":42,"title_cn":"作品"},{"id":43,"title_cn":"作品二"}]}}',
        ),
        _ when r.url.contains('/api/series/by-anime/42') =>
          const SourceResponse(
            statusCode: 200,
            body: '{"data":[{"sort":1,"source_series_id":"s-1"},{"sort":2,"source_series_id":"s-2"}]}',
          ),
        _ => const SourceResponse(statusCode: 404, body: ''),
      },
    );
    final source = KazumiSource(rule: rule, http: http);
    final items = await source.search('海贼 王');
    expect(items.map((i) => i.remoteId), ['42', '43']);
    expect(Uri.parse(http.requests.first.url).queryParameters, {
      'keyword': '海贼 王',
      'page': '1',
    });
    expect(http.requests.first.headers['x-bangumi-app'], 'client');
    final chapters = await source.chapters(items.first);
    expect(chapters.map((c) => c.title), ['1', '2']);
    expect(chapters.map((c) => c.volumeTitle).toSet(), {'播放列表 1'});
    expect(chapters.map((c) => c.url), [
      'https://bangumi.nl/watch/s-1',
      'https://bangumi.nl/watch/s-2',
    ]);
    expect(
      (await source.content(chapters.first)).playSources.single.webPage,
      isTrue,
    );
  });

  test('API 10 真实规则 ciyuancheng：相对播放页按 baseURL 解析', () async {
    final rule = KazumiRule.parse(realRule('ciyuancheng'));
    expect(rule.descriptor.name, 'ciyuancheng');
    final http = FakeHttpClient(
      (r) async => switch (true) {
        _ when r.url.contains('/api/videos/search') => const SourceResponse(
          statusCode: 200,
          body: '{"code":0,"data":{"list":[{"video_id":3861,"title":"作品"}]}}',
        ),
        _ when r.url.contains('/api/videos/3861/sections') =>
          const SourceResponse(
            statusCode: 200,
            body: '{"code":0,"data":{"list":[{"id":1,"title":"第01集"},{"id":2,"title":"第02集"}],"pager":{}}}',
          ),
        _ => const SourceResponse(statusCode: 404, body: ''),
      },
    );
    final source = KazumiSource(rule: rule, http: http);
    final item = (await source.search('作品')).single;
    expect(item.remoteId, '3861');
    expect(Uri.parse(http.requests.first.url).queryParameters['q'], '作品');
    final chapters = await source.chapters(item);
    expect(chapters.map((c) => c.title), ['第01集', '第02集']);
    expect(chapters.map((c) => c.url), [
      'https://www.cycani.org/anime/3861/play/1?from=cychub',
      'https://www.cycani.org/anime/3861/play/2?from=cychub',
    ]);
  });

  test('API 10 相对播放页仍受 HTTPS/凭据边界约束', () {
    for (final bad in [
      'http://www.cycani.org/anime/@source/play/@episodeNumber',
      'https://user:password@www.cycani.org/anime/@source',
      'javascript:alert(1)',
    ]) {
      final raw = jsonDecode(realRule('ciyuancheng')) as Map<String, dynamic>;
      final page = (raw['chapterApiConfig']! as Map)['episodePage']! as Map;
      page['url'] = bad;
      expect(
        () => KazumiRule.parse(jsonEncode(raw)),
        throwsA(isA<RuleFormatException>()),
        reason: bad,
      );
    }
  });

  test('API 10 真实规则 cyfz：分隔线路 + 播放页模板变量', () async {
    final rule = KazumiRule.parse(realRule('cyfz'));
    final http = FakeHttpClient(
      (r) async => switch (true) {
        _ when r.url.contains('ajax/suggest') => const SourceResponse(
          statusCode: 200,
          body: '{"list":[{"id":7,"name":"作品"}]}',
        ),
        _ when r.url.contains('video_detail') => const SourceResponse(
          statusCode: 200,
          body: r'{"data":{"vod_play_from":"线路A$$$线路B","vod_play_url":"第1集$a#第2集$b$$$正片$c"}}',
        ),
        _ => const SourceResponse(statusCode: 404, body: ''),
      },
    );
    final source = KazumiSource(rule: rule, http: http);
    final item = (await source.search('作品')).single;
    final chapters = await source.chapters(item);
    expect(chapters.map((c) => c.volumeTitle), ['线路A', '线路A', '线路B']);
    expect(chapters.map((c) => c.url), [
      'https://www.cyfz.org/vodplay/7-1-1.html',
      'https://www.cyfz.org/vodplay/7-2-1.html',
      'https://www.cyfz.org/vodplay/7-1-2.html',
    ]);
  });

  test('手工导入识别：真实 API 10 规则文本可识别并解析', () {
    for (final name in ['bnl', 'xzh', 'ciyuancheng', 'cyfz']) {
      final text = realRule(name);
      expect(KazumiRule.recognizes(text), isTrue, reason: name);
      final rule = KazumiRule.parse(text);
      expect(rule.descriptor.name, name);
      expect(rule.raw['api'], '10');
      expect(rule.descriptor.type, MediaType.anime);
    }
  });
}
