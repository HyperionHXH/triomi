import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:triomi/core/db/database_provider.dart';
import 'package:triomi/core/models/chapter.dart';
import 'package:triomi/core/models/media_item.dart';
import 'package:triomi/core/models/media_type.dart';
import 'package:triomi/core/router/app_router.dart';
import 'package:triomi/core/source/source_providers.dart';
import 'package:triomi/core/source/source_registry.dart';
import 'package:triomi/features/downloads/data/download_providers.dart';
import 'package:triomi/features/downloads/data/download_repository.dart';
import 'package:triomi/features/history/history_page.dart';
import 'package:triomi/features/library/data/anime_identity_repository.dart';
import 'package:triomi/features/library/data/library_repository.dart';
import 'package:triomi/features/library/data/reading_progress.dart';
import 'package:triomi/features/novel/reader/novel_reader_page.dart';
import 'package:triomi/features/player/player_page.dart';
import 'package:triomi/features/reader/manga_reader_page.dart';

import 'fixtures/test_database.dart';

class _NoSources extends SourceRegistryController {
  @override
  Future<SourceRegistrySnapshot> build() async =>
      const SourceRegistrySnapshot(entries: [], failures: []);
}

class _HistoryDownloads extends DownloadRepository {
  _HistoryDownloads(super.db);

  bool hasSecond = true;
  bool hasMissing = false;

  @override
  Future<String?> localVideoPath(
    String sourceId,
    String remoteId,
    String chapterRemoteId, {
    String? chapterSourceId,
  }) async =>
      sourceId == 'test-source' &&
          ((hasSecond && chapterRemoteId == 'second') ||
              (hasMissing && chapterRemoteId == 'missing'))
      ? 'downloaded.mp4'
      : null;
}

void main() {
  for (final type in MediaType.values) {
    testWidgets('${type.name} history opens only the recorded chapter', (
      tester,
    ) async {
      final db = openTestDatabase();
      final library = LibraryRepository(db);
      final downloads = _HistoryDownloads(db);
      const sourceId = 'test-source';
      final item = MediaItem(
        sourceId: sourceId,
        remoteId: 'work',
        type: type,
        title: 'Work',
      );
      const first = Chapter(
        sourceId: sourceId,
        remoteId: 'first',
        title: 'First',
      );
      const second = Chapter(
        sourceId: sourceId,
        remoteId: 'second',
        title: 'Second',
        sortIndex: 1,
      );
      const missing = Chapter(
        sourceId: sourceId,
        remoteId: 'missing',
        title: 'Missing',
      );
      await tester.runAsync(() async {
        await library.cacheItem(item);
        if (type == MediaType.anime) {
          await AnimeIdentityRepository(db).confirm(
            const MediaItem(
              sourceId: 'bangumi-anime',
              remoteId: '42',
              type: MediaType.anime,
              title: 'Bangumi work',
            ),
            item,
          );
        }
        await library.recordHistory(
          sourceId: sourceId,
          remoteId: 'work',
          chapter: missing,
          position: 1425,
        );
        await library.recordHistory(
          sourceId: sourceId,
          remoteId: 'work',
          chapter: second,
          position: 3710,
        );
        await library.saveChapters(
          itemSourceId: sourceId,
          itemRemoteId: 'work',
          chapters: [first, second],
        );
      });
      final destination = switch (type) {
        MediaType.anime => AppRoutes.player,
        MediaType.manga => AppRoutes.reader,
        MediaType.novel => AppRoutes.novelReader,
      };
      final router = GoRouter(
        routes: [
          GoRoute(
            path: '/',
            builder: (_, _) => HistoryPage(type: type),
          ),
          GoRoute(
            path: destination,
            builder: (_, state) {
              final selected = switch (state.extra) {
                PlayerArgs(:final chapters, :final initialIndex) =>
                  chapters[initialIndex],
                MangaReaderArgs(:final chapters, :final initialIndex) =>
                  chapters[initialIndex],
                NovelReaderArgs(:final chapters, :final initialIndex) =>
                  chapters[initialIndex],
                _ => throw StateError('Missing reader args'),
              };
              return Scaffold(
                body: Text('Opened ${selected.sourceId}/${selected.remoteId}'),
              );
            },
          ),
          GoRoute(
            path: '/${type.name}/detail',
            builder: (_, state) => Scaffold(
              body: Text('${(state.extra! as MediaItem).title} detail'),
            ),
          ),
        ],
      );
      addTearDown(() async {
        await tester.pumpWidget(const SizedBox.shrink());
        router.dispose();
        await tester.runAsync(db.close);
      });
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            databaseProvider.overrideWithValue(db),
            sourcesProvider.overrideWith(_NoSources.new),
            downloadRepositoryProvider.overrideWithValue(downloads),
            // 进度流只影响标题淡化与进度文案；这里用内存库的 HistoryView。
            readingProgressProvider.overrideWith(
              (ref) => Stream.value(
                const <
                  (String, String, String, String),
                  ChapterReadingProgress
                >{},
              ),
            ),
          ],
          child: MaterialApp.router(routerConfig: router),
        ),
      );
      Future<void> settle() async {
        for (var i = 0; i < 10; i++) {
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 15)),
          );
          await tester.pump(const Duration(milliseconds: 60));
        }
      }

      await settle();
      final action = find.byTooltip(type == MediaType.anime ? '继续观看' : '继续阅读');
      expect(action, findsNWidgets(2));
      if (type == MediaType.anime) {
        expect(find.textContaining('已观看 1:01:50'), findsOneWidget);
        expect(find.textContaining('已观看 23:45'), findsOneWidget);
      }
      await tester.tap(action.first);
      await settle();
      expect(find.text('Opened test-source/second'), findsOneWidget);
      router.pop();
      await settle();
      if (type == MediaType.anime) {
        downloads.hasSecond = false;
        await tester.tap(action.first);
        await settle();
        expect(find.text('Bangumi work detail'), findsOneWidget);
        router.pop();
        await settle();
        downloads.hasMissing = true;
        await tester.tap(action.last);
        await settle();
        expect(find.text('Opened test-source/missing'), findsOneWidget);
        router.pop();
        await settle();
        downloads.hasMissing = false;
      }
      await tester.tap(action.last);
      await settle();
      expect(
        find.text(
          type == MediaType.anime ? 'Bangumi work detail' : 'Work detail',
        ),
        findsOneWidget,
      );
    });
  }
}
