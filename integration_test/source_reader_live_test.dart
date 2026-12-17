// Start tools/dev_fixture_server.py and pass its loopback sample URL with
// --dart-define=TRIOMI_SAMPLE_URL=... (adb reverse on Android).
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:integration_test/integration_test.dart';
import 'package:media_kit/media_kit.dart';
import 'package:triomi/core/db/database_provider.dart';
import 'package:triomi/core/models/chapter.dart';
import 'package:triomi/core/models/media_item.dart';
import 'package:triomi/core/models/media_type.dart';
import 'package:triomi/core/models/source_descriptor.dart';
import 'package:triomi/core/router/app_router.dart';
import 'package:triomi/core/source/source_api.dart';
import 'package:triomi/core/source/source_providers.dart';
import 'package:triomi/core/source/source_registry.dart';
import 'package:triomi/core/storage/preferences.dart';
import 'package:triomi/core/storage/secure_store.dart';
import 'package:triomi/core/theme/app_theme.dart';
import 'package:triomi/features/novel/local/local_novel_format.dart';
import 'package:triomi/features/novel/local/local_novel_library.dart';
import 'package:triomi/features/novel/reader/novel_reader_page.dart';
import 'package:triomi/features/player/player_interaction_surface.dart';
import 'package:triomi/features/player/player_page.dart';
import 'package:triomi/features/settings/app_update_page.dart';
import 'package:triomi/features/settings/app_update_service.dart';

import '../test/fixtures/fake_preferences.dart';
import '../test/fixtures/test_database.dart';

const _sample = String.fromEnvironment(
  'TRIOMI_SAMPLE_URL',
  defaultValue: String.fromEnvironment('TRIOMI_VIDEO_URL'),
);

class _Station extends ContentSource
    implements SearchProvider, DetailProvider, ContentProvider {
  _Station(this.id);
  final String id;
  final opened = <String>[];
  @override
  SourceDescriptor get descriptor => SourceDescriptor(
    id: id,
    name: id,
    type: MediaType.anime,
    kind: SourceKind.plugin,
    capabilities: const {
      SourceCapability.search,
      SourceCapability.detail,
      SourceCapability.content,
    },
  );
  MediaItem get item => MediaItem(
    sourceId: id,
    remoteId: 'show',
    title: '海边 · $id',
    type: MediaType.anime,
  );
  @override
  Future<List<MediaItem>> search(String keyword, {int page = 1}) async =>
      id == 'B' ? [item] : [];
  @override
  Future<MediaItem> detail(MediaItem item) async => item;
  @override
  Future<List<Chapter>> chapters(MediaItem item) async => [
    for (final label in ['第1集', '第7集 · 总集篇', '第7集'])
      Chapter(sourceId: id, remoteId: '$id-$label', title: label),
  ];
  @override
  Future<ChapterContent> content(Chapter chapter) async {
    opened.add(chapter.remoteId);
    return const ChapterContent(
      playSources: [PlaySource(name: 'MP4', url: _sample)],
    );
  }
}

class _Stations extends SourceRegistryController {
  _Stations(this.stations);
  final List<_Station> stations;
  @override
  Future<SourceRegistrySnapshot> build() async => SourceRegistrySnapshot(
    entries: [
      for (final s in stations)
        SourceEntry(descriptor: s.descriptor, source: s, enabled: true),
    ],
    failures: const [],
  );
}

// Side-by-side Android builds append a suffix not present in the release tag.
class _TrialUpdate extends AppUpdateService {
  @override
  Future<AppUpdateInfo> current() async {
    final info = await super.current();
    if (!info.version.endsWith('-reader-trial')) return info;
    return AppUpdateInfo(
      packageName: info.packageName,
      versionCode: info.versionCode,
      version: info.version.split('-').first,
      sha256: info.sha256,
      platform: info.platform,
      androidAbis: info.androidAbis,
      signerSha256: info.signerSha256,
    );
  }
}

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  binding.allTestsPassed.future.then(
    (ok) => debugPrint('TRIOMI_NATIVE_RESULT=$ok'),
  );
  testWidgets(
    'bundled release notes, offline return and native same-media switch',
    (tester) async {
      if (Platform.isWindows) MediaKit.ensureInitialized();
      final db = openTestDatabase();
      final a = _Station('A'), b = _Station('B');
      final scope = ProviderContainer(
        overrides: [
          databaseProvider.overrideWithValue(db),
          preferencesProvider.overrideWithValue(memoryPreferences()),
          secureStoreProvider.overrideWithValue(MemorySecureStore()),
          sourcesProvider.overrideWith(() => _Stations([a, b])),
        ],
      );
      final dir = await Directory.systemTemp.createTemp('triomi-search-');
      final args = PlayerArgs(
        item: a.item,
        chapters: await a.chapters(a.item),
        initialIndex: 2,
      );
      final router = GoRouter(
        initialLocation: AppRoutes.player,
        routes: [
          GoRoute(
            path: AppRoutes.player,
            builder: (_, state) => PlayerPage(
              key: ObjectKey(state.extra),
              args: state.extra as PlayerArgs? ?? args,
            ),
          ),
        ],
      );
      Future<void> show(Widget child) => tester.pumpWidget(
        UncontrolledProviderScope(container: scope, child: child),
      );
      Future<void> until(String label, bool Function() condition) async {
        for (var i = 0; i < 200 && !condition(); i++) {
          await tester.pump(const Duration(milliseconds: 50));
        }
        expect(condition(), isTrue, reason: label);
      }

      Future<void> tap(Finder finder) async {
        await until(
          '$finder',
          () => finder.hitTestable().evaluate().length == 1,
        );
        await tester.tap(finder.hitTestable());
        await tester.pumpAndSettle();
      }

      try {
        final version = (await rootBundle.loadString('assets/release_notes.md'))
            .split('\n')
            .first
            .trim()
            .substring(2);
        await show(
          MaterialApp(
            theme: AppTheme.light(),
            home: AppUpdatePage(service: _TrialUpdate()),
          ),
        );
        await until(
          'installed notes $version',
          () => find.text('本版更新').evaluate().isNotEmpty,
        );
        final notesButton = find.widgetWithText(TextButton, '完整本版说明');
        await until(
          'notes enabled',
          () =>
              notesButton.evaluate().isNotEmpty &&
              tester.widget<TextButton>(notesButton).enabled,
        );
        await tester.ensureVisible(notesButton);
        await tester.pumpAndSettle();
        await tap(notesButton);
        expect(find.text('$version · 更新说明'), findsOneWidget);
        expect(
          tester.widget<SelectableText>(find.byType(SelectableText).first).data,
          contains('• '),
        );
        await tap(find.text('关闭'));
        debugPrint('TRIOMI_NATIVE_NOTES=$version');
        final file = await File('${dir.path}/book.txt')
            .writeAsString('第一章 启程\n\n白帆离港。\n\n第二章 抵达\n\n灯塔旁是回程的渡船。');
        final meta = await LocalNovelParser.inspect(
          file,
          displayName: 'book.txt',
          format: LocalNovelFormat.txt,
        );
        final book = LocalNovelBook('a' * 64, file, LocalNovelFormat.txt, meta);
        await show(
          MaterialApp(
            key: UniqueKey(),
            theme: AppTheme.light(),
            home: NovelReaderPage(
              args: NovelReaderArgs(
                item: MediaItem(
                  sourceId: localNovelSourceId,
                  remoteId: book.id,
                  type: MediaType.novel,
                  title: '海边',
                ),
                chapters: book.chapters,
                initialIndex: 0,
                localBook: book,
              ),
            ),
          ),
        );
        final start = find.textContaining('白帆离港');
        await until('TXT start', () => start.evaluate().isNotEmpty);
        await tester.tapAt(tester.getCenter(find.byType(NovelReaderPage)));
        await tester.pumpAndSettle();
        await tap(find.byTooltip('搜索'));
        await tester.enterText(find.byType(TextField), '渡船');
        await until(
          'offline result',
          () => find.text('其他章节正文').evaluate().isNotEmpty,
        );
        await tester.pumpAndSettle();
        await tap(
          find.descendant(
            of: find.byType(Dialog),
            matching: find.byType(ListTile),
          ),
        );
        await until(
          'jump to chapter 2',
          () =>
              find.textContaining('灯塔旁').evaluate().isNotEmpty &&
              start.evaluate().isEmpty,
        );
        await tap(find.text('返回原处'));
        await until(
          'return to chapter 1',
          () =>
              start.evaluate().isNotEmpty &&
              find.text('返回原处').evaluate().isEmpty,
        );
        debugPrint('TRIOMI_NATIVE_TXT=1-2-1');
        await show(
          MaterialApp.router(theme: AppTheme.light(), routerConfig: router),
        );
        final surfaces = find.byType(PlayerInteractionSurface);
        PlayerInteractionSurface? active() => surfaces.evaluate().length == 1
            ? tester.widget<PlayerInteractionSurface>(surfaces)
            : null;
        await until(
          'native decoder A',
          () =>
              active()?.enabled == true &&
              active()!.position.inMilliseconds > 1100,
        );
        await tester.tap(find.byTooltip('暂停'));
        await tester.pump(const Duration(milliseconds: 350));
        final position = active()!.position;
        expect(position.inMilliseconds, greaterThan(1000));
        final change = find.byTooltip('更换来源');
        if (change.hitTestable().evaluate().isEmpty) {
          await tester.tap(find.byTooltip('剧集'));
          await tester.pump(const Duration(milliseconds: 450));
        }
        await until(
          'source picker',
          () => change.hitTestable().evaluate().isNotEmpty,
        );
        await tester.tap(change.hitTestable());
        final candidate = find.text('海边 · B');
        await until(
          'station B',
          () => candidate.hitTestable().evaluate().isNotEmpty,
        );
        await tester.pump(const Duration(milliseconds: 400));
        await tester.tap(candidate.hitTestable());
        await until(
          'native decoder B',
          () =>
              b.opened.isNotEmpty &&
              active()?.enabled == true &&
              active()!.duration.inSeconds >= 5 &&
              find.byType(PlayerPage).evaluate().length == 1 &&
              tester
                      .widget<PlayerPage>(find.byType(PlayerPage))
                      .args
                      .item
                      .sourceId ==
                  'B',
        );
        expect(b.opened, ['B-第7集']);
        final resumed = active()!.position;
        expect(
          resumed.inMilliseconds,
          greaterThanOrEqualTo(position.inMilliseconds - 350),
        );
        await until(
          'B advances',
          () =>
              active()!.position > resumed + const Duration(milliseconds: 250),
        );
        debugPrint(
          'TRIOMI_NATIVE_VIDEO=7:${position.inMilliseconds}->${resumed.inMilliseconds}',
        );
      } finally {
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump(const Duration(milliseconds: 350));
        router.dispose();
        scope.dispose();
        await db.close();
        await dir.delete(recursive: true);
      }
    },
    skip: _sample.isEmpty,
  );
}
