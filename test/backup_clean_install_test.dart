import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:triomi/core/backup/backup_location.dart';
import 'package:triomi/core/backup/backup_restore_preview.dart';
import 'package:triomi/core/backup/backup_service.dart';
import 'package:triomi/core/db/app_database.dart';
import 'package:triomi/core/models/chapter.dart';
import 'package:triomi/core/models/media_item.dart';
import 'package:triomi/core/models/media_type.dart';
import 'package:triomi/core/storage/preferences.dart';
import 'package:triomi/features/library/data/library_repository.dart';

import 'fixtures/fake_http_client.dart';
import 'fixtures/fake_preferences.dart';
import 'fixtures/test_database.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('local backup restores all three libraries and positions after reopening fresh stores', () async {
    final root = await Directory.systemTemp.createTemp('triomi-clean-restore-');
    addTearDown(() => root.delete(recursive: true));
    final source = openTestDatabase();
    var sourceClosed = false;
    addTearDown(() async {
      if (!sourceClosed) await source.close();
    });
    final prefs = memoryPreferences();
    await prefs.set('theme', 'dark');
    await prefs.set('sync.webdav.config', '{"password":"fixture"}');
    final http = FakeHttpClient(
      (_) async => throw StateError('Restore must work offline'),
    );
    final library = LibraryRepository(source);
    const cases = [
      (MediaType.anime, '番剧', 357.0),
      (MediaType.manga, '漫画', 6.0),
      (MediaType.novel, '小说', 481.0),
    ];
    for (final (type, title, position) in cases) {
      final item = MediaItem(
        sourceId: 'local-fixture-${type.name}',
        remoteId: 'book',
        type: type,
        title: title,
      );
      final chapter = Chapter(
        sourceId: item.sourceId,
        remoteId: 'c2',
        title: '第二章',
        number: 2,
      );
      await library.addToLibrary(item);
      await library.saveChapters(
        itemSourceId: item.sourceId,
        itemRemoteId: item.remoteId,
        chapters: [chapter],
      );
      await library.updateProgress(
        sourceId: item.sourceId,
        remoteId: item.remoteId,
        chapterNumber: 2,
      );
      await library.recordHistory(
        sourceId: item.sourceId,
        remoteId: item.remoteId,
        chapter: chapter,
        position: position,
        mangaPart: type == MediaType.manga ? 1 : 0,
      );
      if (type == MediaType.manga) {
        await library.setChapterBookmarked(
          sourceId: item.sourceId,
          itemRemoteId: item.remoteId,
          chapters: [chapter],
          bookmarked: true,
        );
      }
    }
    final exports = await Directory('${root.path}/external').create();
    final backup =
        await BackupService(
          database: source,
          preferences: prefs,
          http: http,
        ).exportPortableBackup(
          location: BackupLocation(exports.path, '外部目录'),
          metadataOnly: true,
        );
    await source.close();
    sourceClosed = true;
    final appData = await Directory('${root.path}/new-install').create();
    final sql = File('${appData.path}/triomi.sqlite');
    Hive.init(appData.path);
    Future<void> open(
      Future<void> Function(AppDatabase, Preferences) use,
    ) async {
      final target = AppDatabase.forTesting(NativeDatabase(sql));
      final box = await Hive.openBox<dynamic>(Preferences.boxName);
      try {
        await use(target, Preferences(box));
      } finally {
        await target.close();
        await box.close();
      }
    }

    await open((target, settings) async {
      expect(await target.select(target.libraryEntries).get(), isEmpty);
      expect(settings.exportAll(), isEmpty);
      final preview = await previewBackupRestoreFile(target, backup.path);
      final applied = await BackupService(
        database: target,
        preferences: settings,
        http: http,
      ).importFromFile(backup.path, expectedHash: preview.byteHash);
      expect(applied.libraryEntries, cases.length);
    });
    await open((target, settings) async {
      final restored = LibraryRepository(target);
      for (final (type, title, position) in cases) {
        final entry = (await restored.listLibrary(type: type)).single;
        expect(entry.item.title, title);
        expect(entry.entry.progress, 2);
        final history = await restored.lastReadOf(entry.item.sourceId, 'book');
        expect(history?.chapterRemoteId, 'c2');
        expect(history?.position, position);
        if (type == MediaType.manga) {
          expect(
            await restored.chapterMangaPartOf(
              entry.item.sourceId,
              'book',
              'c2',
            ),
            1,
          );
          final states = await restored
              .watchMangaChapterStates(entry.item.sourceId, 'book')
              .first;
          expect(states.single.bookmarked, isTrue);
        }
      }
      expect(settings.get<String>('theme'), 'dark');
      expect(settings.get<String>('sync.webdav.config'), isNull);
    });
  });
}
