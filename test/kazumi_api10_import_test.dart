import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:triomi/core/source/http_client.dart';
import 'package:triomi/core/source/kazumi_source.dart';
import 'package:triomi/core/source/source_registry.dart';
import 'package:triomi/core/source/source_repository.dart';

import 'fixtures/fake_http_client.dart';
import 'fixtures/test_database.dart';

String _realRule(String name) =>
    File('test/fixtures/kazumi_api10/$name.json').readAsStringSync();

/// 手工导入（粘贴规则文本）走的是 KazumiRule.recognizes + parse 这条路径：
/// 这里用真实形态的 API 10 规则（bnl / ciyuancheng）确认能落库、能重新加载，
/// 且相对播放页在重新加载后仍按站点 HTTPS 基址解析。
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('手工导入真实 API 10 规则可持久化并重新加载为可播放来源', () async {
    final db = openTestDatabase();
    addTearDown(db.close);
    final http = FakeHttpClient(
      (r) async => switch (true) {
        _ when r.url.contains('/api/animes/search') => const SourceResponse(
          statusCode: 200,
          body: '{"data":{"list":[{"id":42,"title_cn":"作品"}]}}',
        ),
        _ when r.url.contains('/api/series/by-anime/42') =>
          const SourceResponse(
            statusCode: 200,
            body: '{"data":[{"sort":1,"source_series_id":"s-1"}]}',
          ),
        _ when r.url.contains('/api/videos/search') => const SourceResponse(
          statusCode: 200,
          body: '{"code":0,"data":{"list":[{"video_id":3861,"title":"作品"}]}}',
        ),
        _ when r.url.contains('/api/videos/3861/sections') =>
          const SourceResponse(
            statusCode: 200,
            body: '{"code":0,"data":{"list":[{"id":1,"title":"第01集"}],"pager":{}}}',
          ),
        _ => const SourceResponse(statusCode: 404, body: ''),
      },
    );
    final registry = SourceRegistry(
      repository: SourceRepository(db),
      http: http,
    );
    addTearDown(registry.dispose);

    final bnl = await registry.importFromText(_realRule('bnl'));
    final ciyuancheng = await registry.importFromText(_realRule('ciyuancheng'));
    expect(bnl.name, 'bnl');
    expect(ciyuancheng.name, 'ciyuancheng');

    final snapshot = await registry.load();
    expect(snapshot.failures, isEmpty);
    final sources = {
      for (final entry in snapshot.manageableEntries)
        entry.descriptor.name: entry.source,
    };
    expect(sources.keys, containsAll(['bnl', 'ciyuancheng']));

    final cyc = sources['ciyuancheng']! as KazumiSource;
    final item = (await cyc.search('作品')).single;
    final chapters = await cyc.chapters(item);
    expect(
      chapters.single.url,
      'https://www.cycani.org/anime/3861/play/1?from=cychub',
    );
  });
}
