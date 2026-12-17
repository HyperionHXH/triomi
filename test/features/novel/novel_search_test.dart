import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:triomi/core/models/chapter.dart';
import 'package:triomi/features/novel/local/local_novel_format.dart';
import 'package:triomi/features/novel/reader/novel_blocks.dart';
import 'package:triomi/features/novel/reader/novel_search.dart';

void main() {
  group('title search', () {
    test('matches chapter titles case-insensitively in catalog order', () {
      const chapters = [
        Chapter(sourceId: 's', remoteId: '1', title: '第一章 起点'),
        Chapter(sourceId: 's', remoteId: '2', title: 'Chapter Two: Return'),
        Chapter(sourceId: 's', remoteId: '3', title: '第三章 回家'),
      ];
      final hits = searchNovelChapterTitles(chapters, 'chapter two');
      expect(hits.map((hit) => hit.chapterIndex), [1]);
      expect(hits.single.kind, NovelSearchKind.title);
      expect(hits.single.snippet, 'Chapter Two: Return');
      expect(hits.single.matchStart, 0);
      expect(hits.single.matchEnd, 11);
      expect(searchNovelChapterTitles(chapters, '回家').single.chapterIndex, 2);
      expect(searchNovelChapterTitles(chapters, '   '), isEmpty);
      expect(searchNovelChapterTitles(chapters, 'missing'), isEmpty);
    });

    test('treats regex metacharacters as literal text', () {
      const chapters = [Chapter(sourceId: 's', remoteId: '1', title: '第1章（上）')];
      expect(searchNovelChapterTitles(chapters, '（上）'), hasLength(1));
      expect(searchNovelChapterTitles(chapters, '.*'), isEmpty);
    });
  });

  group('body search', () {
    test('reports block positions and highlights inside snippets', () {
      final blocks = ReaderContentParser.parse(
        bodyHtml: '<p>开场白。</p><p>这里是关键线索出现的地方。</p><p>结尾。</p>',
        bodyText: '',
      );
      final hits = searchNovelBlocks(
        chapterIndex: 4,
        chapterTitle: '第四章',
        blocks: blocks,
        query: '关键线索',
      );
      expect(hits, hasLength(1));
      final hit = hits.single;
      expect(hit.kind, NovelSearchKind.body);
      expect(hit.chapterIndex, 4);
      expect(hit.chapterTitle, '第四章');
      expect(hit.snippet.substring(hit.matchStart, hit.matchEnd), '关键线索');
      expect(hit.position.floor(), 1, reason: '命中在第二个排版块');
      expect(hit.position, greaterThan(1));
    });

    test('ignores illustrations and caps hits per chapter', () {
      final blocks = <ReaderBlock>[
        const IllustrationBlock('https://example.test/a.png'),
        for (var i = 0; i < novelSearchMaxHits + 5; i++)
          const ParagraphBlock('关键词 重复段落'),
      ];
      final hits = searchNovelBlocks(
        chapterIndex: 0,
        chapterTitle: '章',
        blocks: blocks,
        query: '关键词',
      );
      expect(hits, hasLength(novelSearchMaxHits));
      expect(hits.every((hit) => hit.position >= 1), isTrue);
    });

    test('snippet stays inside the source text and marks truncation', () {
      final source = '${'前文' * 40}命中${'后文' * 40}';
      final index = source.indexOf('命中');
      final snippet = novelSearchSnippet(source, index, index + 2);
      expect(snippet.text.startsWith('…'), isTrue);
      expect(snippet.text.endsWith('…'), isTrue);
      expect(
        snippet.text.substring(snippet.start, snippet.end),
        '命中',
        reason: '片段内的命中区间必须与展示文字对齐',
      );
    });

    test('does not split surrogate pairs when truncating', () {
      final source = '${'a' * 20}😀${'b' * 40}';
      final index = source.indexOf('😀');
      final snippet = novelSearchSnippet(source, index, index + 2);
      expect(snippet.text.substring(snippet.start, snippet.end), '😀');
    });
  });

  group('offline book search', () {
    late Directory temp;

    setUp(() async {
      temp = await Directory.systemTemp.createTemp('novel_search_');
    });

    tearDown(() async {
      if (await temp.exists()) await temp.delete(recursive: true);
    });

    Future<File> write(String name, List<int> bytes) async {
      final file = File('${temp.path}/$name');
      await file.writeAsBytes(bytes, flush: true);
      return file;
    }

    test('searches every TXT chapter without touching the network', () async {
      final file = await write(
        'book.txt',
        utf8.encode('第一章 开始\n正文甲只有普通内容\n第二章 相遇\n正文乙藏着暗号词语\n'),
      );
      final metadata = await LocalNovelParser.inspect(
        file,
        displayName: '书.txt',
        format: LocalNovelFormat.txt,
      );
      final hits = await LocalNovelParser.search(
        file,
        LocalNovelFormat.txt,
        metadata,
        '暗号词语',
      );
      expect(hits, hasLength(1));
      expect(hits.single.chapterIndex, 1);
      expect(hits.single.chapterTitle, '第二章 相遇');
      expect(hits.single.position.floor(), 0);

      final titles = searchNovelChapterTitles(const [
        Chapter(sourceId: 's', remoteId: '1', title: '第一章 开始'),
        Chapter(sourceId: 's', remoteId: '2', title: '第二章 相遇'),
      ], '相遇');
      expect(titles.single.chapterIndex, 1);
    });

    test('searches EPUB chapters sharing one archive handle', () async {
      final archive = Archive();
      void add(String path, String content) =>
          archive.addFile(ArchiveFile.string(path, content));
      add('mimetype', 'application/epub+zip');
      add(
        'META-INF/container.xml',
        '<?xml version="1.0" encoding="UTF-8"?>'
            '<container version="1.0" '
            'xmlns="urn:oasis:names:tc:opendocument:xmlns:container">'
            '<rootfiles><rootfile full-path="OEBPS/content.opf" '
            'media-type="application/oebps-package+xml"/></rootfiles>'
            '</container>',
      );
      add(
        'OEBPS/content.opf',
        '<?xml version="1.0" encoding="UTF-8"?>'
            '<package xmlns="http://www.idpf.org/2007/opf" version="3.0" '
            'unique-identifier="id">'
            '<metadata xmlns:dc="http://purl.org/dc/elements/1.1/">'
            '<dc:identifier id="id">x</dc:identifier>'
            '<dc:title>测试书</dc:title><dc:language>zh</dc:language>'
            '</metadata><manifest>'
            '<item id="nav" href="nav.xhtml" media-type="application/xhtml+xml" '
            'properties="nav"/>'
            '<item id="c1" href="c1.xhtml" '
            'media-type="application/xhtml+xml"/>'
            '<item id="c2" href="c2.xhtml" '
            'media-type="application/xhtml+xml"/>'
            '</manifest><spine><itemref idref="c1"/><itemref idref="c2"/>'
            '</spine></package>',
      );
      add(
        'OEBPS/nav.xhtml',
        '<?xml version="1.0" encoding="UTF-8"?>'
            '<html xmlns="http://www.w3.org/1999/xhtml" '
            'xmlns:epub="http://www.idpf.org/2007/ops"><head><title>目录</title>'
            '</head><body><nav epub:type="toc"><ol>'
            '<li><a href="c1.xhtml">第一章 起点</a></li>'
            '<li><a href="c2.xhtml">第二章 终点</a></li>'
            '</ol></nav></body></html>',
      );
      add(
        'OEBPS/c1.xhtml',
        '<?xml version="1.0" encoding="UTF-8"?>'
            '<html xmlns="http://www.w3.org/1999/xhtml"><head><title>一</title>'
            '</head><body><p>普通开头。</p></body></html>',
      );
      add(
        'OEBPS/c2.xhtml',
        '<?xml version="1.0" encoding="UTF-8"?>'
            '<html xmlns="http://www.w3.org/1999/xhtml"><head><title>二</title>'
            '</head><body><p>这里出现离线线索。</p></body></html>',
      );
      final file = await write('book.epub', ZipEncoder().encode(archive));
      final metadata = await LocalNovelParser.inspect(
        file,
        displayName: '测试.epub',
        format: LocalNovelFormat.epub,
      );
      final hits = await LocalNovelParser.search(
        file,
        LocalNovelFormat.epub,
        metadata,
        '离线线索',
      );
      expect(hits, hasLength(1));
      expect(hits.single.chapterIndex, 1);
      expect(hits.single.chapterTitle, '第二章 终点');
      expect(
        hits.single.snippet.substring(
          hits.single.matchStart,
          hits.single.matchEnd,
        ),
        '离线线索',
      );
      expect(
        await LocalNovelParser.search(
          file,
          LocalNovelFormat.epub,
          metadata,
          '不存在的词',
        ),
        isEmpty,
      );
    });
  });
}
