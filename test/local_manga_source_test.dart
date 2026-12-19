import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive_io.dart' as zip;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:triomi/core/db/database_provider.dart';
import 'package:triomi/core/models/chapter.dart';
import 'package:triomi/core/models/media_item.dart';
import 'package:triomi/core/models/media_type.dart';
import 'package:triomi/core/models/source_exception.dart';
import 'package:triomi/core/router/app_router.dart';
import 'package:triomi/core/source/source_providers.dart';
import 'package:triomi/core/source/source_registry.dart';
import 'package:triomi/core/storage/preferences.dart';
import 'package:triomi/core/storage/secure_store.dart';
import 'package:triomi/core/storage/storage_paths.dart';
import 'package:triomi/core/widgets/image_viewer.dart';
import 'package:triomi/features/detail/detail_page.dart';
import 'package:triomi/features/discover/widgets/media_item_card.dart';
import 'package:triomi/features/downloads/data/download_service.dart';
import 'package:triomi/features/library/data/library_repository.dart';
import 'package:triomi/features/library/data/manga_update_service.dart';
import 'package:triomi/features/local/local_comic_library_page.dart';
import 'package:triomi/features/local/local_manga_source.dart';
import 'package:triomi/features/manga/manga_source_layout.dart';
import 'package:triomi/features/manga/manga_source_page.dart';
import 'package:triomi/features/manga/manga_workspace_page.dart';
import 'package:triomi/features/reader/manga_reader_page.dart';

import 'fixtures/fake_http_client.dart';
import 'fixtures/fake_preferences.dart';
import 'fixtures/test_database.dart';

class _StaticSources extends SourceRegistryController {
  _StaticSources(this.snapshot);
  final SourceRegistrySnapshot snapshot;

  @override
  Future<SourceRegistrySnapshot> build() async => snapshot;
}

class _FailingWritePreferences extends Preferences {
  _FailingWritePreferences() : super(MemBox());

  bool failSet = false;
  bool failRemove = false;
  bool failFlush = false;

  @override
  Future<void> set(String key, Object? value) async {
    if (failSet) {
      throw const FileSystemException('Simulated preferences write failure');
    }
    return super.set(key, value);
  }

  @override
  Future<void> remove(String key) async {
    if (failRemove) {
      throw const FileSystemException('Simulated preferences remove failure');
    }
    return super.remove(key);
  }

  @override
  Future<void> flush() async {
    if (failFlush) {
      throw const FileSystemException('Simulated preferences flush failure');
    }
    return super.flush();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('LocalMangaSource path resolution, sorting, covers and empty dirs', () {
    test('resolveLocalMangaRoot prioritizes localManga.rootPath directly and falls back cleanly', () async {
      final temp = await Directory.systemTemp.createTemp('local-root-res-');
      addTearDown(() => temp.delete(recursive: true));
      final prefs = memoryPreferences();
      final docs = Directory(p.join(temp.path, 'docs'));
      final customGlobal = Directory(p.join(temp.path, 'custom-global-root'));
      final dedicated = Directory(p.join(temp.path, 'dedicated-manga-root'));

      final defaultRoot = await resolveLocalMangaRoot(
        prefs,
        documentsDirectory: () async => docs,
        isAndroid: false,
      );
      expect(
        p.equals(defaultRoot.path, p.join(docs.path, 'Triomi', 'local')),
        isTrue,
      );

      // New libraries use local/ under the user-selected storage location.
      await prefs.set(DownloadService.storageRootKey, customGlobal.path);
      final globalFallback = await resolveLocalMangaRoot(
        prefs,
        documentsDirectory: () async => docs,
        externalStorageDirectory: () async => docs,
        isAndroid: true,
      );
      expect(
        p.equals(globalFallback.path, p.join(customGlobal.path, 'local')),
        isTrue,
      );

      // Dedicated localManga.rootPath takes precedence and is used directly
      // without appending downloads/local.
      await prefs.set(localMangaRootPathKey, dedicated.path);
      final dedicatedRoot = await resolveLocalMangaRoot(
        prefs,
        documentsDirectory: () async => docs,
        externalStorageDirectory: () async => docs,
        isAndroid: true,
      );
      expect(p.equals(dedicatedRoot.path, dedicated.path), isTrue);

      // Removing only localManga.rootPath falls back to downloads.storageRootPath.
      await prefs.remove(localMangaRootPathKey);
      expect(
        prefs.get<String>(DownloadService.storageRootKey),
        customGlobal.path,
      );
      final afterReset = await resolveLocalMangaRoot(
        prefs,
        documentsDirectory: () async => docs,
        externalStorageDirectory: () async => docs,
        isAndroid: true,
      );
      expect(
        p.equals(afterReset.path, p.join(customGlobal.path, 'local')),
        isTrue,
      );

      // Without a media volume use app external storage, then documents.
      await prefs.remove(DownloadService.storageRootKey);
      final external = Directory(p.join(temp.path, 'android-external-files'));
      final androidDefault = await resolveLocalMangaRoot(
        prefs,
        documentsDirectory: () async => docs,
        externalStorageDirectory: () async => external,
        isAndroid: true,
      );
      expect(
        p.equals(androidDefault.path, p.join(external.path, 'Triomi', 'local')),
        isTrue,
      );
      final androidFallback = await resolveLocalMangaRoot(
        prefs,
        documentsDirectory: () async => docs,
        externalStorageDirectory: () async => null,
        isAndroid: true,
      );
      expect(
        p.equals(androidFallback.path, p.join(docs.path, 'Triomi', 'local')),
        isTrue,
      );

      // SAF content:// URI or relative path in localMangaRootPathKey is rejected
      // even when downloads.storageRootPath is valid.
      await prefs.set(DownloadService.storageRootKey, customGlobal.path);
      await prefs.set(
        localMangaRootPathKey,
        'content://com.android.externalstorage.documents/tree/primary%3AManga',
      );
      await expectLater(
        resolveLocalMangaRoot(prefs, documentsDirectory: () async => docs),
        throwsA(isA<SourceException>()),
      );
      await prefs.set(localMangaRootPathKey, 'relative/manga');
      await expectLater(
        resolveLocalMangaRoot(prefs, documentsDirectory: () async => docs),
        throwsA(isA<SourceException>()),
      );

      // SAF content:// URI or relative path in storageRootKey is rejected when
      // localMangaRootPathKey is unset.
      await prefs.remove(localMangaRootPathKey);
      await prefs.set(
        DownloadService.storageRootKey,
        'content://com.android.externalstorage.documents/tree/primary%3AManga',
      );
      await expectLater(
        resolveLocalMangaRoot(prefs, documentsDirectory: () async => docs),
        throwsA(isA<SourceException>()),
      );
    });

    test('root CBZ works without a series directory and linked archives stay in place', () async {
      final temp = await Directory.systemTemp.createTemp('local-direct-');
      addTearDown(() => temp.delete(recursive: true));
      final root = Directory(p.join(temp.path, 'local'));
      final prefs = memoryPreferences();
      LocalMangaSource open() =>
          LocalMangaSource(resolveRoot: () async => root, preferences: prefs);
      final source = open();
      expect(await source.search(''), isEmpty);
      expect(await root.exists(), isTrue);
      Future<File> write(Directory dir, int red) async {
        final archive = zip.Archive();
        for (final n in [10, 2]) {
          final bytes = _png(red + n);
          archive.addFile(zip.ArchiveFile('$n.png', bytes.length, bytes));
        }
        return File(p.join(dir.path, '海边.CBZ'))
            .writeAsBytes(zip.ZipEncoder().encode(archive));
      }

      final inside = await write(root, 1);
      final local = (await source.search('海边')).single;
      expect(local.title, '海边');
      expect(
        await source.readArchiveImage(
          LocalArchiveImageUri.tryParse(local.coverUrl!)!,
        ),
        _png(3),
      );
      final outside = await write(temp, 50);
      final linked = (await source.linkFiles([outside.path])).single;
      expect(linked.remoteId, isNot(local.remoteId));
      expect(
        (await source.linkFiles([outside.path])).single.remoteId,
        linked.remoteId,
      );
      final reopened = open();
      expect(await reopened.discover(reopened.feeds.first), hasLength(2));
      final chapter = (await reopened.chapters(linked)).single;
      final pages = await reopened.content(chapter);
      expect(pages.images, hasLength(2));
      final page = LocalArchiveImageUri.tryParse(pages.images.first)!;
      expect(await reopened.readArchiveImage(page), _png(52));
      await write(temp, 80);
      expect(await reopened.readArchiveImage(page), _png(82));
      expect(await root.list().map((e) => e.path).toList(), [inside.path]);
      await reopened.unlinkFile(linked.remoteId);
      expect(await outside.exists(), isTrue);
      expect(await open().search('海边'), hasLength(1));
      await expectLater(
        reopened.readArchiveImage(page),
        throwsA(isA<FormatException>()),
      );
      await inside.delete();
      expect(await reopened.search(''), isEmpty);
    });
    test('missing and empty directories return cleanly without errors', () async {
      final temp = await Directory.systemTemp.createTemp('local-empty-');
      addTearDown(() => temp.delete(recursive: true));
      final localDir = Directory(p.join(temp.path, 'downloads', 'local'));
      final source = LocalMangaSource(
        resolveRoot: () async => localDir,
        createRootIfMissing: false,
      );

      expect(await source.discover(source.feeds.first), isEmpty);
      expect(await source.search('anything'), isEmpty);

      await localDir.create(recursive: true);
      // A broken top-level archive must not break discovery.
      await File(p.join(localDir.path, 'stray.cbz')).writeAsBytes([1, 2, 3]);
      await Directory(p.join(localDir.path, '.hidden')).create();
      expect(await source.discover(source.feeds.first), isEmpty);

      // Empty series folder + series with only empty/non-image chapter folders.
      final emptySeries = await Directory(p.join(localDir.path, 'Empty Series'))
          .create();
      final emptyChapter = await Directory(
        p.join(emptySeries.path, 'Chapter 1'),
      ).create();
      await File(p.join(emptyChapter.path, 'readme.txt')).writeAsString('hi');

      final items = await source.discover(source.feeds.first);
      expect(items, hasLength(1));
      expect(items.single.title, 'Empty Series');
      expect(items.single.coverUrl, isNull);
      expect(await source.chapters(items.single), isEmpty);

      // Direct content() on an empty chapter folder fails cleanly.
      await expectLater(
        source.content(
          const Chapter(
            sourceId: localMangaSourceId,
            remoteId: 'Empty Series/Chapter 1',
            title: 'Chapter 1',
            url: 'local-chapter:Empty%20Series/Chapter%201',
          ),
        ),
        throwsA(
          isA<SourceException>().having(
            (e) => e.type,
            'type',
            SourceErrorType.notFound,
          ),
        ),
      );
    });

    test('natural order for titles, mixed folder/ZIP/CBZ chapters, pages, covers and metadata', () async {
      final temp = await Directory.systemTemp.createTemp('local-komikku-');
      addTearDown(() => temp.delete(recursive: true));
      final localDir = await Directory(p.join(temp.path, 'downloads', 'local'))
          .create(recursive: true);

      final coverBytes = _png(200);
      final p1 = _png(10), p2 = _png(20), p10 = _png(100);

      // Series 1: explicit cover.jpg, mixed chapter folder + zip + cbz, ComicInfo.xml
      final s1 = await Directory(p.join(localDir.path, 'Book 2')).create();
      await File(p.join(s1.path, 'COVER.JPG')).writeAsBytes(coverBytes);
      await File(p.join(s1.path, 'ComicInfo.xml')).writeAsString('''
<ComicInfo>
  <Series>Book 2</Series>
  <Writer>Author One</Writer>
  <Summary>Local synopsis</Summary>
  <Genre>Action, Sci-Fi</Genre>
</ComicInfo>
''');
      final ch2Dir = await Directory(p.join(s1.path, 'Chapter 2')).create();
      await File(p.join(ch2Dir.path, '10.png')).writeAsBytes(p10);
      await File(p.join(ch2Dir.path, '2 #special%.png')).writeAsBytes(p2);
      await File(p.join(ch2Dir.path, '1.png')).writeAsBytes(p1);

      // Chapter 10 as CBZ with nested directories, __MACOSX junk and non-image XML.
      final cbzArchive = zip.Archive()
        ..addFile(zip.ArchiveFile.directory('nested/'))
        ..addFile(zip.ArchiveFile('nested/10.png', p10.length, p10))
        ..addFile(zip.ArchiveFile('nested/2.png', p2.length, p2))
        ..addFile(zip.ArchiveFile('__MACOSX/._2.png', 4, [0, 1, 2, 3]))
        ..addFile(
          zip.ArchiveFile('ComicInfo.xml', 10, utf8.encode('<Comic/>')),
        );
      await File(p.join(s1.path, 'Chapter 10.cbz'))
          .writeAsBytes(zip.ZipEncoder().encode(cbzArchive));

      // Chapter 1 as ZIP with Windows backslash separators inside archive.
      final winZip = _storedZip([
        (r'inner\10.png', p10),
        (r'inner\2.png', p2),
        (r'inner\readme.txt', utf8.encode('ignored')),
      ]);
      await File(p.join(s1.path, 'Chapter 1.zip')).writeAsBytes(winZip);

      // Series 2: no cover.jpg -> fallback to first page of first CBZ; details.json preserved.
      final s2 = await Directory(p.join(localDir.path, 'Book 10')).create();
      final detailsFile = File(p.join(s2.path, 'details.json'));
      await detailsFile.writeAsString(
        jsonEncode({
          'title': 'Book 10',
          'author': 'Legacy Author',
          'description': 'Legacy desc',
          'genre': ['Fantasy'],
          'status': '2',
        }),
      );
      final s2Cbz = zip.Archive()
        ..addFile(zip.ArchiveFile('02.png', p2.length, p2))
        ..addFile(zip.ArchiveFile('10.png', p10.length, p10));
      await File(p.join(s2.path, 'Ch 1.cbz'))
          .writeAsBytes(zip.ZipEncoder().encode(s2Cbz));

      // Series 3: no cover.jpg -> fallback to first image of folder chapter.
      final s3 = await Directory(p.join(localDir.path, 'Book 1')).create();
      final s3Ch = await Directory(p.join(s3.path, 'Vol 1')).create();
      await File(p.join(s3Ch.path, '02.png')).writeAsBytes(p2);
      await File(p.join(s3Ch.path, '01.png')).writeAsBytes(p1);

      final source = LocalMangaSource(resolveRoot: () async => localDir);
      final works = await source.discover(source.feeds.first);
      expect(works.map((w) => w.title).toList(), [
        'Book 1',
        'Book 2',
        'Book 10',
      ]);
      expect(await source.discover(source.feeds.first, page: 2), isEmpty);

      // Explicit cover.jpg
      final book2 = works[1];
      expect(book2.coverUrl, startsWith('file://'));
      expect(Uri.parse(book2.coverUrl!).toFilePath(), endsWith('COVER.JPG'));
      expect(book2.author, 'Author One');
      expect(book2.description, 'Local synopsis');
      expect(book2.tags, ['Action', 'Sci-Fi']);

      // Fallback cover from folder chapter
      final book1 = works[0];
      expect(book1.coverUrl, startsWith('file://'));
      expect(Uri.parse(book1.coverUrl!).toFilePath(), endsWith('01.png'));

      // Fallback cover from CBZ chapter (no disk extraction) + details.json preserved
      final book10 = works[2];
      expect(book10.author, 'Legacy Author');
      expect(book10.status, '已完结');
      expect(await detailsFile.exists(), isTrue);
      final coverArchiveUri = LocalArchiveImageUri.tryParse(book10.coverUrl!);
      expect(coverArchiveUri, isNotNull);
      expect(coverArchiveUri!.entryName, '02.png');
      expect(await source.readArchiveImage(coverArchiveUri), p2);

      // Chapter natural ordering: Chapter 1 < Chapter 2 < Chapter 10
      final chapters = await source.chapters(book2);
      expect(chapters.map((c) => c.title).toList(), [
        'Chapter 1',
        'Chapter 2',
        'Chapter 10',
      ]);
      expect(chapters.map((c) => c.number).toList(), [1.0, 2.0, 10.0]);

      // Chapter 1 (Windows backslash ZIP): natural order + streaming single-page read
      final ch1Content = await source.content(chapters[0]);
      expect(ch1Content.images, hasLength(2));
      final ch1First = LocalArchiveImageUri.tryParse(ch1Content.images[0])!;
      final ch1Second = LocalArchiveImageUri.tryParse(ch1Content.images[1])!;
      expect(ch1First.entryName, r'inner\2.png');
      expect(ch1Second.entryName, r'inner\10.png');
      expect(await source.readArchiveImage(ch1First), p2);
      expect(await source.readArchiveImage(ch1Second), p10);

      // Chapter 2 (folder with # and % in filename): natural order
      final ch2Content = await source.content(chapters[1]);
      expect(ch2Content.images, hasLength(3));
      expect(
        ch2Content.images.map((u) => p.basename(Uri.parse(u).toFilePath())),
        ['1.png', '2 #special%.png', '10.png'],
      );
      expect(
        await loadImageBytes(
          ch2Content.images[1],
          sourceId: localMangaSourceId,
        ),
        p2,
      );

      // Chapter 10 (CBZ ignoring dirs / __MACOSX / xml): natural order
      final ch10Content = await source.content(chapters[2]);
      expect(ch10Content.images, hasLength(2));
      expect(
        ch10Content.images
            .map((u) => LocalArchiveImageUri.tryParse(u)!.entryName)
            .toList(),
        ['nested/2.png', 'nested/10.png'],
      );

      // Search filters by title, author, tag
      expect((await source.search('legacy author')).single.title, 'Book 10');
      expect((await source.search('sci-fi')).single.title, 'Book 2');
      expect(await source.search('nonexistent'), isEmpty);

      // Refresh rescans newly added series and chapters immediately
      final newCh = await Directory(p.join(s1.path, 'Chapter 11')).create();
      await File(p.join(newCh.path, '01.png')).writeAsBytes(p1);
      final rescanned = await source.chapters(book2);
      expect(rescanned.map((c) => c.title).last, 'Chapter 11');
    });

    test('rejects path traversal, corrupt/oversized/bomb/encrypted/symlink ZIPs and isolates broken chapters', () async {
      final temp = await Directory.systemTemp.createTemp('local-security-');
      addTearDown(() => temp.delete(recursive: true));
      final localDir = await Directory(p.join(temp.path, 'downloads', 'local'))
          .create(recursive: true);
      final outsideZip = File(p.join(temp.path, 'outside.cbz'));
      final validPng = _png(55);
      await outsideZip.writeAsBytes(
        zip.ZipEncoder().encode(
          zip.Archive()
            ..addFile(zip.ArchiveFile('01.png', validPng.length, validPng)),
        ),
      );

      final series = await Directory(p.join(localDir.path, 'Safe Series'))
          .create();
      // 1. Corrupt archive as first chapter (must not crash discover / fallback cover)
      await File(p.join(series.path, '01_corrupt.cbz'))
          .writeAsBytes([1, 2, 3, 4]);
      // 2. Valid second chapter so fallback cover still resolves!
      final goodDir = await Directory(p.join(series.path, '02_good')).create();
      await File(p.join(goodDir.path, '01.png')).writeAsBytes(validPng);
      // 3. Traversal ZIP (`../escape.png` and `..\escape.png`)
      await File(p.join(series.path, '03_traversal_posix.cbz'))
          .writeAsBytes(_storedZip([('../escape.png', validPng)]));
      await File(p.join(series.path, '04_traversal_win.cbz'))
          .writeAsBytes(_storedZip([(r'..\escape.png', validPng)]));
      // 4. Zip bomb (1 MiB zero payload -> >200x compression ratio)
      await File(p.join(series.path, '05_bomb.cbz')).writeAsBytes(
        zip.ZipEncoder().encode(
          zip.Archive()..addFile(
            zip.ArchiveFile('bomb.png', 1024 * 1024, Uint8List(1024 * 1024)),
          ),
        ),
      );
      // 5. Symlink entry mode inside ZIP
      await File(p.join(series.path, '06_symlink_entry.cbz')).writeAsBytes(
        zip.ZipEncoder().encode(
          zip.Archive()..addFile(
            zip.ArchiveFile('link.png', validPng.length, validPng)
              ..mode = 0xa1ff,
          ),
        ),
      );
      // 6. Oversized sparse archive (> 1 GiB)
      final huge = File(p.join(series.path, '07_oversized.cbz'));
      final handle = await huge.open(mode: FileMode.write);
      await handle.truncate(LocalMangaArchive.maxArchiveBytes + 1);
      await handle.close();
      // 7. CRC mismatch ZIP
      final badCrcBytes = _storedZip([('01.png', validPng)], corruptCrc: true);
      await File(p.join(series.path, '08_bad_crc.cbz'))
          .writeAsBytes(badCrcBytes);

      final source = LocalMangaSource(resolveRoot: () async => localDir);
      final discovered = await source.discover(source.feeds.first);
      expect(discovered, hasLength(1));
      // Fallback cover skipped 01_corrupt.cbz and found 02_good/01.png!
      expect(
        Uri.parse(discovered.single.coverUrl!).toFilePath(),
        endsWith(p.join('02_good', '01.png')),
      );

      // Every malicious/corrupt archive fails cleanly on content() or readArchiveImage().
      for (final badName in [
        '01_corrupt.cbz',
        '03_traversal_posix.cbz',
        '04_traversal_win.cbz',
        '05_bomb.cbz',
        '06_symlink_entry.cbz',
        '07_oversized.cbz',
      ]) {
        await expectLater(
          source.content(
            Chapter(
              sourceId: localMangaSourceId,
              remoteId: 'Safe Series/$badName',
              title: badName,
              url: 'local-chapter:Safe%20Series/$badName',
            ),
          ),
          throwsA(isA<SourceException>()),
          reason: 'Archive $badName must be rejected',
        );
      }

      // Bad CRC is caught on streaming read.
      final badCrcContent = await source.content(
        const Chapter(
          sourceId: localMangaSourceId,
          remoteId: 'Safe Series/08_bad_crc.cbz',
          title: '08_bad_crc',
          url: 'local-chapter:Safe%20Series/08_bad_crc.cbz',
        ),
      );
      await expectLater(
        source.readArchiveImage(
          LocalArchiveImageUri.tryParse(badCrcContent.images.single)!,
        ),
        throwsFormatException,
      );

      // Crafted remoteIds with path traversal are rejected.
      for (final evil in ['../outside', '..', 'a/b', r'a\b', 'C:evil']) {
        await expectLater(
          source.chapters(
            MediaItem(
              sourceId: localMangaSourceId,
              remoteId: evil,
              type: MediaType.manga,
              title: evil,
            ),
          ),
          throwsA(isA<SourceException>()),
        );
      }

      // Outside-root archive URI is rejected even if archive itself is valid.
      await expectLater(
        source.readArchiveImage(
          LocalArchiveImageUri(
            archivePath: outsideZip.path,
            entryName: '01.png',
          ),
        ),
        throwsFormatException,
      );
      expect(
        LocalArchiveImageUri.tryParse(
          'triomi-local-zip://entry?archive=${Uri.encodeQueryComponent(outsideZip.path)}&name=..%2Fescape.png',
        ),
        isNull,
      );
    });

    test(
      'ignores symlink loops and symlink escapes when OS allows symlinks',
      () async {
        final temp = await Directory.systemTemp.createTemp('local-symlink-');
        addTearDown(() => temp.delete(recursive: true));
        final localDir = await Directory(
          p.join(temp.path, 'downloads', 'local'),
        ).create(recursive: true);
        final outside = await Directory(p.join(temp.path, 'outside')).create();
        await File(p.join(outside.path, 'secret.png')).writeAsBytes(_png(99));

        final series = await Directory(p.join(localDir.path, 'Real Series'))
            .create();
        final chDir = await Directory(p.join(series.path, 'Chapter 1'))
            .create();
        await File(p.join(chDir.path, '01.png')).writeAsBytes(_png(42));

        try {
          await Link(p.join(localDir.path, 'Linked Series'))
              .create(outside.path);
          await Link(p.join(chDir.path, 'loop')).create(series.path);
          await Link(p.join(chDir.path, '02.png'))
              .create(p.join(outside.path, 'secret.png'));
        } on FileSystemException {
          // Windows without Developer Mode / elevation cannot create symlinks.
          return;
        }

        final source = LocalMangaSource(resolveRoot: () async => localDir);
        final items = await source.discover(source.feeds.first);
        expect(items.map((i) => i.remoteId).toList(), ['Real Series']);
        final chapters = await source.chapters(items.single);
        expect(chapters, hasLength(1));
        final content = await source.content(chapters.single);
        expect(content.images, hasLength(1));
        expect(
          p.basename(Uri.parse(content.images.single).toFilePath()),
          '01.png',
        );
      },
    );

    test('root creation/access/type errors throw SourceException instead of returning empty list', () async {
      final temp = await Directory.systemTemp.createTemp('local-root-err-');
      addTearDown(() => temp.delete(recursive: true));

      // 1. Ancestor is a regular file -> create(recursive: true) fails.
      final blockingAncestor = await File(p.join(temp.path, 'blocked-ancestor'))
          .writeAsString('not a dir');
      final blockedSource = LocalMangaSource(
        resolveRoot: () async =>
            Directory(p.join(blockingAncestor.path, 'downloads', 'local')),
      );
      await expectLater(
        blockedSource.discover(blockedSource.feeds.first),
        throwsA(isA<SourceException>()),
      );
      await expectLater(
        blockedSource.search('test'),
        throwsA(isA<SourceException>()),
      );

      // 2. Root itself is a regular file -> rejected explicitly.
      final fileRoot = await File(p.join(temp.path, 'file-as-root'))
          .writeAsString('occupied');
      final fileRootSource = LocalMangaSource(
        resolveRoot: () async => Directory(fileRoot.path),
      );
      await expectLater(
        fileRootSource.discover(fileRootSource.feeds.first),
        throwsA(
          isA<SourceException>().having(
            (e) => e.message,
            'message',
            contains('已被文件占用'),
          ),
        ),
      );

      // 3. Permission FileSystemException maps to SourceErrorType.permission.
      final permSource = LocalMangaSource(
        resolveRoot: () async => throw FileSystemException(
          'Creation failed',
          p.join(temp.path, 'denied'),
          OSError('Permission denied', Platform.isWindows ? 5 : 13),
        ),
      );
      await expectLater(
        permSource.discover(permSource.feeds.first),
        throwsA(
          isA<SourceException>().having(
            (e) => e.type,
            'type',
            SourceErrorType.permission,
          ),
        ),
      );
    });

    test('exceeding maxFolderEntries, maxPages, or maxChapterDepth throws instead of silently truncating', () async {
      final temp = await Directory.systemTemp.createTemp('local-limits-');
      addTearDown(() => temp.delete(recursive: true));
      final localDir = await Directory(p.join(temp.path, 'downloads', 'local'))
          .create(recursive: true);

      // 1. Root directory exceeding maxFolderEntriesLimit throws on discover().
      final rootLimitDir = await Directory(p.join(temp.path, 'root-limit'))
          .create();
      for (final name in ['S1', 'S2', 'S3']) {
        await Directory(p.join(rootLimitDir.path, name)).create();
      }
      final rootLimited = LocalMangaSource(
        resolveRoot: () async => rootLimitDir,
        maxFolderEntriesLimit: 2,
      );
      await expectLater(
        rootLimited.discover(rootLimited.feeds.first),
        throwsA(
          isA<SourceException>().having(
            (e) => e.message,
            'message',
            contains('超过 2 限制'),
          ),
        ),
      );

      // 2. Series exceeding maxFolderEntriesLimit stays listed in discover(),
      //    and throws explicitly on chapters() instead of silently truncating.
      final manyChSeries = await Directory(
        p.join(localDir.path, 'Many Chapters'),
      ).create();
      for (final ch in ['Ch 1', 'Ch 2', 'Ch 3']) {
        final d = await Directory(p.join(manyChSeries.path, ch)).create();
        await File(p.join(d.path, '01.png')).writeAsBytes(_png(10));
      }
      final chapterCountLimited = LocalMangaSource(
        resolveRoot: () async => localDir,
        maxFolderEntriesLimit: 2,
      );
      final discoveredMany = await chapterCountLimited.discover(
        chapterCountLimited.feeds.first,
      );
      expect(discoveredMany.map((i) => i.remoteId), contains('Many Chapters'));
      await expectLater(
        chapterCountLimited.chapters(
          discoveredMany.firstWhere((i) => i.remoteId == 'Many Chapters'),
        ),
        throwsA(
          isA<SourceException>().having(
            (e) => e.message,
            'message',
            contains('作品目录条目数超过 2 限制'),
          ),
        ),
      );

      // 3. Chapter folder hitting maxPagesLimit or maxChapterDepthLimit stays
      //    visible in chapters() and fails explicitly in content() (no half-read).
      final series = await Directory(p.join(localDir.path, 'Bounded')).create();
      final exactPages = await Directory(p.join(series.path, 'Ch 1 Exact'))
          .create();
      await File(p.join(exactPages.path, '01.png')).writeAsBytes(_png(10));
      await File(p.join(exactPages.path, '02.png')).writeAsBytes(_png(20));

      final overPages = await Directory(p.join(series.path, 'Ch 2 OverPages'))
          .create();
      await File(p.join(overPages.path, '01.png')).writeAsBytes(_png(10));
      await File(p.join(overPages.path, '02.png')).writeAsBytes(_png(20));
      await File(p.join(overPages.path, '03.png')).writeAsBytes(_png(30));

      final overDepth = await Directory(p.join(series.path, 'Ch 3 OverDepth'))
          .create();
      await File(p.join(overDepth.path, '00.png')).writeAsBytes(_png(10));
      final deep = await Directory(p.join(overDepth.path, 'd1', 'd2'))
          .create(recursive: true);
      await File(p.join(deep.path, '01.png')).writeAsBytes(_png(20));

      final overEntries = await Directory(
        p.join(series.path, 'Ch 4 OverEntries'),
      ).create();
      for (var i = 1; i <= 5; i++) {
        await File(p.join(overEntries.path, 'note_$i.txt'))
            .writeAsString('junk');
      }
      await File(p.join(overEntries.path, '01.png')).writeAsBytes(_png(10));

      final boundedSource = LocalMangaSource(
        resolveRoot: () async => localDir,
        maxFolderEntriesLimit: 4,
        maxPagesLimit: 2,
        maxChapterDepthLimit: 1,
      );
      final boundedItem = (await boundedSource.discover(
        boundedSource.feeds.first,
      )).firstWhere((i) => i.remoteId == 'Bounded');
      final boundedChapters = await boundedSource.chapters(boundedItem);
      expect(boundedChapters.map((c) => c.title).toList(), [
        'Ch 1 Exact',
        'Ch 2 OverPages',
        'Ch 3 OverDepth',
        'Ch 4 OverEntries',
      ]);

      // Exact limit succeeds with all pages.
      final exactContent = await boundedSource.content(boundedChapters[0]);
      expect(exactContent.images, hasLength(2));

      // Over maxPages throws instead of silently returning 2 pages.
      await expectLater(
        boundedSource.content(boundedChapters[1]),
        throwsA(
          isA<SourceException>().having(
            (e) => e.message,
            'message',
            contains('单话图片数超过 2 页限制'),
          ),
        ),
      );

      // Over maxChapterDepth throws instead of silently returning only 00.png.
      await expectLater(
        boundedSource.content(boundedChapters[2]),
        throwsA(
          isA<SourceException>().having(
            (e) => e.message,
            'message',
            contains('章节目录嵌套超过 1 层限制'),
          ),
        ),
      );

      // Over maxFolderEntries throws instead of silently stopping mid-folder.
      await expectLater(
        boundedSource.content(boundedChapters[3]),
        throwsA(
          isA<SourceException>().having(
            (e) => e.message,
            'message',
            contains('章节目录条目数超过 4 限制'),
          ),
        ),
      );
    });
  });

  group('LocalMangaSource batch catalog hiding and linking', () {
    test(
      'hideManyFromCatalog hides several works at once and restores them without touching originals',
      () async {
        final temp = await Directory.systemTemp.createTemp('local-batch-');
        final db = openTestDatabase();
        addTearDown(() async {
          await db.close();
          await temp.delete(recursive: true);
        });
        final localDir = await Directory(p.join(temp.path, 'local')).create();
        final seriesA = await Directory(
          p.join(localDir.path, 'Batch A'),
        ).create();
        final chapterA = await Directory(
          p.join(seriesA.path, 'Chapter 1'),
        ).create();
        final pageA = File(p.join(chapterA.path, '01.png'));
        await pageA.writeAsBytes(_png(11));
        final seriesB = await Directory(
          p.join(localDir.path, 'Batch B'),
        ).create();
        final chapterB = await Directory(
          p.join(seriesB.path, 'Chapter 1'),
        ).create();
        final pageB = File(p.join(chapterB.path, '01.png'));
        await pageB.writeAsBytes(_png(22));
        final external = File(p.join(temp.path, 'Linked Work.CBZ'));
        await external.writeAsBytes(_storedZip([('01.png', _png(33))]));
        final originals = {
          for (final path in [pageA.path, pageB.path, external.path])
            path: await File(path).readAsBytes(),
        };

        final prefs = memoryPreferences();
        final source = LocalMangaSource(
          preferences: prefs,
          resolveRoot: () async => localDir,
        );
        final linked = (await source.linkFiles([external.path])).single;
        expect(linked.title, 'Linked Work');
        final initial = await source.discover(source.feeds.first);
        expect(
          initial.map((item) => item.title),
          unorderedEquals(['Batch A', 'Batch B', 'Linked Work']),
        );
        final workA = initial.firstWhere((item) => item.title == 'Batch A');
        final workB = initial.firstWhere((item) => item.title == 'Batch B');
        final library = LibraryRepository(db);
        await library.addToLibrary(workA);
        await library.addToLibrary(linked);

        await source.hideManyFromCatalog([workA, workB, linked]);
        expect(
          source.hiddenWorks.values,
          unorderedEquals(['Batch A', 'Batch B', 'Linked Work']),
        );
        expect(await source.discover(source.feeds.first), isEmpty);
        expect(await source.search('Batch'), isEmpty);
        expect(await source.search('Linked'), isEmpty);
        // Hiding a catalog work is not a shelf removal; progress and files stay.
        expect(
          await library.isInLibrary(localMangaSourceId, workA.remoteId),
          isTrue,
        );
        for (final entry in originals.entries) {
          expect(await File(entry.key).readAsBytes(), entry.value);
        }
        expect(await external.exists(), isTrue);

        expect(
          await source.restoreManyToCatalog(source.hiddenWorks.keys.toList()),
          3,
        );
        expect(source.hiddenWorks, isEmpty);
        expect(
          (await source.discover(source.feeds.first)).map((i) => i.title),
          unorderedEquals(['Batch A', 'Batch B', 'Linked Work']),
        );

        await source.unlinkFiles([linked.remoteId]);
        expect(source.linkedFiles, isEmpty);
        expect(await external.exists(), isTrue);
        expect(await File(external.path).readAsBytes(), originals[external.path]);
        expect(
          (await source.discover(source.feeds.first)).map((i) => i.title),
          unorderedEquals(['Batch A', 'Batch B']),
        );

        // Linking the same original again clears any stale hidden marker.
        final relinked = (await source.linkFiles([external.path])).single;
        expect(relinked.title, 'Linked Work');
        expect(
          (await source.discover(source.feeds.first)).map((i) => i.title),
          contains('Linked Work'),
        );
        expect(await File(external.path).readAsBytes(), originals[external.path]);
      },
    );
  });

  group('LocalMangaSource UI, reader, bookmark and update integration', () {
    testWidgets(
      'MangaWorkspacePage browse tab opens 本地来源, refreshes newly added folder, and renders cover',
      (tester) async {
        final setup = (await tester.runAsync(() async {
          final temp = await Directory.systemTemp.createTemp(
            'local-ui-browse-',
          );
          final localDir = await Directory(
            p.join(temp.path, 'downloads', 'local'),
          ).create(recursive: true);
          final db = openTestDatabase();
          final prefs = memoryPreferences();
          await prefs.set('manga.workspace.tab', 2);
          return (temp: temp, localDir: localDir, db: db, prefs: prefs);
        }))!;

        final source = LocalMangaSource(
          resolveRoot: () async => setup.localDir,
        );
        final snapshot = SourceRegistrySnapshot(
          entries: [
            SourceEntry(
              descriptor: source.descriptor,
              source: source,
              enabled: true,
            ),
          ],
          failures: const [],
        );
        final router = AppRouter.create(initialLocation: AppRoutes.manga);
        final container = ProviderContainer(
          overrides: [
            databaseProvider.overrideWithValue(setup.db),
            preferencesProvider.overrideWithValue(setup.prefs),
            secureStoreProvider.overrideWithValue(MemorySecureStore()),
            localMangaRootOverrideProvider.overrideWithValue(setup.localDir),
            sourcesProvider.overrideWith(() => _StaticSources(snapshot)),
          ],
        );
        addTearDown(() async {
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pumpAndSettle();
          router.dispose();
          container.dispose();
          await tester.runAsync(() async {
            await setup.db.close();
            await setup.temp.delete(recursive: true);
          });
        });

        Future<void> waitForFinder(Finder finder, {int seconds = 5}) async {
          final deadline = DateTime.now().add(Duration(seconds: seconds));
          while (finder.evaluate().isEmpty &&
              DateTime.now().isBefore(deadline)) {
            await tester.runAsync(
              () => Future<void>.delayed(const Duration(milliseconds: 20)),
            );
            await tester.pump(const Duration(milliseconds: 50));
          }
          expect(
            finder,
            findsWidgets,
            reason:
                'Visible texts: ${tester.widgetList<Text>(find.byType(Text)).map((t) => t.data).join(' | ')}',
          );
        }

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: MaterialApp.router(routerConfig: router),
          ),
        );
        await waitForFinder(find.text('本地来源'));

        expect(find.byType(MangaWorkspacePage), findsOneWidget);
        expect(find.text('本地来源'), findsOneWidget);
        expect(find.text('本地文件夹 · 离线'), findsOneWidget);

        await tester.tap(find.text('本地来源'));
        await waitForFinder(find.text('未发现本地漫画'));
        expect(find.byType(MangaSourcePage), findsOneWidget);

        // Add a Komikku-structured series while the page is open, then refresh.
        await tester.runAsync(() async {
          final series = await Directory(
            p.join(setup.localDir.path, 'My Komikku Manga'),
          ).create();
          await File(p.join(series.path, 'cover.jpg')).writeAsBytes(_png(180));
          final ch1 = await Directory(p.join(series.path, 'Chapter 1'))
              .create();
          await File(p.join(ch1.path, '01.png')).writeAsBytes(_png(40));
        });

        await tester.tap(find.text('刷新目录'));
        await waitForFinder(find.text('My Komikku Manga'));

        expect(find.text('My Komikku Manga'), findsOneWidget);
        expect(find.text('未发现本地漫画'), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'CBZ chapter reads offline via streaming LocalArchiveImage, saves progress and hides downloads on DetailPage',
      (tester) async {
        final setup = (await tester.runAsync(() async {
          final temp = await Directory.systemTemp.createTemp(
            'local-cbz-reader-',
          );
          final localDir = await Directory(
            p.join(temp.path, 'downloads', 'local'),
          ).create(recursive: true);
          final series = await Directory(p.join(localDir.path, 'CBZ Work'))
              .create();
          final archive = zip.Archive()
            ..addFile(zip.ArchiveFile('sub/01.png', _png(10).length, _png(10)))
            ..addFile(zip.ArchiveFile('sub/02.png', _png(20).length, _png(20)))
            ..addFile(zip.ArchiveFile('sub/03.png', _png(30).length, _png(30)));
          await File(p.join(series.path, 'Chapter 1.cbz'))
              .writeAsBytes(zip.ZipEncoder().encode(archive));
          final db = openTestDatabase();
          final prefs = memoryPreferences();
          final source = LocalMangaSource(resolveRoot: () async => localDir);
          final item = (await source.discover(source.feeds.first)).single;
          final chapters = await source.chapters(item);
          return (
            temp: temp,
            localDir: localDir,
            db: db,
            prefs: prefs,
            source: source,
            item: item,
            chapters: chapters,
          );
        }))!;

        const platform = MethodChannel('triomi/platform');
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(platform, (_) async => null);

        final snapshot = SourceRegistrySnapshot(
          entries: [
            SourceEntry(
              descriptor: setup.source.descriptor,
              source: setup.source,
              enabled: true,
            ),
          ],
          failures: const [],
        );
        final container = ProviderContainer(
          overrides: [
            databaseProvider.overrideWithValue(setup.db),
            preferencesProvider.overrideWithValue(setup.prefs),
            secureStoreProvider.overrideWithValue(MemorySecureStore()),
            sourceHttpClientProvider.overrideWithValue(
              FakeHttpClient(
                (_) async => throw StateError('no network allowed'),
              ),
            ),
            localMangaRootOverrideProvider.overrideWithValue(setup.localDir),
            sourcesProvider.overrideWith(() => _StaticSources(snapshot)),
          ],
        );

        Future<void> settle() async {
          for (var i = 0; i < 16; i++) {
            await tester.runAsync(
              () => Future<void>.delayed(const Duration(milliseconds: 15)),
            );
            await tester.pump(Duration.zero);
          }
        }

        addTearDown(() async {
          await tester.pumpWidget(const SizedBox.shrink());
          await settle();
          container.dispose();
          await tester.pump(Duration.zero);
          await tester.runAsync(() async {
            await setup.db.close();
            await setup.temp.delete(recursive: true);
          });
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
              .setMockMethodCallHandler(platform, null);
        });

        // 1. DetailPage loads chapters, supports bookmarking/library, hides download button.
        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: MaterialApp(home: DetailPage(item: setup.item)),
          ),
        );
        final detailDeadline = DateTime.now().add(const Duration(seconds: 5));
        while (find.text('Chapter 1').evaluate().isEmpty &&
            DateTime.now().isBefore(detailDeadline)) {
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 20)),
          );
          await tester.pump(const Duration(milliseconds: 50));
        }
        expect(
          find.text('Chapter 1'),
          findsOneWidget,
          reason:
              'Visible texts: ${tester.widgetList<Text>(find.byType(Text)).map((t) => t.data).join(' | ')}',
        );
        expect(find.byTooltip('下载'), findsNothing);
        expect(
          find.byKey(const ValueKey('detail-chapter-download:0')),
          findsNothing,
        );

        // 2. MangaReaderPage opens CBZ chapter offline via LocalArchiveImage and saves progress.
        Widget reader() => UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            home: MangaReaderPage(
              args: MangaReaderArgs(
                item: setup.item,
                chapters: setup.chapters,
                initialIndex: 0,
              ),
            ),
          ),
        );
        await tester.pumpWidget(reader());
        final deadline = DateTime.now().add(const Duration(seconds: 5));
        while (find.byType(Slider).evaluate().isEmpty &&
            DateTime.now().isBefore(deadline)) {
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 15)),
          );
          await tester.pump(Duration.zero);
        }
        expect(find.byType(Slider), findsOneWidget);
        expect(find.text('1/3'), findsOneWidget);

        tester.widget<Slider>(find.byType(Slider)).onChanged!(2);
        await tester.pump(Duration.zero);
        await tester.pump(const Duration(milliseconds: 250));
        await settle();
        expect(
          await tester.runAsync(
            () => LibraryRepository(setup.db).chapterPositionOf(
              localMangaSourceId,
              setup.item.remoteId,
              setup.chapters.single.remoteId,
            ),
          ),
          1,
        );

        // Reopen restores saved page 2/3.
        await tester.pumpWidget(const SizedBox.shrink());
        await settle();
        await tester.pumpWidget(reader());
        final reopenDeadline = DateTime.now().add(const Duration(seconds: 5));
        while (find.byType(Slider).evaluate().isEmpty &&
            DateTime.now().isBefore(reopenDeadline)) {
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 15)),
          );
          await tester.pump(Duration.zero);
        }
        expect(find.text('2/3'), findsOneWidget);
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox.shrink());
        await settle();
      },
    );

    testWidgets(
      'MediaCover blocks file:// and triomi-local-zip:// from non-local sources',
      (tester) async {
        final temp = (await tester.runAsync(
          () => Directory.systemTemp.createTemp('cover-boundary-'),
        ))!;
        final file = (await tester.runAsync(
          () => File(p.join(temp.path, 'secret.png')).writeAsBytes(_png(123)),
        ))!;
        final http = FakeHttpClient(
          (_) async => throw StateError('no network'),
        );
        addTearDown(() async {
          await tester.runAsync(() => temp.delete(recursive: true));
        });
        await tester.pumpWidget(
          ProviderScope(
            overrides: [sourceHttpClientProvider.overrideWithValue(http)],
            child: MaterialApp(
              home: Column(
                children: [
                  SizedBox(
                    width: 60,
                    height: 80,
                    child: MediaCover(
                      url: Uri.file(file.path).toString(),
                      sourceId: 'mangadex',
                    ),
                  ),
                  SizedBox(
                    width: 60,
                    height: 80,
                    child: MediaCover(
                      url: LocalArchiveImageUri(
                        archivePath: p.join(temp.path, 'a.cbz'),
                        entryName: '1.png',
                      ).encode(),
                      sourceId: 'mangadex',
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
        await tester.pump();
        expect(find.byType(Image), findsNothing);
        expect(http.requests, isEmpty);
      },
    );

    test('MangaUpdateService discovers newly dropped local chapters without auto-downloading them', () async {
      final temp = await Directory.systemTemp.createTemp('local-updates-');
      final db = openTestDatabase();
      addTearDown(() async {
        await db.close();
        await temp.delete(recursive: true);
      });
      final localDir = await Directory(p.join(temp.path, 'downloads', 'local'))
          .create(recursive: true);
      final series = await Directory(p.join(localDir.path, 'Updating Series'))
          .create();
      final ch1 = await Directory(p.join(series.path, 'Chapter 1')).create();
      await File(p.join(ch1.path, '01.png')).writeAsBytes(_png(10));

      final source = LocalMangaSource(resolveRoot: () async => localDir);
      final item = (await source.discover(source.feeds.first)).single;
      final initialChapters = await source.chapters(item);
      final library = LibraryRepository(db);
      await library.addToLibrary(item);
      await library.saveChapters(
        itemSourceId: item.sourceId,
        itemRemoteId: item.remoteId,
        chapters: initialChapters,
      );

      // Drop Chapter 2 into local folder.
      final ch2 = await Directory(p.join(series.path, 'Chapter 2')).create();
      await File(p.join(ch2.path, '01.png')).writeAsBytes(_png(20));

      var downloadCalls = 0;
      final service = MangaUpdateService(
        db: db,
        snapshot: () async => SourceRegistrySnapshot(
          entries: [
            SourceEntry(
              descriptor: source.descriptor,
              source: source,
              enabled: true,
            ),
          ],
          failures: const [],
        ),
        options: const MangaUpdateOptions(autoDownload: true),
        constraintsAllow: () async => true,
        downloadNew: (_, _, _) async => downloadCalls++,
      );
      addTearDown(service.dispose);

      await service.enqueue();
      await service.run();

      final chapters = await library.loadChapters(item.sourceId, item.remoteId);
      expect(chapters.map((c) => c.title).toList(), ['Chapter 1', 'Chapter 2']);
      expect(downloadCalls, 0);
      expect(await db.select(db.mangaAutoDownloadIntents).get(), isEmpty);
    });

    testWidgets(
      'MangaSourcePage shows retryable short error on local root creation failure and recovers on retry',
      (tester) async {
        final setup = (await tester.runAsync(() async {
          final temp = await Directory.systemTemp.createTemp('local-ui-error-');
          final blocker = await File(p.join(temp.path, 'blocked'))
              .writeAsString('file blocks dir creation');
          final localDir = Directory(
            p.join(blocker.path, 'downloads', 'local'),
          );
          final db = openTestDatabase();
          final prefs = memoryPreferences();
          return (
            temp: temp,
            blocker: blocker,
            localDir: localDir,
            db: db,
            prefs: prefs,
          );
        }))!;

        final source = LocalMangaSource(
          resolveRoot: () async => setup.localDir,
        );
        final snapshot = SourceRegistrySnapshot(
          entries: [
            SourceEntry(
              descriptor: source.descriptor,
              source: source,
              enabled: true,
            ),
          ],
          failures: const [],
        );
        final container = ProviderContainer(
          overrides: [
            databaseProvider.overrideWithValue(setup.db),
            preferencesProvider.overrideWithValue(setup.prefs),
            secureStoreProvider.overrideWithValue(MemorySecureStore()),
            sourcesProvider.overrideWith(() => _StaticSources(snapshot)),
          ],
        );
        addTearDown(() async {
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pumpAndSettle();
          container.dispose();
          await tester.runAsync(() async {
            await setup.db.close();
            await setup.temp.delete(recursive: true);
          });
        });

        Future<void> waitForFinder(Finder finder, {int seconds = 5}) async {
          final deadline = DateTime.now().add(Duration(seconds: seconds));
          while (finder.evaluate().isEmpty &&
              DateTime.now().isBefore(deadline)) {
            await tester.runAsync(
              () => Future<void>.delayed(const Duration(milliseconds: 20)),
            );
            await tester.pump(const Duration(milliseconds: 50));
          }
          expect(
            finder,
            findsWidgets,
            reason:
                'Visible texts: ${tester.widgetList<Text>(find.byType(Text)).map((t) => t.data).join(' | ')}',
          );
        }

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: const MaterialApp(
              home: MangaSourcePage(sourceId: localMangaSourceId),
            ),
          ),
        );

        // Must show a short retryable error, NOT "未发现本地漫画".
        await waitForFinder(find.text('重试当前来源'));
        expect(find.text('未发现本地漫画'), findsNothing);
        expect(find.textContaining('本地漫画目录'), findsWidgets);

        // Remove blocking file, populate a manga, and retry.
        await tester.runAsync(() async {
          await setup.blocker.delete();
          final series = await Directory(
            p.join(setup.localDir.path, 'Recovered Series'),
          ).create(recursive: true);
          final ch1 = await Directory(p.join(series.path, 'Ch 1')).create();
          await File(p.join(ch1.path, '01.png')).writeAsBytes(_png(50));
        });

        await tester.tap(find.text('重试当前来源'));
        await waitForFinder(find.text('Recovered Series'));
        expect(find.text('重试当前来源'), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'MangaSourcePage uses dedicated localManga.rootPath directly and preserves global downloads.storageRootPath across pick, cancel, and reset',
      (tester) async {
        final setup = (await tester.runAsync(() async {
          final temp = await Directory.systemTemp.createTemp('local-ui-pick-');
          final defaultDocs = await Directory(p.join(temp.path, 'default-docs'))
              .create();
          final globalDownloadRoot = await Directory(
            p.join(temp.path, 'global-downloads-root'),
          ).create();
          final globalSeries = await Directory(
            p.join(
              globalDownloadRoot.path,
              'downloads',
              'local',
              'Global Fallback Work',
            ),
          ).create(recursive: true);
          final globalCh1 = await Directory(
            p.join(globalSeries.path, 'Chapter 1'),
          ).create();
          await File(p.join(globalCh1.path, '01.png')).writeAsBytes(_png(45));

          // Dedicated manga root holds series directories directly (no downloads/local).
          final dedicatedMangaRoot = await Directory(
            p.join(temp.path, 'my-comics-direct'),
          ).create();
          final directSeries = await Directory(
            p.join(dedicatedMangaRoot.path, 'Picked Direct Work'),
          ).create();
          final ch1 = await Directory(p.join(directSeries.path, 'Chapter 1'))
              .create();
          await File(p.join(ch1.path, '01.png')).writeAsBytes(_png(70));

          final db = openTestDatabase();
          final prefs = memoryPreferences();
          await prefs.set(
            DownloadService.storageRootKey,
            globalDownloadRoot.path,
          );
          return (
            temp: temp,
            defaultDocs: defaultDocs,
            globalDownloadRoot: globalDownloadRoot,
            dedicatedMangaRoot: dedicatedMangaRoot,
            db: db,
            prefs: prefs,
          );
        }))!;

        String? nextPickedPath;
        const platform = MethodChannel('triomi/platform');
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(platform, (call) async {
              if (call.method == 'pickDirectory') {
                return nextPickedPath;
              }
              return null;
            });

        final source = LocalMangaSource(
          resolveRoot: () => resolveLocalMangaRoot(
            setup.prefs,
            documentsDirectory: () async => setup.defaultDocs,
            isAndroid: false,
          ),
        );
        final snapshot = SourceRegistrySnapshot(
          entries: [
            SourceEntry(
              descriptor: source.descriptor,
              source: source,
              enabled: true,
            ),
          ],
          failures: const [],
        );
        final container = ProviderContainer(
          overrides: [
            databaseProvider.overrideWithValue(setup.db),
            preferencesProvider.overrideWithValue(setup.prefs),
            secureStoreProvider.overrideWithValue(MemorySecureStore()),
            sourcesProvider.overrideWith(() => _StaticSources(snapshot)),
          ],
        );
        addTearDown(() async {
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pumpAndSettle();
          container.dispose();
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
              .setMockMethodCallHandler(platform, null);
          await tester.runAsync(() async {
            await setup.db.close();
            await setup.temp.delete(recursive: true);
          });
        });

        Future<void> waitForFinder(Finder finder, {int seconds = 5}) async {
          final deadline = DateTime.now().add(Duration(seconds: seconds));
          while (finder.evaluate().isEmpty &&
              DateTime.now().isBefore(deadline)) {
            await tester.runAsync(
              () => Future<void>.delayed(const Duration(milliseconds: 20)),
            );
            await tester.pump(const Duration(milliseconds: 50));
          }
          expect(
            finder,
            findsWidgets,
            reason:
                'Visible texts: ${tester.widgetList<Text>(find.byType(Text)).map((t) => t.data).join(' | ')}',
          );
        }

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: const MaterialApp(
              home: MangaSourcePage(sourceId: localMangaSourceId),
            ),
          ),
        );

        // Initially falls back to downloads.storageRootPath -> downloads/local.
        await waitForFinder(find.text('Global Fallback Work'));
        expect(setup.prefs.get<String>(localMangaRootPathKey), isNull);
        expect(
          setup.prefs.get<String>(DownloadService.storageRootKey),
          setup.globalDownloadRoot.path,
        );

        // 1. Cancel directory picker: neither localManga.rootPath nor global storageRootKey changes.
        nextPickedPath = null;
        await tester.tap(find.byTooltip('来源更多'));
        await tester.pumpAndSettle();
        expect(find.text('恢复默认目录'), findsNothing);
        await tester.tap(find.text('选择漫画目录'));
        await tester.pumpAndSettle();
        expect(setup.prefs.get<String>(localMangaRootPathKey), isNull);
        expect(
          setup.prefs.get<String>(DownloadService.storageRootKey),
          setup.globalDownloadRoot.path,
        );
        expect(find.text('Global Fallback Work'), findsOneWidget);

        // 2. Pick dedicated folder: used directly without downloads/local, global key untouched.
        nextPickedPath = setup.dedicatedMangaRoot.path;
        await tester.tap(find.byTooltip('来源更多'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('选择漫画目录'));
        await waitForFinder(find.text('Picked Direct Work'));
        expect(find.text('Global Fallback Work'), findsNothing);
        expect(
          setup.prefs.get<String>(localMangaRootPathKey),
          storagePathIdentity(setup.dedicatedMangaRoot.path),
        );
        expect(
          setup.prefs.get<String>(DownloadService.storageRootKey),
          setup.globalDownloadRoot.path,
        );

        // 3. Reset removes only localManga.rootPath, preserves global downloads.storageRootPath.
        await tester.tap(find.byTooltip('来源更多'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('恢复默认目录'));
        await waitForFinder(find.text('Global Fallback Work'));
        expect(find.text('Picked Direct Work'), findsNothing);
        expect(setup.prefs.get<String>(localMangaRootPathKey), isNull);
        expect(
          setup.prefs.get<String>(DownloadService.storageRootKey),
          setup.globalDownloadRoot.path,
        );
        expect(tester.takeException(), isNull);
      },
      variant: TargetPlatformVariant.only(TargetPlatform.windows),
    );

    testWidgets(
      'MangaSourcePage reports local root write and reset errors in UI and allows retry',
      (tester) async {
        final setup = (await tester.runAsync(() async {
          final temp = await Directory.systemTemp.createTemp('local-ui-werr-');
          final defaultDocs = await Directory(p.join(temp.path, 'default-docs'))
              .create();
          final globalDownloadRoot = await Directory(
            p.join(temp.path, 'global-downloads'),
          ).create();
          final dedicatedMangaRoot = await Directory(
            p.join(temp.path, 'retry-comics'),
          ).create();
          final series = await Directory(
            p.join(dedicatedMangaRoot.path, 'Retry Direct Work'),
          ).create();
          final ch1 = await Directory(p.join(series.path, 'Ch 1')).create();
          await File(p.join(ch1.path, '01.png')).writeAsBytes(_png(95));
          final db = openTestDatabase();
          final prefs = _FailingWritePreferences();
          await prefs.set(
            DownloadService.storageRootKey,
            globalDownloadRoot.path,
          );
          return (
            temp: temp,
            defaultDocs: defaultDocs,
            globalDownloadRoot: globalDownloadRoot,
            dedicatedMangaRoot: dedicatedMangaRoot,
            db: db,
            prefs: prefs,
          );
        }))!;

        const platform = MethodChannel('triomi/platform');
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(platform, (call) async {
              if (call.method == 'pickDirectory') {
                return setup.dedicatedMangaRoot.path;
              }
              return null;
            });

        final source = LocalMangaSource(
          resolveRoot: () => resolveLocalMangaRoot(
            setup.prefs,
            documentsDirectory: () async => setup.defaultDocs,
            isAndroid: false,
          ),
        );
        final snapshot = SourceRegistrySnapshot(
          entries: [
            SourceEntry(
              descriptor: source.descriptor,
              source: source,
              enabled: true,
            ),
          ],
          failures: const [],
        );
        final container = ProviderContainer(
          overrides: [
            databaseProvider.overrideWithValue(setup.db),
            preferencesProvider.overrideWithValue(setup.prefs),
            secureStoreProvider.overrideWithValue(MemorySecureStore()),
            sourcesProvider.overrideWith(() => _StaticSources(snapshot)),
          ],
        );
        addTearDown(() async {
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pumpAndSettle();
          container.dispose();
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
              .setMockMethodCallHandler(platform, null);
          await tester.runAsync(() async {
            await setup.db.close();
            await setup.temp.delete(recursive: true);
          });
        });

        Future<void> waitForFinder(Finder finder, {int seconds = 5}) async {
          final deadline = DateTime.now().add(Duration(seconds: seconds));
          while (finder.evaluate().isEmpty &&
              DateTime.now().isBefore(deadline)) {
            await tester.runAsync(
              () => Future<void>.delayed(const Duration(milliseconds: 20)),
            );
            await tester.pump(const Duration(milliseconds: 50));
          }
          expect(
            finder,
            findsWidgets,
            reason:
                'Visible texts: ${tester.widgetList<Text>(find.byType(Text)).map((t) => t.data).join(' | ')}',
          );
        }

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: const MaterialApp(
              home: MangaSourcePage(sourceId: localMangaSourceId),
            ),
          ),
        );

        await waitForFinder(find.text('选择漫画目录'));

        // 1. Inject flush failure on save -> SnackBar feedback + rollback + retry succeeds.
        setup.prefs.failFlush = true;
        await tester.tap(find.text('选择漫画目录'));
        await waitForFinder(find.text('本地目录保存失败'));
        await tester.pumpAndSettle();
        expect(find.text('重试'), findsOneWidget);
        expect(setup.prefs.get<String>(localMangaRootPathKey), isNull);
        expect(
          setup.prefs.get<String>(DownloadService.storageRootKey),
          setup.globalDownloadRoot.path,
        );

        setup.prefs.failFlush = false;
        await tester.tap(find.text('重试'));
        await waitForFinder(find.text('Retry Direct Work'));
        expect(
          setup.prefs.get<String>(localMangaRootPathKey),
          storagePathIdentity(setup.dedicatedMangaRoot.path),
        );
        expect(
          setup.prefs.get<String>(DownloadService.storageRootKey),
          setup.globalDownloadRoot.path,
        );

        // 2. Inject remove failure on reset -> SnackBar feedback + retry succeeds.
        setup.prefs.failRemove = true;
        await tester.tap(find.byTooltip('来源更多'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('恢复默认目录'));
        await waitForFinder(find.text('恢复默认目录失败'));
        await tester.pumpAndSettle();
        expect(find.text('重试'), findsOneWidget);
        expect(
          setup.prefs.get<String>(localMangaRootPathKey),
          storagePathIdentity(setup.dedicatedMangaRoot.path),
        );
        expect(
          setup.prefs.get<String>(DownloadService.storageRootKey),
          setup.globalDownloadRoot.path,
        );

        setup.prefs.failRemove = false;
        await tester.tap(find.text('重试'));
        await waitForFinder(find.text('未发现本地漫画'));
        expect(setup.prefs.get<String>(localMangaRootPathKey), isNull);
        expect(
          setup.prefs.get<String>(DownloadService.storageRootKey),
          setup.globalDownloadRoot.path,
        );
        expect(tester.takeException(), isNull);
      },
      variant: TargetPlatformVariant.only(TargetPlatform.windows),
    );

    testWidgets(
      'LocalComicLibraryPage batch unlinks selected files and keeps originals',
      (tester) async {
        final setup = (await tester.runAsync(() async {
          final temp = await Directory.systemTemp.createTemp('local-unlink-ui-');
          final localDir = await Directory(p.join(temp.path, 'local')).create();
          final fileA = File(p.join(temp.path, 'A.CBZ'));
          await fileA.writeAsBytes(_storedZip([('01.png', _png(51))]));
          final fileB = File(p.join(temp.path, 'B.CBZ'));
          await fileB.writeAsBytes(_storedZip([('01.png', _png(52))]));
          final db = openTestDatabase();
          final prefs = memoryPreferences();
          final source = LocalMangaSource(
            preferences: prefs,
            resolveRoot: () async => localDir,
          );
          final linked = await source.linkFiles([fileA.path, fileB.path]);
          final originals = {
            for (final path in [fileA.path, fileB.path])
              path: await File(path).readAsBytes(),
          };
          return (
            temp: temp,
            localDir: localDir,
            db: db,
            prefs: prefs,
            source: source,
            linked: linked,
            originals: originals,
          );
        }))!;
        final snapshot = SourceRegistrySnapshot(
          entries: [
            SourceEntry(
              descriptor: setup.source.descriptor,
              source: setup.source,
              enabled: true,
            ),
          ],
          failures: const [],
        );
        final container = ProviderContainer(
          overrides: [
            databaseProvider.overrideWithValue(setup.db),
            preferencesProvider.overrideWithValue(setup.prefs),
            localMangaRootOverrideProvider.overrideWithValue(setup.localDir),
            sourcesProvider.overrideWith(() => _StaticSources(snapshot)),
          ],
        );
        addTearDown(() async {
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pumpAndSettle();
          container.dispose();
          await tester.runAsync(() async {
            await setup.db.close();
            await setup.temp.delete(recursive: true);
          });
        });

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: const MaterialApp(home: LocalComicLibraryPage()),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('A'), findsWidgets);
        expect(find.text('B'), findsWidgets);

        await tester.longPress(find.text('A'));
        await tester.pumpAndSettle();
        expect(find.text('已选 1 个文件'), findsOneWidget);
        await tester.tap(find.text('B'));
        await tester.pumpAndSettle();
        expect(find.text('已选 2 个文件'), findsOneWidget);

        await tester.tap(find.text('取消关联'));
        await tester.pumpAndSettle();
        expect(find.text('取消关联 2 个文件？'), findsOneWidget);
        await tester.tap(find.widgetWithText(FilledButton, '确认取消关联'));
        for (var i = 0; i < 120 && find.text('A').evaluate().isNotEmpty; i++) {
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 20)),
          );
          await tester.pump(const Duration(milliseconds: 50));
        }
        expect(find.text('A'), findsNothing);
        expect(find.text('B'), findsNothing);
        expect(setup.source.linkedFiles, isEmpty);
        for (final entry in setup.originals.entries) {
          expect(
            await tester.runAsync(() => File(entry.key).readAsBytes()),
            entry.value,
          );
        }
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump(const Duration(milliseconds: 1));
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'MangaSourcePage multi-select adds local works and hides them from the catalog keeping originals',
      (tester) async {
        final setup = (await tester.runAsync(() async {
          final temp = await Directory.systemTemp.createTemp('local-batch-ui-');
          final localDir = await Directory(p.join(temp.path, 'local')).create();
          final seriesA = await Directory(
            p.join(localDir.path, 'Batch A'),
          ).create();
          final chapterA = await Directory(
            p.join(seriesA.path, 'Chapter 1'),
          ).create();
          final pageA = File(p.join(chapterA.path, '01.png'));
          await pageA.writeAsBytes(_png(41));
          final seriesB = await Directory(
            p.join(localDir.path, 'Batch B'),
          ).create();
          final chapterB = await Directory(
            p.join(seriesB.path, 'Chapter 1'),
          ).create();
          final pageB = File(p.join(chapterB.path, '01.png'));
          await pageB.writeAsBytes(_png(42));
          final external = File(p.join(temp.path, 'Linked Work.CBZ'));
          await external.writeAsBytes(_storedZip([('01.png', _png(43))]));
          final originals = {
            for (final path in [pageA.path, pageB.path, external.path])
              path: await File(path).readAsBytes(),
          };
          final db = openTestDatabase();
          final prefs = memoryPreferences();
          final source = LocalMangaSource(
            preferences: prefs,
            resolveRoot: () async => localDir,
          );
          final linked = (await source.linkFiles([external.path])).single;
          final works = await source.discover(source.feeds.first);
          return (
            temp: temp,
            localDir: localDir,
            db: db,
            prefs: prefs,
            source: source,
            works: works,
            external: external,
            originals: originals,
            linked: linked,
          );
        }))!;
        final snapshot = SourceRegistrySnapshot(
          entries: [
            SourceEntry(
              descriptor: setup.source.descriptor,
              source: setup.source,
              enabled: true,
            ),
          ],
          failures: const [],
        );
        final container = ProviderContainer(
          overrides: [
            databaseProvider.overrideWithValue(setup.db),
            preferencesProvider.overrideWithValue(setup.prefs),
            secureStoreProvider.overrideWithValue(MemorySecureStore()),
            sourcesProvider.overrideWith(() => _StaticSources(snapshot)),
          ],
        );
        addTearDown(() async {
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pumpAndSettle();
          container.dispose();
          await tester.runAsync(() async {
            await setup.db.close();
            await setup.temp.delete(recursive: true);
          });
        });

        Future<void> waitForFinder(Finder finder, {int seconds = 5}) async {
          final deadline = DateTime.now().add(Duration(seconds: seconds));
          while (finder.evaluate().isEmpty &&
              DateTime.now().isBefore(deadline)) {
            await tester.runAsync(
              () => Future<void>.delayed(const Duration(milliseconds: 20)),
            );
            await tester.pump(const Duration(milliseconds: 50));
          }
          expect(
            finder,
            findsWidgets,
            reason:
                'Visible texts: ${tester.widgetList<Text>(find.byType(Text)).map((t) => t.data).join(' | ')}',
          );
        }

        Future<void> waitForGone(Finder finder, {int seconds = 5}) async {
          final deadline = DateTime.now().add(Duration(seconds: seconds));
          while (finder.evaluate().isNotEmpty &&
              DateTime.now().isBefore(deadline)) {
            await tester.runAsync(
              () => Future<void>.delayed(const Duration(milliseconds: 20)),
            );
            await tester.pump(const Duration(milliseconds: 50));
          }
          expect(finder, findsNothing);
        }

        Finder workCard(String title) => find.ancestor(
          of: find.text(title),
          matching: find.byType(MangaSourceCard),
        );

        Future<void> tapWork(String title) async {
          final card = workCard(title);
          await tester.ensureVisible(card);
          await tester.pumpAndSettle();
          await tester.tap(card);
          await tester.pumpAndSettle();
        }

        Future<void> longPressWork(String title) async {
          final card = workCard(title);
          await tester.ensureVisible(card);
          await tester.pumpAndSettle();
          await tester.longPress(card);
          await tester.pumpAndSettle();
        }

        Future<void> dismissSnackBar() async {
          tester
              .state<ScaffoldMessengerState>(find.byType(ScaffoldMessenger))
              .hideCurrentSnackBar();
          await tester.pumpAndSettle();
        }

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: const MaterialApp(
              home: MangaSourcePage(sourceId: localMangaSourceId),
            ),
          ),
        );
        await waitForFinder(find.text('Batch A'));
        await waitForFinder(find.text('Linked Work'));

        // Long press starts multi-select; tapping toggles more works.
        await longPressWork('Batch A');
        expect(find.text('已选 1'), findsOneWidget);
        await tapWork('Batch B');
        expect(find.text('已选 2'), findsOneWidget);
        await tester.tap(find.text('全选'));
        await tester.pumpAndSettle();
        expect(find.text('已选 3'), findsOneWidget);

        await tester.tap(find.text('加入书架'));
        await tester.pumpAndSettle();
        await tester.tap(find.widgetWithText(FilledButton, '确认'));
        await waitForFinder(find.textContaining('已加入书架'));
        final library = LibraryRepository(setup.db);
        for (final work in setup.works) {
          expect(
            await tester.runAsync(
              () => library.isInLibrary(localMangaSourceId, work.remoteId),
            ),
            isTrue,
          );
        }
        expect(find.text('已选 3'), findsNothing);
        await dismissSnackBar();

        await longPressWork('Batch A');
        await tapWork('Batch B');
        await tapWork('Linked Work');
        expect(find.text('已选 3'), findsOneWidget);
        await tester.tap(find.text('移出本地来源'));
        await tester.pumpAndSettle();
        await tester.tap(find.widgetWithText(FilledButton, '确认'));
        await waitForGone(find.text('Batch A'));
        await waitForGone(find.text('Linked Work'));
        expect(find.text('已选 3'), findsNothing);
        expect(setup.source.hiddenWorks, hasLength(3));
        for (final work in setup.works) {
          expect(
            await tester.runAsync(
              () => library.isInLibrary(localMangaSourceId, work.remoteId),
            ),
            isFalse,
          );
        }
        for (final entry in setup.originals.entries) {
          expect(
            await tester.runAsync(() => File(entry.key).readAsBytes()),
            entry.value,
          );
        }

        // The removed works stay restorable while their files remain on disk.
        await tester.tap(find.byTooltip('来源更多'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('已移除作品'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('恢复全部'));
        await waitForFinder(workCard('Batch A'));
        await waitForFinder(workCard('Linked Work'));
        expect(setup.source.hiddenWorks, isEmpty);
        expect(tester.takeException(), isNull);
      },
    );
  });

  testWidgets(
    'iOS defaults to the Files-visible Documents folder without querying Android storage',
    (_) async {
      final docs = Directory(p.join(Directory.systemTemp.path, 'Documents'));
      final root = await resolveLocalMangaRoot(
        memoryPreferences(),
        documentsDirectory: () async => docs,
        externalStorageDirectory: () async {
          fail('iOS must not query Android external storage');
        },
      );
      expect(root.path, p.join(docs.path, 'downloads', 'local'));
    },
    variant: TargetPlatformVariant.only(TargetPlatform.iOS),
  );

  testWidgets(
    'MangaSourcePage on iOS offers both the Files-visible default and a folder picker',
    (tester) async {
      final setup = (await tester.runAsync(() async {
        final temp = await Directory.systemTemp.createTemp('local-ios-ui-');
        final docs = await Directory(p.join(temp.path, 'Documents')).create();
        final db = openTestDatabase();
        final prefs = memoryPreferences();
        return (temp: temp, docs: docs, db: db, prefs: prefs);
      }))!;

      final source = LocalMangaSource(
        resolveRoot: () => resolveLocalMangaRoot(
          setup.prefs,
          documentsDirectory: () async => setup.docs,
          isAndroid: false,
        ),
      );
      final snapshot = SourceRegistrySnapshot(
        entries: [
          SourceEntry(
            descriptor: source.descriptor,
            source: source,
            enabled: true,
          ),
        ],
        failures: const [],
      );
      final container = ProviderContainer(
        overrides: [
          databaseProvider.overrideWithValue(setup.db),
          preferencesProvider.overrideWithValue(setup.prefs),
          secureStoreProvider.overrideWithValue(MemorySecureStore()),
          sourcesProvider.overrideWith(() => _StaticSources(snapshot)),
        ],
      );
      addTearDown(() async {
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpAndSettle();
        container.dispose();
        await tester.runAsync(() async {
          await setup.db.close();
          await setup.temp.delete(recursive: true);
        });
      });

      Future<void> waitForFinder(Finder finder, {int seconds = 5}) async {
        final deadline = DateTime.now().add(Duration(seconds: seconds));
        while (finder.evaluate().isEmpty && DateTime.now().isBefore(deadline)) {
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 20)),
          );
          await tester.pump(const Duration(milliseconds: 50));
        }
        expect(finder, findsWidgets);
      }

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(
            home: MangaSourcePage(sourceId: localMangaSourceId),
          ),
        ),
      );
      await waitForFinder(find.text('未发现本地漫画'));
      expect(find.text(localMangaIosFilesHint), findsOneWidget);
      expect(find.text('选择漫画文件夹'), findsOneWidget);
      expect(find.byTooltip('本地文件管理'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.iOS),
  );
}

Uint8List _png(int red) {
  final result = BytesBuilder()..add([137, 80, 78, 71, 13, 10, 26, 10]);
  void chunk(String type, List<int> bytes) {
    final body = [...ascii.encode(type), ...bytes];
    final length = ByteData(4)..setUint32(0, bytes.length);
    final crc = ByteData(4)..setUint32(0, zip.getCrc32(body));
    result
      ..add(length.buffer.asUint8List())
      ..add(body)
      ..add(crc.buffer.asUint8List());
  }

  final header = ByteData(13)
    ..setUint32(0, 1)
    ..setUint32(4, 1)
    ..setUint8(8, 8)
    ..setUint8(9, 6);
  chunk('IHDR', header.buffer.asUint8List());
  chunk('IDAT', zlib.encode([0, red & 0xff, 80, 160, 255]));
  chunk('IEND', const []);
  return result.takeBytes();
}

Uint8List _storedZip(
  List<(String, List<int>)> entries, {
  bool corruptCrc = false,
}) {
  final out = BytesBuilder();
  final central = BytesBuilder();
  var offset = 0;
  void u16(BytesBuilder b, int v) =>
      b.add((ByteData(2)..setUint16(0, v, Endian.little)).buffer.asUint8List());
  void u32(BytesBuilder b, int v) =>
      b.add((ByteData(4)..setUint32(0, v, Endian.little)).buffer.asUint8List());

  for (final (name, data) in entries) {
    final nameBytes = utf8.encode(name);
    final crc = corruptCrc
        ? (zip.getCrc32(data) ^ 0xffffffff)
        : zip.getCrc32(data);
    final local = BytesBuilder();
    u32(local, 0x04034b50);
    u16(local, 20);
    u16(local, 0);
    u16(local, 0);
    u16(local, 0);
    u16(local, 0);
    u32(local, crc);
    u32(local, data.length);
    u32(local, data.length);
    u16(local, nameBytes.length);
    u16(local, 0);
    local
      ..add(nameBytes)
      ..add(data);
    final localBytes = local.takeBytes();
    out.add(localBytes);

    u32(central, 0x02014b50);
    u16(central, 20);
    u16(central, 20);
    u16(central, 0);
    u16(central, 0);
    u16(central, 0);
    u16(central, 0);
    u32(central, crc);
    u32(central, data.length);
    u32(central, data.length);
    u16(central, nameBytes.length);
    u16(central, 0);
    u16(central, 0);
    u16(central, 0);
    u16(central, 0);
    u32(central, 0);
    u32(central, offset);
    central.add(nameBytes);
    offset += localBytes.length;
  }

  final centralBytes = central.takeBytes();
  out.add(centralBytes);
  u32(out, 0x06054b50);
  u16(out, 0);
  u16(out, 0);
  u16(out, entries.length);
  u16(out, entries.length);
  u32(out, centralBytes.length);
  u32(out, offset);
  u16(out, 0);
  return out.takeBytes();
}
