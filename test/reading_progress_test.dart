import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/sqlite3.dart' as sqlite3;
import 'package:triomi/core/backup/backup_service.dart';
import 'package:triomi/core/db/app_database.dart';
import 'package:triomi/core/models/chapter.dart';
import 'package:triomi/core/models/media_item.dart';
import 'package:triomi/core/models/media_type.dart';
import 'package:triomi/features/library/data/library_repository.dart';
import 'package:triomi/features/library/data/reading_progress.dart';

import 'fixtures/backup_bytes.dart';
import 'fixtures/fake_http_client.dart';
import 'fixtures/fake_preferences.dart';
import 'fixtures/test_database.dart';

const _source = 'progress-source';
const _work = 'progress-work';

Uint8List _zipOf(Map<String, Object?> payload) {
  final archive = Archive()
    ..addFile(
      ArchiveFile.bytes(
        BackupService.dataFileName,
        Uint8List.fromList(utf8.encode(jsonEncode(payload))),
      ),
    );
  return Uint8List.fromList(ZipEncoder().encode(archive));
}

Map<String, Object?> _backupPayload({
  required String visitedAt,
  required bool isComplete,
  double? totalUnits,
}) => <String, Object?>{
  'version': backupFormatVersion,
  'exportedAt': '2026-12-01T00:00:00Z',
  'items': 1,
  'library': 0,
  'history': 1,
  'chapters': 1,
  'covers': 0,
  'settings': 0,
  'mediaItems': [
    {'sourceId': _source, 'remoteId': _work, 'type': 'anime', 'title': '备份番剧'},
  ],
  'libraryEntries': <Object?>[],
  'histories': [
    {
      'sourceId': _source,
      'remoteId': _work,
      'chapterSourceId': _source,
      'chapterRemoteId': 'episode',
      'position': 40,
      'mangaPart': 0,
      'isComplete': isComplete,
      'totalUnits': ?totalUnits,
      'visitedAt': visitedAt,
    },
  ],
  'chapterRows': <Object?>[],
  'settingsValues': <String, Object?>{},
};

void main() {
  late AppDatabase db;
  late LibraryRepository library;

  setUp(() {
    db = openTestDatabase();
    library = LibraryRepository(db);
  });
  tearDown(() => db.close());

  test('history search covers older records and treats %_ literally', () async {
    const work = MediaItem(
      sourceId: _source,
      remoteId: 'ordinary',
      type: MediaType.manga,
      title: '普通作品',
    );
    await library.cacheItem(work);
    for (var index = 0; index < 56; index++) {
      await library.recordHistory(
        sourceId: work.sourceId,
        remoteId: work.remoteId,
        chapter: Chapter(
          sourceId: work.sourceId,
          remoteId: 'c$index',
          title: index == 0 ? '古老目标章' : '普通章节 $index',
        ),
        position: index.toDouble(),
      );
    }
    const literal = MediaItem(
      sourceId: _source,
      remoteId: 'literal',
      type: MediaType.manga,
      title: '100%_ 指定',
    );
    await library.cacheItem(literal);
    await library.recordHistory(
      sourceId: literal.sourceId,
      remoteId: literal.remoteId,
      chapter: const Chapter(
        sourceId: _source,
        remoteId: 'literal-chapter',
        title: '唯一章节',
      ),
    );

    expect(await library.recentHistory(limit: null), hasLength(57));
    final ancient = await library.recentHistory(query: '古老目标章');
    expect(ancient.single.chapterRemoteId, 'c0');
    expect(
      await library.recentHistory(query: '普通', limit: null),
      hasLength(56),
      reason: 'Chinese title search scans the whole history before any limit',
    );
    final escaped = await library.recentHistory(query: '100%_');
    expect(escaped.single.remoteId, 'literal');
    expect(await library.recentHistory(query: '100%x'), isEmpty);
    expect(
      await library.recentHistory(query: '%_'),
      hasLength(1),
      reason: 'LIKE wildcards in user input stay literal',
    );
  });

  test(
    'completion survives a revisit while position follows the latest read',
    () async {
      const item = MediaItem(
        sourceId: _source,
        remoteId: 'anime',
        type: MediaType.anime,
        title: '番剧',
      );
      const chapter = Chapter(
        sourceId: _source,
        remoteId: 'episode',
        title: '第 1 集',
      );
      await library.cacheItem(item);
      await library.recordHistory(
        sourceId: item.sourceId,
        remoteId: item.remoteId,
        chapter: chapter,
        position: 100,
        isComplete: true,
        totalUnits: 1440,
      );
      await library.recordHistory(
        sourceId: item.sourceId,
        remoteId: item.remoteId,
        chapter: chapter,
        position: 30,
        totalUnits: 1440,
      );

      final view = (await library.recentHistory()).single;
      expect(view.position, 30);
      expect(view.isComplete, isTrue);
      expect(view.totalUnits, 1440);
      final progress = (await library
          .watchReadingProgress()
          .first)[(_source, 'anime', _source, 'episode')]!;
      expect(progress.position, 30);
      expect(progress.isComplete, isTrue);
      expect(progress.totalUnits, 1440);
      expect(progress.label(MediaType.anime), isNull);
      expect(
        const ChapterReadingProgress(
          position: 30,
          totalUnits: 1440,
        ).label(MediaType.anime),
        '00:30',
      );
    },
  );

  test(
    'manga explicit read wins without history and reset kills old progress',
    () async {
      const item = MediaItem(
        sourceId: _source,
        remoteId: 'manga',
        type: MediaType.manga,
        title: '漫画',
      );
      const first = Chapter(
        sourceId: _source,
        remoteId: 'chapter-1',
        title: '第 1 话',
      );
      const second = Chapter(
        sourceId: _source,
        remoteId: 'chapter-2',
        title: '第 2 话',
      );
      await library.cacheItem(item);
      await library.saveChapters(
        itemSourceId: item.sourceId,
        itemRemoteId: item.remoteId,
        chapters: const [first, second],
      );
      final key = (_source, 'manga', _source, 'chapter-1');

      await library.setChapterRead(
        sourceId: item.sourceId,
        itemRemoteId: item.remoteId,
        chapters: const [first],
        read: true,
      );
      var progress = await library.watchReadingProgress().first;
      expect(progress[key]!.isComplete, isTrue);
      expect(progress[key]!.position, 0);

      await library.recordHistory(
        sourceId: item.sourceId,
        remoteId: item.remoteId,
        chapter: first,
        position: 5,
      );
      await library.clearHistory(type: MediaType.manga);
      progress = await library.watchReadingProgress().first;
      expect(progress[key]!.isComplete, isTrue);
      expect(progress[key]!.position, 0);

      await library.setChapterRead(
        sourceId: item.sourceId,
        itemRemoteId: item.remoteId,
        chapters: const [first],
        read: false,
      );
      progress = await library.watchReadingProgress().first;
      expect(progress.containsKey(key), isFalse);

      await library.recordHistory(
        sourceId: item.sourceId,
        remoteId: item.remoteId,
        chapter: first,
        position: 2,
      );
      progress = await library.watchReadingProgress().first;
      expect(progress[key]!.position, 2);
      expect(progress[key]!.isComplete, isFalse);
    },
  );

  test(
    'v18 histories gain completion columns without losing old rows',
    () async {
      final directory = await Directory.systemTemp.createTemp(
        'triomi-progress-v18-',
      );
      final file = File('${directory.path}/library.sqlite');
      var disk = AppDatabase.forTesting(NativeDatabase(file));
      await LibraryRepository(disk).recordHistory(
        sourceId: _source,
        remoteId: 'legacy',
        chapter: const Chapter(
          sourceId: _source,
          remoteId: 'legacy-chapter',
          title: '旧章节',
        ),
        position: 12,
      );
      await disk.close();
      final raw = sqlite3.sqlite3.open(file.path);
      raw.execute('ALTER TABLE histories DROP COLUMN is_complete');
      raw.execute('ALTER TABLE histories DROP COLUMN total_units');
      raw.execute('PRAGMA user_version = 18');
      raw.close();

      disk = AppDatabase.forTesting(NativeDatabase(file));
      addTearDown(() async {
        await disk.close();
        await directory.delete(recursive: true);
      });
      final migrated = LibraryRepository(disk);
      final old = (await migrated.recentHistory()).single;
      expect(old.position, 12);
      expect(old.isComplete, isFalse);
      expect(old.totalUnits, isNull);
      await migrated.recordHistory(
        sourceId: _source,
        remoteId: 'legacy',
        chapter: const Chapter(
          sourceId: _source,
          remoteId: 'legacy-chapter',
          title: '旧章节',
        ),
        position: 13,
        isComplete: true,
        totalUnits: 48,
      );
      final updated = (await migrated.recentHistory()).single;
      expect(updated.position, 13);
      expect(updated.isComplete, isTrue);
      expect(updated.totalUnits, 48);
    },
  );

  test('backup keeps older completion and exports optional fields', () async {
    const item = MediaItem(
      sourceId: _source,
      remoteId: _work,
      type: MediaType.anime,
      title: '备份番剧',
    );
    await library.cacheItem(item);
    await library.recordHistory(
      sourceId: _source,
      remoteId: _work,
      chapter: const Chapter(
        sourceId: _source,
        remoteId: 'episode',
        title: '第 1 集',
      ),
      position: 5,
    );
    final service = BackupService(
      database: db,
      preferences: memoryPreferences(),
      http: FakeHttpClient((_) async => throw StateError('Unexpected HTTP')),
    );
    await service.importFromBytes(
      _zipOf(
        _backupPayload(
          visitedAt: '2020-01-01T00:00:00Z',
          isComplete: true,
          totalUnits: 1440,
        ),
      ),
    );
    final imported = (await library.recentHistory()).single;
    expect(imported.position, 5, reason: 'newer local position stays');
    expect(imported.isComplete, isTrue, reason: 'older valid completion ORs');
    expect(imported.totalUnits, 1440);

    final exported = await service.exportFixtureBytes(includeCovers: false);
    final payload = BackupService.validatedPayload(exported.bytes);
    final row = (payload['histories'] as List).single as Map;
    expect(row['isComplete'], isTrue);
    expect(row['totalUnits'], 1440);
  });
}
