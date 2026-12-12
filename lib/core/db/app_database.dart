import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:path_provider/path_provider.dart';

import '../models/media_type.dart';
import '../storage/storage_paths.dart';
import 'legacy_category_scopes.dart';
import 'tables.dart';

part 'app_database.g.dart';

/// 应用本地数据库。
///
/// M0 只建立结构，不做查询封装；后续里程碑按需在
/// `lib/features/*/data/` 下补各自的 DAO，避免把业务逻辑堆在这里。
@DriftDatabase(
  tables: <Type>[
    Sources,
    MediaItems,
    Chapters,
    LibraryEntries,
    Categories,
    LibraryCategoryLinks,
    Histories,
    Downloads,
    TrackBinds,
    BackupImportJournals,
    AnimeSourceLinks,
    MangaFeeds,
    MangaUpdates,
    MangaUpdateChapters,
    MangaAutoDownloadIntents,
    MigrationPlans,
    MergedMangaReferences,
    AnimeFollowSyncStates,
    MangaChapterStates,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase()
    : iosDocuments = Platform.isIOS ? getApplicationDocumentsDirectory : null,
      super(driftDatabase(name: 'triomi'));

  /// 供测试注入内存数据库。
  AppDatabase.forTesting(super.executor, {this.iosDocuments});

  /// iOS 容器搬迁后修复 Downloads 路径所需的 Documents 根；其他平台为 null。
  final Future<Directory> Function()? iosDocuments;

  /// 当前结构版本。
  ///
  /// **改表约定**：改表 → 版本号 +1 → `onUpgrade` 增量迁移。
  /// `test/database_migration_test.dart` 用历史库验证数据保留与新功能可用。
  @override
  int get schemaVersion => 19;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (Migrator m) async {
      await m.createAll();
      await _createDownloadIdentityIndex();
    },
    onUpgrade: (Migrator m, int from, int to) async {
      if (from < 2) {
        // v2：作品与章节补 url 列（详情页地址、正文页地址必须持久化）
        await m.addColumn(mediaItems, mediaItems.url);
        await m.addColumn(chapters, chapters.url);
      }
      if (from < 3) {
        await m.createTable(backupImportJournals);
      }
      if (from < 4) {
        await m.createTable(animeSourceLinks);
      }
      if (from < 5) {
        await m.createTable(mangaFeeds);
      }
      if (from < 6) {
        await m.createTable(mangaUpdates);
      }
      if (from == 6) {
        await m.addColumn(mangaUpdates, mangaUpdates.generation);
        await m.addColumn(mangaUpdates, mangaUpdates.notifiedGeneration);
        await customStatement(
          'UPDATE manga_updates SET generation = 1, notified_generation = CASE WHEN notified_at IS NULL OR notified_at < checked_at THEN 0 ELSE 1 END WHERE added > 0',
        );
      }
      if (from < 8) {
        await m.createTable(migrationPlans);
        await m.createTable(mergedMangaReferences);
      }
      if (from < 9) {
        await m.addColumn(categories, categories.hidden);
        await m.addColumn(categories, categories.rulesJson);
      }
      if (from < 10) {
        await transaction(() async {
          await m.addColumn(categories, categories.module);
          await _scopeLegacyCategories();
          // Drift normally advances user_version after onUpgrade returns.
          // Commit v10 with its column/split so a process death in that gap
          // cannot replay ADD COLUMN against an already migrated v9 database.
          await customStatement('PRAGMA user_version = 10');
        });
      }
      if (from < 11) {
        await transaction(() async {
          await m.createTable(animeFollowSyncStates);
          await customStatement('PRAGMA user_version = 11');
        });
      }
      if (from < 12) {
        await transaction(() async {
          await m.addColumn(downloads, downloads.queuePosition);
          await m.addColumn(downloads, downloads.retryCount);
          await m.addColumn(downloads, downloads.retryAt);
          await m.addColumn(downloads, downloads.receivedBytes);
          await m.addColumn(downloads, downloads.totalBytes);
          await m.addColumn(downloads, downloads.completedPages);
          await m.addColumn(downloads, downloads.totalPages);
          await m.addColumn(downloads, downloads.speedBytesPerSecond);
          await customStatement('UPDATE downloads SET queue_position = id');
          await customStatement('PRAGMA user_version = 12');
        });
      }
      if (from < 13) {
        await transaction(() async {
          await m.addColumn(mediaItems, mediaItems.sourceMetadataJson);
          await m.addColumn(chapters, chapters.sourceMetadataJson);
          await customStatement('PRAGMA user_version = 13');
        });
      }
      if (from < 14) {
        await transaction(() async {
          await m.createTable(mangaChapterStates);
          await customStatement('PRAGMA user_version = 14');
        });
      }
      if (from < 16) {
        await transaction(() async {
          if (from < 15) {
            await m.addColumn(histories, histories.mangaPart);
          }
          await m.createTable(mangaUpdateChapters);
          await customStatement('PRAGMA user_version = 16');
        });
      }
      if (from < 17) {
        await transaction(() async {
          await m.addColumn(downloads, downloads.preferredHeight);
          await m.addColumn(downloads, downloads.videoHeight);
          await customStatement('PRAGMA user_version = 17');
        });
      }
      if (from < 18) {
        await transaction(() async {
          await m.createTable(mangaAutoDownloadIntents);
          await _deduplicateDownloads();
          await _createDownloadIdentityIndex();
          await customStatement('PRAGMA user_version = 18');
        });
      }
      if (from < 19) {
        await transaction(() async {
          await m.addColumn(histories, histories.isComplete);
          await m.addColumn(histories, histories.totalUnits);
          await customStatement('PRAGMA user_version = 19');
        });
      }
    },
  );

  Future<void> _createDownloadIdentityIndex() => customStatement('''
    CREATE UNIQUE INDEX IF NOT EXISTS downloads_chapter_identity
    ON downloads (source_id, remote_id, chapter_source_id, chapter_remote_id)
  ''');

  Future<void> _deduplicateDownloads() async {
    final duplicates = await customSelect(
      '''
      SELECT d.* FROM downloads d
      JOIN (SELECT source_id, remote_id, chapter_source_id, chapter_remote_id
            FROM downloads GROUP BY 1, 2, 3, 4 HAVING COUNT(*) > 1) keys
      USING (source_id, remote_id, chapter_source_id, chapter_remote_id)
      ORDER BY d.id
    ''',
      readsFrom: {downloads},
    ).get();
    final keep = <(String, String, String, String), (DownloadRow, int)>{};
    final discard = <int>[];
    for (final data in duplicates) {
      final row = downloads.map(data.data);
      final key = (
        row.sourceId,
        row.remoteId,
        row.chapterSourceId,
        row.chapterRemoteId,
      );
      var rank = 0;
      if (row.path case final path?) {
        // A stale iOS container path still names a live file after the app's
        // Documents root moved, so it must not lose to a higher-progress row
        // whose file is gone.
        final located = await locateStoredMedia(
          path,
          iosDocuments: iosDocuments,
        );
        rank = switch (located.state) {
          // Completed manga/local-comic downloads record a directory, so an
          // existing directory is as strong as a completed file.
          StoredMediaState.readable || StoredMediaState.directory =>
            row.status == 'done' ? 3 : 2,
          // Keep unverifiable candidates: removable storage may be offline and
          // an iOS container path is repaired at read time.
          StoredMediaState.unreachable || StoredMediaState.relocatable => 1,
          StoredMediaState.missing => 0,
        };
      }
      final previous = keep[key];
      if (previous == null ||
          rank > previous.$2 ||
          rank == previous.$2 && row.progress > previous.$1.progress) {
        if (previous != null) discard.add(previous.$1.id);
        keep[key] = (row, rank);
      } else {
        discard.add(row.id);
      }
    }
    await batch((b) {
      for (final id in discard) {
        b.deleteWhere(downloads, (row) => row.id.equals(id));
      }
    });
  }

  Future<void> _scopeLegacyCategories() async {
    final definitions = await (select(
      categories,
    )..orderBy([(t) => OrderingTerm.asc(t.id)])).get();
    final links = await select(libraryCategoryLinks).get();
    final scopes = LegacyCategoryScopes(
      library: [
        for (final row in await select(libraryEntries).get()) row.toJson(),
      ],
      items: [for (final row in await select(mediaItems).get()) row.toJson()],
      links: [for (final row in links) row.toJson()],
    );
    final mapping = <int, Map<MediaType, int>>{};
    for (final category in definitions) {
      // The new column's default is not an old ownership declaration.
      final legacy = category.toJson()..remove('module');
      final modules = scopes.modulesFor(legacy);
      final ids = mapping[category.id] = {};
      for (final module in modules) {
        if (ids.isEmpty) {
          ids[module] = category.id;
          await (update(categories)..where((t) => t.id.equals(category.id)))
              .write(CategoriesCompanion(module: Value(module.name)));
        } else {
          ids[module] = await into(categories).insert(
            CategoriesCompanion.insert(
              name: category.name,
              module: Value(module.name),
              sortIndex: Value(category.sortIndex),
              hidden: Value(category.hidden),
              rulesJson: Value(category.rulesJson),
            ),
          );
        }
      }
    }
    for (final link in links) {
      final target = mapping[link.categoryId]?[scopes.moduleFor(link.toJson())];
      if (target == null || target == link.categoryId) continue;
      await (update(libraryCategoryLinks)..where(
            (t) =>
                t.sourceId.equals(link.sourceId) &
                t.remoteId.equals(link.remoteId) &
                t.categoryId.equals(link.categoryId),
          ))
          .write(LibraryCategoryLinksCompanion(categoryId: Value(target)));
    }
  }
}
