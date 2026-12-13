import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:triomi/core/models/media_type.dart';
import 'package:triomi/features/library/data/library_repository.dart';
import 'package:triomi/features/novel/local/local_novel_library.dart';
import 'package:triomi/features/novel/reader/novel_blocks.dart';
import 'package:triomi/features/novel/reader/novel_reader_settings.dart';

import 'fixtures/fake_preferences.dart';
import 'fixtures/test_database.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('content deduplication, missing file relink and removal preserve the original', () async {
    final root = await Directory.systemTemp.createTemp(
      'triomi-local-book-test-',
    );
    addTearDown(() => root.delete(recursive: true));
    final db = openTestDatabase();
    addTearDown(db.close);
    final library = LibraryRepository(db);
    final books = LocalNovelLibrary(db, library, documents: () async => root);
    final original = await File('${root.path}/第一本书.txt')
        .writeAsString('第一章 起点\n\n第一段正文。\n\n第二章 回家\n\n第二段正文。');
    final same = await original.copy('${root.path}/另一个名字.txt');
    final wrong = await File('${root.path}/同名异本.txt').writeAsString('另一份正文。');
    final item = (await books.importFile(original, '第一本书.txt')).item;
    final book = (await books.open(item))!;
    final second = book.chapters.last;
    await library.recordHistory(
      sourceId: item.sourceId,
      remoteId: item.remoteId,
      chapter: second,
      position: 0.4,
    );
    expect((await books.importFile(same, '另一个名字.txt')).duplicate, isTrue);
    expect(
      (await library.watchLibrary(type: MediaType.novel).first)
          .single
          .item
          .title,
      '第一本书',
    );
    expect((await book.readChapter(second)).text, contains('第二段正文'));

    await book.file.delete();
    expect(await books.open(item), isNull);
    await expectLater(
      books.importFile(wrong, '同名异本.txt', expectedId: item.remoteId),
      throwsFormatException,
    );
    await books.importFile(same, '另一个名字.txt', expectedId: item.remoteId);
    expect(
      (await library.lastReadOf(item.sourceId, item.remoteId))?.position,
      0.4,
    );
    expect((await books.open(item))?.chapters.last.remoteId, second.remoteId);
    expect(await Directory('${root.path}/local-novels').list().length, 1);

    final reopened = (await books.open(item))!;
    final reading = reopened.readChapter(reopened.chapters.last);
    final removing = books.remove(item);
    expect((await reading).text, contains('第二段正文'));
    await removing;
    expect(await books.open(item), isNull);
    expect(await library.watchLibrary(type: MediaType.novel).first, isEmpty);
    expect(await original.readAsString(), contains('第二段正文'));
  });

  test('paragraph gap survives reopening and is measured with matching EPUB markup', () async {
    final prefs = memoryPreferences();
    await const NovelReaderSettings(
      fontSize: 20,
      paragraphSpacing: 1.2,
    ).save(prefs);
    final settings = NovelReaderSettings.load(prefs);
    expect(settings.paragraphGap, 24);
    final rich = List.filled(20, '加重并斜排。').join();
    final blocks = ReaderContentParser.parse(
      bodyHtml: '<p>开头。<strong><em>$rich</em></strong>结尾。</p><p>换段落。</p>',
      bodyText: '',
      preserveEmphasis: true,
    );
    final pages = paginateReaderBlocks(
      blocks,
      PaginationStyle(
        paragraphStyle: const TextStyle(fontSize: 20, height: 1.5),
        headingStyle: const TextStyle(fontSize: 23, height: 1.5),
        pageWidth: 140,
        pageHeight: 86,
        spacing: settings.paragraphGap,
      ),
    );
    final fragments = pages
        .expand((page) => page.elements)
        .whereType<TextElement>()
        .toList();
    expect(fragments.length, greaterThan(2));
    expect(fragments.map((e) => e.text).join(), '开头。$rich结尾。换段落。');
    final styled = fragments.expand(
      (fragment) => fragment.emphasis.map((emphasis) {
        expect(emphasis.bold, isTrue);
        expect(emphasis.italic, isTrue);
        return fragment.text.substring(emphasis.start, emphasis.end);
      }),
    );
    expect(styled.join(), rich);
  });
}
