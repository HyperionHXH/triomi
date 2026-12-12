import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:chinese_codec/chinese_codec.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:triomi/features/novel/local/local_novel_format.dart';

void main() {
  late Directory temp;

  setUp(() async {
    temp = await Directory.systemTemp.createTemp('triomi_local_novel_');
  });

  tearDown(() async {
    if (await temp.exists()) {
      await temp.delete(recursive: true);
    }
  });

  Future<File> writeBytes(String name, List<int> bytes) async {
    final file = File('${temp.path}/$name');
    await file.writeAsBytes(bytes, flush: true);
    return file;
  }

  List<int> utf16leWithBom(String text) {
    final bytes = <int>[0xff, 0xfe];
    for (final unit in text.codeUnits) {
      bytes.add(unit & 0xff);
      bytes.add(unit >> 8);
    }
    return bytes;
  }

  group('TXT', () {
    test('detects volumes and numbered Chinese chapters', () async {
      const text = '第一卷 风\n第一章 开始\n正文A\n第二章 继续\n正文B\n第二卷 雨\n第三章 终\n正文C';
      final file = await writeBytes('book.txt', utf8.encode(text));

      final metadata = await LocalNovelParser.inspect(
        file,
        displayName: '测试.txt',
        format: LocalNovelFormat.txt,
      );

      expect(metadata.title, '测试');
      expect(metadata.author, isNull);
      expect(metadata.encoding, 'utf-8');
      expect(metadata.sections.map((section) => section.title), [
        '第一章 开始',
        '第二章 继续',
        '第三章 终',
      ]);
      expect(metadata.sections.map((section) => section.volume), [
        '第一卷 风',
        '第一卷 风',
        '第二卷 雨',
      ]);

      final first = await LocalNovelParser.read(
        file,
        LocalNovelFormat.txt,
        metadata,
        metadata.sections.first,
      );
      expect(first.text, '正文A');

      final second = await LocalNovelParser.read(
        file,
        LocalNovelFormat.txt,
        metadata,
        metadata.sections[1],
      );
      expect(second.text, '正文B');
    });

    test('decodes GB18030 without BOM', () async {
      const text = '第一章 开始\n中文字符编码测试';
      final file = await writeBytes('gbk.txt', gb18030.encode(text));

      final metadata = await LocalNovelParser.inspect(
        file,
        displayName: '编码.txt',
        format: LocalNovelFormat.txt,
      );
      expect(metadata.encoding, 'gb18030');
      expect(metadata.sections.single.title, '第一章 开始');

      final content = await LocalNovelParser.read(
        file,
        LocalNovelFormat.txt,
        metadata,
        metadata.sections.single,
      );
      expect(content.text, '中文字符编码测试');
    });

    test(
      'reads only a GB18030 range with CRLF and supplementary characters',
      () async {
        const text = '序言留在书前。\r\n第一章 开始\r\n𠀀，第一段。\r\n第二章 回家\r\n这是末章。';
        final file = await writeBytes('range.txt', gb18030.encode(text));
        final metadata = await LocalNovelParser.inspect(
          file,
          displayName: '范围.txt',
          format: LocalNovelFormat.txt,
        );
        expect(metadata.sections.map((section) => section.title), [
          '前言',
          '第一章 开始',
          '第二章 回家',
        ]);
        expect(
          (await LocalNovelParser.read(
            file,
            LocalNovelFormat.txt,
            metadata,
            metadata.sections[1],
          )).text,
          '𠀀，第一段。',
        );
        final last = metadata.sections.last;
        await file.writeAsBytes([0xff, 0xff], mode: FileMode.append);
        expect(
          (await LocalNovelParser.read(
            file,
            LocalNovelFormat.txt,
            metadata,
            last,
          )).text,
          '这是末章。',
        );
      },
    );

    test('cuts a long headed chapter without splitting a UTF-8 character or consuming the next heading', () async {
      final first = '${'文' * 65535}𠀀后半段。';
      final file = await writeBytes(
        'long.txt',
        utf8.encode('第一章 开始\r\n$first\r\n第二章 收尾\r\n下章仍可读。'),
      );
      final metadata = await LocalNovelParser.inspect(
        file,
        displayName: '长章.txt',
        format: LocalNovelFormat.txt,
      );
      Future<String> read(int index) async => (await LocalNovelParser.read(
        file,
        LocalNovelFormat.txt,
        metadata,
        metadata.sections[index],
      )).text!;
      expect(metadata.sections.map((s) => s.title), [
        '第一章 开始',
        '第一章 开始（续 2）',
        '第二章 收尾',
      ]);
      expect(await read(0) + await read(1), first);
      expect(await read(2), '下章仍可读。');
    });

    test('decodes UTF-16LE with BOM', () async {
      const text = '第一章 开始\nUTF16 正文';
      final file = await writeBytes('utf16.txt', utf16leWithBom(text));

      final metadata = await LocalNovelParser.inspect(
        file,
        displayName: '编码.txt',
        format: LocalNovelFormat.txt,
      );
      expect(metadata.encoding, 'utf-16le');
      expect(metadata.sections.single.title, '第一章 开始');

      final content = await LocalNovelParser.read(
        file,
        LocalNovelFormat.txt,
        metadata,
        metadata.sections.single,
      );
      expect(content.text, 'UTF16 正文');
    });

    test('falls back to bounded ranges when there are no headings', () async {
      final text = '没有章节标题的正文。' * 2500;
      final file = await writeBytes('plain.txt', utf8.encode(text));

      final metadata = await LocalNovelParser.inspect(
        file,
        displayName: '无标题.txt',
        format: LocalNovelFormat.txt,
      );
      expect(metadata.sections.length, greaterThan(1));
      expect(metadata.sections.first.title, '正文 1');
      expect(
        metadata.sections.every((section) => section.start != null),
        isTrue,
      );
      expect(
        metadata.sections.every((section) => section.end! > section.start!),
        isTrue,
      );

      final content = await LocalNovelParser.read(
        file,
        LocalNovelFormat.txt,
        metadata,
        metadata.sections.last,
      );
      expect(content.text, isNotEmpty);
    });

    test('does not treat a punctuated sentence as a chapter heading', () async {
      const text = '第一章节的内容很多，这是一句正文。\n真正的正文。';
      final file = await writeBytes('sentence.txt', utf8.encode(text));

      final metadata = await LocalNovelParser.inspect(
        file,
        displayName: '句子.txt',
        format: LocalNovelFormat.txt,
      );
      expect(metadata.sections.single.title, '正文');
    });
  });

  group('EPUB', () {
    Archive baseEpub({
      required String opf,
      String? nav,
      String? ncx,
      String encryption = '',
      Uint8List? coverBytes,
      Uint8List? pictureBytes,
    }) {
      final archive = Archive();
      void text(String path, String content) =>
          archive.addFile(ArchiveFile.string(path, content));
      void bytes(String path, Uint8List content) =>
          archive.addFile(ArchiveFile.bytes(path, content));

      text('mimetype', 'application/epub+zip');
      text(
        'META-INF/container.xml',
        '<?xml version="1.0" encoding="utf-8"?>'
            '<container version="1.0" '
            'xmlns="urn:oasis:names:tc:opendocument:xmlns:container">'
            '<rootfiles><rootfile full-path="OEBPS/content.opf" '
            'media-type="application/oebps-package+xml"/></rootfiles>'
            '</container>',
      );
      if (encryption.isNotEmpty) {
        text('META-INF/encryption.xml', encryption);
      }
      text('OEBPS/content.opf', opf);
      if (nav != null) text('OEBPS/nav.xhtml', nav);
      if (ncx != null) text('OEBPS/toc.ncx', ncx);
      bytes(
        'OEBPS/images/cover.png',
        coverBytes ?? Uint8List.fromList([1, 2, 3, 4]),
      );
      bytes(
        'OEBPS/images/pic 1.png',
        pictureBytes ?? Uint8List.fromList([9, 8, 7]),
      );
      return archive;
    }

    String epub3Opf({bool fixedLayout = false}) =>
        '<?xml version="1.0" encoding="utf-8"?>'
        '<package xmlns="http://www.idpf.org/2007/opf" version="3.0" '
        'unique-identifier="uid">'
        '<metadata xmlns:dc="http://purl.org/dc/elements/1.1/">'
        '<dc:title>书名</dc:title><dc:creator>作者</dc:creator>'
        '<meta name="cover" content="cover-img"/>'
        '${fixedLayout ? '<meta property="rendition:layout">pre-paginated</meta>' : ''}'
        '</metadata>'
        '<manifest>'
        '<item id="nav" href="nav.xhtml" media-type="application/xhtml+xml" properties="nav"/>'
        '<item id="cover-img" href="images/cover.png" media-type="image/png" properties="cover-image"/>'
        '<item id="ch1" href="ch1.xhtml" media-type="application/xhtml+xml"/>'
        '</manifest>'
        '<spine><itemref idref="ch1"/></spine>'
        '</package>';

    const chapterDocument =
        '<html xmlns="http://www.w3.org/1999/xhtml"><head><title>章</title></head><body>'
        '<div id="s1"><h1>第一章 开始</h1><p>正文一</p>'
        '<img src="images/pic%201.png" alt="插图"/>'
        '<script>alert(1)</script>'
        '<img src="https://evil.example/x.png"/>'
        '</div>'
        '<div id="s2"><h1>第二章 继续</h1><p>正文二</p></div>'
        '</body></html>';

    const navDocument =
        '<html xmlns="http://www.w3.org/1999/xhtml" '
        'xmlns:epub="http://www.idpf.org/2007/ops">'
        '<head><title>目录</title></head><body><nav epub:type="toc"><ol>'
        '<li><span>第一卷 风</span><ol>'
        '<li><a href="ch1.xhtml#s1">第一章 开始</a></li>'
        '<li><a href="ch1.xhtml#s2">第二章 继续</a></li>'
        '</ol></li></ol></nav></body></html>';

    test('reads EPUB3 nav, volumes, anchors and inline images', () async {
      final archive = baseEpub(opf: epub3Opf(), nav: navDocument);
      archive.addFile(ArchiveFile.string('OEBPS/ch1.xhtml', chapterDocument));
      final file = await writeBytes('book.epub', ZipEncoder().encode(archive));

      final metadata = await LocalNovelParser.inspect(
        file,
        displayName: '测试.epub',
        format: LocalNovelFormat.epub,
      );

      expect(metadata.title, '书名');
      expect(metadata.author, '作者');
      expect(metadata.cover, 'OEBPS/images/cover.png');
      expect(metadata.sections.map((section) => section.title), [
        '第一章 开始',
        '第二章 继续',
      ]);
      expect(metadata.sections.map((section) => section.volume), [
        '第一卷 风',
        '第一卷 风',
      ]);
      expect(metadata.sections.first.href, 'OEBPS/ch1.xhtml');
      expect(metadata.sections.first.fragment, 's1');
      expect(metadata.sections.first.endFragment, 's2');

      final first = await LocalNovelParser.read(
        file,
        LocalNovelFormat.epub,
        metadata,
        metadata.sections.first,
      );
      final html = first.html!;
      expect(html, contains('正文一'));
      expect(html, isNot(contains('正文二')));
      expect(html, isNot(contains('<script')));
      expect(html, isNot(contains('evil.example')));
      expect(
        html,
        contains('src="triomi-novel-image:OEBPS/images/pic%201.png"'),
      );

      final imageUrl = RegExp(r'src="([^"]+)"').firstMatch(html)!.group(1)!;
      final imageBytes = await LocalNovelParser.readEpubImage(
        file,
        Uri.parse(imageUrl).path,
      );
      expect(imageBytes, [9, 8, 7]);

      final coverBytes = await LocalNovelParser.readEpubImage(
        file,
        metadata.cover!,
      );
      expect(coverBytes, [1, 2, 3, 4]);

      final second = await LocalNovelParser.read(
        file,
        LocalNovelFormat.epub,
        metadata,
        metadata.sections[1],
      );
      expect(second.html, contains('正文二'));
    });

    test('reads EPUB2 NCX navigation when nav is absent', () async {
      final opf =
          '<?xml version="1.0" encoding="utf-8"?>'
          '<package xmlns="http://www.idpf.org/2007/opf" version="2.0" '
          'unique-identifier="uid">'
          '<metadata xmlns:dc="http://purl.org/dc/elements/1.1/">'
          '<dc:title>旧书</dc:title><dc:creator>旧作者</dc:creator>'
          '</metadata>'
          '<manifest>'
          '<item id="ncx" href="toc.ncx" media-type="application/x-dtbncx+xml"/>'
          '<item id="ch1" href="ch1.xhtml" media-type="application/xhtml+xml"/>'
          '</manifest>'
          '<spine toc="ncx"><itemref idref="ch1"/></spine>'
          '</package>';
      const ncx =
          '<?xml version="1.0" encoding="utf-8"?>'
          '<ncx xmlns="http://www.daisy.org/z3986/2005/ncx/" version="2005-1">'
          '<navMap>'
          '<navPoint id="v1"><navLabel><text>第一卷</text></navLabel>'
          '<navPoint id="c1"><navLabel><text>第一章 开始</text></navLabel>'
          '<content src="ch1.xhtml#s1"/></navPoint>'
          '</navPoint>'
          '</navMap></ncx>';
      final archive = baseEpub(opf: opf, ncx: ncx);
      archive.addFile(ArchiveFile.string('OEBPS/ch1.xhtml', chapterDocument));
      final file = await writeBytes('old.epub', ZipEncoder().encode(archive));

      final metadata = await LocalNovelParser.inspect(
        file,
        displayName: '旧书.epub',
        format: LocalNovelFormat.epub,
      );
      expect(metadata.title, '旧书');
      expect(metadata.author, '旧作者');
      expect(metadata.sections.single.title, '第一章 开始');
      expect(metadata.sections.single.volume, '第一卷');

      final content = await LocalNovelParser.read(
        file,
        LocalNovelFormat.epub,
        metadata,
        metadata.sections.single,
      );
      expect(content.html, contains('正文一'));
    });

    test('rejects fixed-layout EPUB', () async {
      final archive = baseEpub(
        opf: epub3Opf(fixedLayout: true),
        nav: navDocument,
      );
      archive.addFile(ArchiveFile.string('OEBPS/ch1.xhtml', chapterDocument));
      final file = await writeBytes('fixed.epub', ZipEncoder().encode(archive));

      expect(
        () => LocalNovelParser.inspect(
          file,
          displayName: '固定.epub',
          format: LocalNovelFormat.epub,
        ),
        throwsA(
          isA<FormatException>().having(
            (error) => error.message,
            'message',
            contains('固定版式'),
          ),
        ),
      );
    });

    test('rejects encrypted content as DRM', () async {
      const encryption =
          '<?xml version="1.0" encoding="utf-8"?>'
          '<encryption xmlns="urn:oasis:names:tc:opendocument:xmlns:container" '
          'xmlns:enc="http://www.w3.org/2001/04/xmlenc#">'
          '<enc:EncryptedData><enc:CipherData><enc:CipherReference '
          'URI="OEBPS/ch1.xhtml"/></enc:CipherData></enc:EncryptedData>'
          '</encryption>';
      final archive = baseEpub(
        opf: epub3Opf(),
        nav: navDocument,
        encryption: encryption,
      );
      archive.addFile(ArchiveFile.string('OEBPS/ch1.xhtml', chapterDocument));
      final file = await writeBytes('drm.epub', ZipEncoder().encode(archive));

      expect(
        () => LocalNovelParser.inspect(
          file,
          displayName: '加密.epub',
          format: LocalNovelFormat.epub,
        ),
        throwsA(
          isA<FormatException>().having(
            (error) => error.message,
            'message',
            contains('DRM'),
          ),
        ),
      );
    });
  });

  test('metadata and sections round-trip through JSON', () {
    const metadata = LocalNovelMetadata(
      title: '书',
      author: '作者',
      cover: 'OEBPS/cover.jpg',
      encoding: 'gb18030',
      sections: [
        LocalNovelSection(
          id: 's1',
          title: '第一章',
          volume: '第一卷',
          href: 'OEBPS/ch1.xhtml',
          fragment: 'a',
          endFragment: 'b',
        ),
        LocalNovelSection(id: 's2', title: '第二章', start: 10, end: 20),
      ],
    );

    final restored = LocalNovelMetadata.fromJson(metadata.toJson());
    expect(restored.title, metadata.title);
    expect(restored.author, metadata.author);
    expect(restored.cover, metadata.cover);
    expect(restored.encoding, metadata.encoding);
    expect(restored.sections.length, 2);
    expect(restored.sections.first.volume, '第一卷');
    expect(restored.sections.first.fragment, 'a');
    expect(restored.sections.first.endFragment, 'b');
    expect(restored.sections.last.start, 10);
    expect(restored.sections.last.end, 20);
  });
}
