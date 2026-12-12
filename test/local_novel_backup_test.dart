import 'dart:convert';
import 'dart:io';

import 'package:archive/archive_io.dart';
import 'package:crypto/crypto.dart';
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:triomi/core/backup/backup_location.dart';
import 'package:triomi/core/backup/backup_service.dart';
import 'package:triomi/core/backup/local_novel_backup_files.dart';
import 'package:triomi/core/db/app_database.dart';
import 'package:triomi/core/models/chapter.dart';
import 'package:triomi/core/models/media_item.dart';
import 'package:triomi/core/models/media_type.dart';
import 'package:triomi/features/library/data/library_repository.dart';

import 'fixtures/fake_http_client.dart';
import 'fixtures/fake_preferences.dart';
import 'fixtures/test_database.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory temporary;
  late Directory documents;
  const paths = MethodChannel('plugins.flutter.io/path_provider');
  setUp(() async {
    temporary = await Directory.systemTemp.createTemp('local-novel-backup-');
    documents = await Directory('${temporary.path}/documents').create();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(paths, (_) async => documents.path);
  });
  tearDown(() async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(paths, null);
    await temporary.delete(recursive: true);
  });

  String digest(String text) => sha256.convert(utf8.encode(text)).toString();

  BackupService service(AppDatabase db) => BackupService(
    database: db,
    preferences: memoryPreferences(),
    http: FakeHttpClient((_) async => throw StateError('must stay offline')),
  );

  Future<({MediaItem item, String id})> addBook(
    AppDatabase db,
    String text,
  ) async {
    final id = digest(text);
    final directory = await Directory('${documents.path}/local-novels/$id')
        .create(recursive: true);
    await File('${directory.path}/book.txt').writeAsString(text);
    await File('${directory.path}/book.json').writeAsString(
      jsonEncode({
        'version': 1,
        'format': 'txt',
        'title': '本地书',
        'metadata': {'title': '本地书', 'author': '作者', 'sections': <Object?>[]},
        'pages': null,
      }),
    );
    final item = MediaItem(
      sourceId: 'local-novel',
      remoteId: id,
      type: MediaType.novel,
      title: '本地书',
      author: '作者',
      url: 'triomi-local-book:txt',
    );
    final library = LibraryRepository(db);
    await library.addToLibrary(item);
    await library.saveChapters(
      itemSourceId: item.sourceId,
      itemRemoteId: item.remoteId,
      chapters: [
        Chapter(
          sourceId: item.sourceId,
          remoteId: '$id:1',
          title: '第一章',
          number: 1,
        ),
      ],
    );
    await (db.update(db.libraryEntries)..where(
          (row) =>
              row.sourceId.equals(item.sourceId) &
              row.remoteId.equals(item.remoteId),
        ))
        .write(const LibraryEntriesCompanion(progress: Value(0.42)));
    return (item: item, id: id);
  }

  test(
    'full local backup restores local novel bytes, sidecar and progress',
    () async {
      final source = openTestDatabase(), target = openTestDatabase();
      addTearDown(source.close);
      addTearDown(target.close);
      final book = await addBook(source, '第一章正文');
      final exported = await service(source).exportPortableBackup(
        location: BackupLocation('${temporary.path}/out', 'out'),
      );
      expect(exported.summary.localNovels, 1);
      final archive = ZipDecoder().decodeBytes(
        await File(exported.path).readAsBytes(),
      );
      expect(
        archive.findFile(LocalNovelBackupFiles.bookMember(book.id, 'txt')),
        isNotNull,
      );
      expect(
        archive.findFile(LocalNovelBackupFiles.sidecarMember(book.id)),
        isNotNull,
      );

      final targetDocuments = await Directory(
        '${temporary.path}/target-documents',
      ).create();
      documents = targetDocuments;
      final restored = await service(target).importFromFile(exported.path);
      expect(restored.localNovels, 1);
      final directory = Directory(
        '${targetDocuments.path}/local-novels/${book.id}',
      );
      expect(await File('${directory.path}/book.txt').readAsString(), '第一章正文');
      final sidecar = jsonDecode(
        await File('${directory.path}/book.json').readAsString(),
      );
      expect(sidecar['version'], 1);
      expect(sidecar['format'], 'txt');
      final item =
          await (target.select(target.mediaItems)..where(
                (row) =>
                    row.sourceId.equals('local-novel') &
                    row.remoteId.equals(book.id),
              ))
              .getSingle();
      expect(item.type, MediaType.novel);
      expect(item.url, 'triomi-local-book:txt');
      final entry =
          await (target.select(target.libraryEntries)..where(
                (row) =>
                    row.sourceId.equals('local-novel') &
                    row.remoteId.equals(book.id),
              ))
              .getSingle();
      expect(entry.progress, 0.42);

      // A second restore must keep already-correct content-addressed media.
      await File('${directory.path}/keep.txt').writeAsString('keep');
      final repeated = await service(target).importFromFile(exported.path);
      expect(repeated.localNovels, 0);
      expect(await File('${directory.path}/keep.txt').readAsString(), 'keep');
    },
  );

  test(
    'metadata-only local backup keeps catalogue/progress and omits bytes',
    () async {
      final source = openTestDatabase(), target = openTestDatabase();
      addTearDown(source.close);
      addTearDown(target.close);
      final book = await addBook(source, '仅目录');
      final exported = await service(source).exportPortableBackup(
        location: BackupLocation('${temporary.path}/metadata', 'metadata'),
        metadataOnly: true,
      );
      expect(exported.summary.localNovels, 0);
      final archive = ZipDecoder().decodeBytes(
        await File(exported.path).readAsBytes(),
      );
      expect(
        archive.files.where(
          (file) =>
              file.name.startsWith('${LocalNovelBackupFiles.archivePrefix}/'),
        ),
        isEmpty,
      );

      final targetDocuments = await Directory(
        '${temporary.path}/metadata-target',
      ).create();
      documents = targetDocuments;
      final restored = await service(target).importFromFile(exported.path);
      expect(restored.localNovels, 0);
      expect(
        await Directory('${targetDocuments.path}/local-novels').exists(),
        isFalse,
      );
      final item =
          await (target.select(target.mediaItems)..where(
                (row) =>
                    row.sourceId.equals('local-novel') &
                    row.remoteId.equals(book.id),
              ))
              .getSingle();
      expect(item.title, '本地书');
      final entry =
          await (target.select(target.libraryEntries)..where(
                (row) =>
                    row.sourceId.equals('local-novel') &
                    row.remoteId.equals(book.id),
              ))
              .getSingle();
      expect(entry.progress, 0.42);
    },
  );

  test('cloud export defaults exclude local novel bytes', () async {
    final source = openTestDatabase();
    addTearDown(source.close);
    final book = await addBook(source, '仅云端');
    final exported = await service(source)
        .exportToFile(includeCovers: false, includeDownloadedMedia: true);
    expect(exported.summary.localNovels, 0);
    final archive = ZipDecoder().decodeBytes(
      await File(exported.path).readAsBytes(),
    );
    expect(
      archive.findFile(LocalNovelBackupFiles.bookMember(book.id, 'txt')),
      isNull,
    );
  });

  test(
    'digest or asset-pair mismatch aborts before catalogue mutation',
    () async {
      final target = openTestDatabase();
      addTearDown(target.close);
      final targetDocuments = await Directory(
        '${temporary.path}/invalid-target',
      ).create();
      documents = targetDocuments;
      Future<String> writeBackup(
        String name, {
        required String id,
        required String url,
        required String bookText,
        String format = 'txt',
      }) async {
        final archive = Archive()
          ..addFile(
            ArchiveFile.bytes(
              BackupService.dataFileName,
              utf8.encode(
                jsonEncode({
                  'version': 1,
                  'mediaItems': [
                    {
                      'sourceId': 'local-novel',
                      'remoteId': id,
                      'type': 'novel',
                      'title': '坏书',
                      'url': url,
                    },
                  ],
                }),
              ),
            ),
          )
          ..addFile(
            ArchiveFile.bytes(
              LocalNovelBackupFiles.bookMember(id, format),
              utf8.encode(bookText),
            ),
          )
          ..addFile(
            ArchiveFile.bytes(
              LocalNovelBackupFiles.sidecarMember(id),
              utf8.encode(
                jsonEncode({
                  'version': 1,
                  'format': format,
                  'title': '坏书',
                  'metadata': <String, Object?>{},
                }),
              ),
            ),
          );
        final path = '${temporary.path}/$name.zip';
        await File(path).writeAsBytes(ZipEncoder().encode(archive));
        return path;
      }

      final digestId = digest('expected bytes');
      await expectLater(
        service(target).importFromFile(
          await writeBackup(
            'digest',
            id: digestId,
            url: 'triomi-local-book:txt',
            bookText: 'different bytes',
          ),
        ),
        throwsA(isA<FormatException>()),
      );
      expect(await target.select(target.mediaItems).get(), isEmpty);
      expect(
        await Directory('${targetDocuments.path}/local-novels/$digestId')
            .exists(),
        isFalse,
      );

      final pairText = 'matching bytes';
      final pairId = digest(pairText);
      await expectLater(
        service(target).importFromFile(
          await writeBackup(
            'pair',
            id: pairId,
            url: 'triomi-local-book:epub',
            bookText: pairText,
          ),
        ),
        throwsA(isA<FormatException>()),
      );
      expect(await target.select(target.mediaItems).get(), isEmpty);
      expect(
        await Directory('${targetDocuments.path}/local-novels/$pairId')
            .exists(),
        isFalse,
      );

      await expectLater(
        service(target).importFromFile(
          await writeBackup(
            'unsupported',
            id: pairId,
            url: 'triomi-local-book:pdf',
            bookText: pairText,
            format: 'pdf',
          ),
        ),
        throwsFormatException,
      );
      expect(await target.select(target.mediaItems).get(), isEmpty);
    },
  );

  test(
    'published books roll back to the previous directory on failure',
    () async {
      final id = digest('replacement bytes');
      final root = Directory('${documents.path}/local-novels');
      final destination = await Directory('${root.path}/$id')
          .create(recursive: true);
      await File('${destination.path}/old.txt').writeAsString('old');
      final staged = await Directory('${temporary.path}/verified').create();
      final book = await File('${staged.path}/book.txt')
          .writeAsString('replacement bytes');
      final sidecar = await File('${staged.path}/book.json').writeAsString(
        jsonEncode({
          'version': 1,
          'format': 'txt',
          'title': '替换',
          'metadata': <String, Object?>{},
        }),
      );
      final transaction = await LocalNovelBackupFiles(root: root).prepare(
        mediaItems: [
          {
            'sourceId': 'local-novel',
            'remoteId': id,
            'type': 'novel',
            'url': 'triomi-local-book:txt',
          },
        ],
        files: {
          LocalNovelBackupFiles.bookMember(id, 'txt'): book,
          LocalNovelBackupFiles.sidecarMember(id): sidecar,
        },
      );
      expect(transaction, isNotNull);
      final txn = transaction!;
      expect(await txn.publish(), 1);
      expect(
        await File('${destination.path}/book.txt').readAsString(),
        'replacement bytes',
      );
      expect(await File('${destination.path}/old.txt').exists(), isFalse);
      await txn.rollback();
      expect(await File('${destination.path}/book.txt').exists(), isFalse);
      expect(await File('${destination.path}/old.txt').readAsString(), 'old');
    },
  );
}
