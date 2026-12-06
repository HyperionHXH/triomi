import 'dart:async';

import 'package:drift/drift.dart' show BooleanExpressionOperators;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:triomi/core/db/app_database.dart';
import 'package:triomi/core/db/database_provider.dart';
import 'package:triomi/core/models/chapter.dart';
import 'package:triomi/core/models/media_item.dart';
import 'package:triomi/core/models/media_type.dart';
import 'package:triomi/core/models/source_descriptor.dart';
import 'package:triomi/core/source/source_api.dart';
import 'package:triomi/core/source/source_providers.dart';
import 'package:triomi/core/source/source_registry.dart';
import 'package:triomi/features/detail/anime_source_sheet.dart';
import 'package:triomi/features/library/data/anime_identity_repository.dart';

import 'fixtures/test_database.dart';

const item = MediaItem(
  sourceId: 'metadata',
  remoteId: '1',
  type: MediaType.anime,
  title: '原名',
  url: 'https://example.test/1',
);

class TestSource implements SearchProvider, DetailProvider, ContentProvider {
  TestSource(this.id, this.searcher, {this.playable = true});
  final String id;
  final Future<List<MediaItem>> Function(String) searcher;
  final bool playable;
  @override
  SourceDescriptor get descriptor => SourceDescriptor(
    id: id,
    name: id,
    type: MediaType.anime,
    kind: SourceKind.plugin,
    capabilities: {
      SourceCapability.search,
      SourceCapability.detail,
      if (playable) SourceCapability.content,
    },
  );
  @override
  bool get isReady => true;
  @override
  Future<List<MediaItem>> search(String keyword, {int page = 1}) =>
      searcher(keyword);
  @override
  Future<MediaItem> detail(MediaItem item) async => item;
  @override
  Future<List<Chapter>> chapters(MediaItem item) async => [];
  @override
  Future<ChapterContent> content(Chapter chapter) => throw UnimplementedError();
  MediaItem result(String title) => MediaItem(
    sourceId: id,
    remoteId: title,
    type: MediaType.anime,
    title: title,
    url: 'https://example.test/$title',
  );
}

late AppDatabase testDb;

SourceRegistrySnapshot _snapshot(List<(TestSource, bool)> sources) =>
    SourceRegistrySnapshot(
      entries: [
        for (final (source, enabled) in sources)
          SourceEntry(
            descriptor: source.descriptor,
            source: source,
            enabled: enabled,
          ),
      ],
      failures: const [],
    );

class StubSources extends SourceRegistryController {
  StubSources(this.snapshot);
  SourceRegistrySnapshot snapshot;
  @override
  Future<SourceRegistrySnapshot> build() async => snapshot;

  void replace(SourceRegistrySnapshot next) {
    snapshot = next;
    state = AsyncValue.data(next);
  }
}

Widget _app(
  List<(TestSource, bool)> sources,
  Widget home, {
  StubSources? controller,
}) => ProviderScope(
  overrides: [
    databaseProvider.overrideWithValue(testDb),
    sourcesProvider.overrideWith(
      () => controller ?? StubSources(_snapshot(sources)),
    ),
  ],
  child: MaterialApp(home: home),
);

Widget harness(List<(TestSource, bool)> sources, {StubSources? controller}) =>
    _app(
      sources,
      const Scaffold(body: AnimeSourceSheet(item: item)),
      controller: controller,
    );

Widget pickerHarness(
  List<(TestSource, bool)> sources, {
  StubSources? controller,
  required ValueChanged<MediaItem?> onSelected,
}) => _app(
  sources,
  Scaffold(
    body: Builder(
      builder: (context) => TextButton(
        onPressed: () async {
          onSelected(await showAnimeSources(context, item));
        },
        child: const Text('打开来源'),
      ),
    ),
  ),
  controller: controller,
);

Future<void> pumpUntil(
  WidgetTester tester,
  bool Function() complete, {
  int attempts = 300,
}) async {
  for (var attempt = 0; attempt < attempts && !complete(); attempt++) {
    await tester.pump(const Duration(milliseconds: 10));
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 1)),
    );
  }
  expect(complete(), isTrue);
}

void main() {
  setUp(() => testDb = openTestDatabase());
  tearDown(() async {
    await testDb.close();
  });
  testWidgets('只搜索已启用播放来源，单站失败不丢失其他站结果', (tester) async {
    late TestSource good;
    good = TestSource('可用站', (_) async => [good.result('匹配作品')]);
    var excludedRequests = 0;
    final disabled = TestSource('停用站', (_) async {
      excludedRequests++;
      return [];
    });
    final metadata = TestSource('资料站', (_) async {
      excludedRequests++;
      return [];
    }, playable: false);
    final failed = TestSource('失败站', (_) async => throw StateError('offline'));
    await tester.pumpWidget(
      harness([
        (good, true),
        (failed, true),
        (disabled, false),
        (metadata, true),
      ]),
    );
    await tester.pumpAndSettle();
    expect(find.text('匹配作品'), findsOneWidget);
    expect(find.textContaining('offline'), findsOneWidget);
    expect(excludedRequests, 0);
    expect(find.text('停用站'), findsNothing);
    expect(find.text('资料站'), findsNothing);
  });

  testWidgets('选择站点作品直接保存恢复身份，不再显示额外关联确认', (tester) async {
    late TestSource source;
    source = TestSource('站点', (_) async => [source.result('第二季候选')]);
    await tester.pumpWidget(harness([(source, true)]));
    await tester.pumpAndSettle();
    final repo = AnimeIdentityRepository(testDb);
    expect(await repo.subjectFor(source.result('第二季候选')), isNull);
    await tester.tap(find.text('第二季候选'));
    await tester.pumpAndSettle();
    expect(
      (await repo.subjectFor(source.result('第二季候选')))!.remoteId,
      item.remoteId,
    );
  });

  testWidgets('改名搜索忽略旧请求的晚到结果', (tester) async {
    final old = Completer<List<MediaItem>>();
    late TestSource source;
    source = TestSource(
      '站点',
      (query) =>
          query == '原名' ? old.future : Future.value([source.result('新匹配')]),
    );
    await tester.pumpWidget(harness([(source, true)]));
    await tester.pump();
    await tester.enterText(find.byType(TextField), '别名');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump();
    expect(find.text('新匹配'), findsOneWidget);
    old.complete([source.result('过期匹配')]);
    await tester.pumpAndSettle();
    expect(find.text('过期匹配'), findsNothing);
    expect(find.text('新匹配'), findsOneWidget);
  });

  testWidgets('每站前三条和展开收起保留所有候选', (tester) async {
    late TestSource source;
    source = TestSource(
      '站点',
      (_) async => [for (var i = 1; i <= 6; i++) source.result('候选$i')],
    );
    await tester.pumpWidget(harness([(source, true)]));
    await tester.pumpAndSettle();
    expect(find.text('候选1'), findsOneWidget);
    expect(find.text('候选4'), findsNothing);
    await tester.ensureVisible(find.text('展开全部 6 个结果'));
    await tester.tap(find.text('展开全部 6 个结果'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('候选6'),
      100,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text('候选6'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('收起结果'),
      100,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(find.text('收起结果'));
    await tester.pumpAndSettle();
    expect(find.text('候选4'), findsNothing);
  });

  testWidgets('已移除、停用或已删除作品的最近候选不显示，身份记录保留', (tester) async {
    late TestSource available;
    available = TestSource('可用站', (_) async => [available.result('可用候选')]);
    final removed = TestSource('移除站', (_) async => []);
    final disabled = TestSource('停用站', (_) async => []);
    final missing = TestSource('缺作品站', (_) async => []);
    final repo = AnimeIdentityRepository(testDb);
    await repo.confirm(item, available.result('可用作品'));
    await repo.confirm(item, missing.result('已删除作品'));
    await repo.confirm(item, disabled.result('停用作品'));
    await repo.confirm(item, removed.result('移除作品'));
    await (testDb.delete(testDb.mediaItems)..where(
          (t) => t.sourceId.equals(missing.id) & t.remoteId.equals('已删除作品'),
        ))
        .go();
    await tester.pumpWidget(
      harness([(available, true), (missing, true), (disabled, false)]),
    );
    await tester.pumpAndSettle();
    expect(find.text('最近使用 · 可用作品'), findsOneWidget);
    expect(find.textContaining('已删除作品'), findsNothing);
    expect(find.textContaining('停用作品'), findsNothing);
    expect(find.textContaining('移除作品'), findsNothing);
    expect(find.textContaining('来源已停用或移除'), findsNothing);
    expect(
      (await repo.links(item)).map((link) => link.sourceId),
      containsAll([available.id, missing.id, disabled.id, removed.id]),
    );
  });

  testWidgets('选择前重新核对来源，停用后不返回也不写入关联', (tester) async {
    late TestSource source;
    source = TestSource('站点', (_) async => [source.result('候选')]);
    final repo = AnimeIdentityRepository(testDb);
    await repo.confirm(item, source.result('最近作品'));
    final controller = StubSources(_snapshot([(source, true)]));
    MediaItem? selected;
    await tester.pumpWidget(
      pickerHarness(
        [(source, true)],
        controller: controller,
        onSelected: (value) => selected = value,
      ),
    );
    await tester.tap(find.text('打开来源'));
    await tester.pumpAndSettle();
    expect(find.text('最近使用 · 最近作品'), findsOneWidget);
    controller.replace(_snapshot([(source, false)]));
    await tester.tap(find.text('最近使用 · 最近作品'));
    await tester.pump();
    expect(find.textContaining('此播放来源已停用'), findsOneWidget);
    expect(selected, isNull);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    expect(selected, isNull);
  });

  testWidgets('选择最近候选返回作品并保留来源关联', (tester) async {
    late TestSource source;
    source = TestSource('站点', (_) async => [source.result('候选')]);
    final repo = AnimeIdentityRepository(testDb);
    await repo.confirm(item, source.result('最近作品'));
    MediaItem? selected;
    await tester.pumpWidget(
      pickerHarness([(source, true)], onSelected: (value) => selected = value),
    );
    await tester.tap(find.text('打开来源'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('最近使用 · 最近作品'));
    await pumpUntil(tester, () => selected != null);
    expect(selected?.sourceId, source.id);
    expect(selected?.remoteId, '最近作品');
    expect((await repo.links(item)).single.sourceId, source.id);
  });

  testWidgets('已返回来源不等待慢站，慢站结束后清除等待状态', (tester) async {
    final slow = Completer<List<MediaItem>>();
    late TestSource fast;
    fast = TestSource('快站', (_) async => [fast.result('快匹配')]);
    final slowSource = TestSource('慢站', (_) => slow.future);
    await tester.pumpWidget(harness([(fast, true), (slowSource, true)]));
    await pumpUntil(tester, () => find.text('快匹配').evaluate().isNotEmpty);
    expect(find.text('正在搜索…'), findsOneWidget);
    slow.complete([slowSource.result('慢匹配')]);
    await tester.pumpAndSettle();
    expect(find.text('慢匹配'), findsOneWidget);
    expect(find.text('正在搜索…'), findsNothing);
  });

  testWidgets('慢站占满并发时排队来源保持排队，慢站超时后仍会搜索', (tester) async {
    tester.view.physicalSize = const Size(800, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final hangs = <Completer<List<MediaItem>>>[];
    final sources = <TestSource>[];
    for (var index = 1; index <= 4; index++) {
      final hang = Completer<List<MediaItem>>();
      hangs.add(hang);
      sources.add(TestSource('慢站$index', (_) => hang.future));
    }
    late TestSource queued;
    queued = TestSource('排队站', (_) async => [queued.result('排队匹配')]);
    await tester.pumpWidget(
      harness([for (final source in sources) (source, true), (queued, true)]),
    );
    await pumpUntil(tester, () => find.text('排队中…').evaluate().isNotEmpty);
    expect(find.text('正在搜索…'), findsNWidgets(4));
    await tester.pump(const Duration(seconds: 31));
    await pumpUntil(tester, () => find.text('排队匹配').evaluate().isNotEmpty);
    expect(find.textContaining('搜索来源超时'), findsNWidgets(4));
    expect(find.text('排队中…'), findsNothing);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    for (final hang in hangs) {
      if (!hang.isCompleted) hang.complete([]);
    }
    await tester.pump();
  });

  testWidgets('重试沿用有效关键词，显式全局搜索覆盖保存别名并忽略旧结果', (tester) async {
    final old = Completer<List<MediaItem>>();
    final queries = <String>[];
    late TestSource source;
    source = TestSource('站点', (query) {
      queries.add(query);
      return query == '旧别名'
          ? old.future
          : Future.value([source.result('匹配 $query')]);
    });
    await AnimeIdentityRepository(testDb).saveAlias(item, source.id, '旧别名');
    await tester.pumpWidget(harness([(source, true)]));
    await pumpUntil(tester, () => find.text('正在搜索…').evaluate().isNotEmpty);
    expect(queries, ['旧别名']);
    expect(find.text('正在搜索…'), findsOneWidget);

    await tester.enterText(find.byType(TextField), '新关键词');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await pumpUntil(tester, () => find.text('匹配 新关键词').evaluate().isNotEmpty);
    expect(queries, ['旧别名', '新关键词']);
    old.complete([source.result('过期匹配')]);
    await tester.pumpAndSettle();
    expect(find.text('过期匹配'), findsNothing);
    expect(find.text('匹配 新关键词'), findsOneWidget);

    await tester.tap(find.byTooltip('重试此来源'));
    await pumpUntil(tester, () => queries.length == 3);
    expect(queries.last, '新关键词');
    await tester.pumpAndSettle();
  });
}
