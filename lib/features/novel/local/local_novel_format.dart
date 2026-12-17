import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:chinese_codec/chinese_codec.dart';
import 'package:html/dom.dart' as dom;
import 'package:html/parser.dart' as html_parser;
import 'package:path/path.dart' as p;
import 'package:xml/xml.dart';

import '../../../core/models/chapter.dart';
import '../../../core/text/zh_converter.dart';
import '../reader/novel_search.dart';

/// 本地小说文件格式。
enum LocalNovelFormat { txt, epub }

/// 本地小说解析后的元数据（可 JSON 持久化，供书库与备份使用）。
class LocalNovelMetadata {
  const LocalNovelMetadata({
    required this.title,
    this.author,
    required this.sections,
    this.cover,
    this.encoding,
  });

  final String title;
  final String? author;
  final List<LocalNovelSection> sections;

  /// EPUB 封面在压缩包内的根相对路径（如 `OEBPS/cover.jpg`）。
  final String? cover;

  /// TXT 探测到的编码（如 `utf-8`、`utf-16le`、`gb18030`）；EPUB 为 null。
  final String? encoding;

  Map<String, Object?> toJson() => <String, Object?>{
    'title': title,
    if (author != null) 'author': author,
    'sections': <Object?>[for (final section in sections) section.toJson()],
    if (cover != null) 'cover': cover,
    if (encoding != null) 'encoding': encoding,
  };

  /// 反序列化；结构损坏时抛出 [FormatException]。
  static LocalNovelMetadata fromJson(Object? raw) {
    if (raw is! Map) {
      throw const FormatException('本地小说元数据不是对象');
    }
    final rawSections = raw['sections'];
    if (rawSections != null && rawSections is! List) {
      throw const FormatException('本地小说章节列表损坏');
    }
    return LocalNovelMetadata(
      title: _jsonString(raw['title']) ?? '',
      author: _jsonString(raw['author']),
      sections: <LocalNovelSection>[
        if (rawSections is List)
          for (final item in rawSections) LocalNovelSection.fromJson(item),
      ],
      cover: _jsonString(raw['cover']),
      encoding: _jsonString(raw['encoding']),
    );
  }
}

/// 本地小说的章节位置。
///
/// TXT 使用原始文件字节区间 [start]–[end]；EPUB 使用压缩包内的根相对
/// [href] 与同一个 XHTML 文档内的 [fragment]/[endFragment] 锚点。
class LocalNovelSection {
  const LocalNovelSection({
    required this.id,
    required this.title,
    this.volume,
    this.start,
    this.end,
    this.href,
    this.fragment,
    this.endFragment,
  });

  final String id;
  final String title;
  final String? volume;

  /// TXT：正文起始字节偏移（不含章节标题行）。
  final int? start;

  /// TXT：正文结束字节偏移（下一个标题行之前）。
  final int? end;

  /// EPUB：章节所在 XHTML 的 ZIP 根相对路径。
  final String? href;

  /// EPUB：章节起始锚点 id。
  final String? fragment;

  /// EPUB：同一文档内下一章节的起始锚点 id；为空表示读到文档末尾。
  final String? endFragment;

  Map<String, Object?> toJson() => <String, Object?>{
    'id': id,
    'title': title,
    if (volume != null) 'volume': volume,
    if (start != null) 'start': start,
    if (end != null) 'end': end,
    if (href != null) 'href': href,
    if (fragment != null) 'fragment': fragment,
    if (endFragment != null) 'endFragment': endFragment,
  };

  static LocalNovelSection fromJson(Object? raw) {
    if (raw is! Map) {
      throw const FormatException('本地小说章节不是对象');
    }
    final id = _jsonString(raw['id']);
    final title = _jsonString(raw['title']);
    if (id == null || title == null) {
      throw const FormatException('本地小说章节缺少 id/标题');
    }
    return LocalNovelSection(
      id: id,
      title: title,
      volume: _jsonString(raw['volume']),
      start: _jsonInt(raw['start']),
      end: _jsonInt(raw['end']),
      href: _jsonString(raw['href']),
      fragment: _jsonString(raw['fragment']),
      endFragment: _jsonString(raw['endFragment']),
    );
  }
}

String? _jsonString(Object? value) => value is String ? value : null;

int? _jsonInt(Object? value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  return null;
}

/// 本地 TXT / EPUB 解析入口。
///
/// 所有方法都是静态、无全局状态，可安全地在 `Isolate.run` 中调用。
abstract final class LocalNovelParser {
  static const int _maxTxtBytes = 32 * 1024 * 1024;
  static const int _maxTxtChapterChars = 64 * 1024;
  static const int _maxArchiveBytes = 512 * 1024 * 1024;
  static const int _maxTotalUncompressedBytes = 1024 * 1024 * 1024;
  static const int _maxArchiveEntries = 20000;
  static const int _maxMarkupBytes = 16 * 1024 * 1024;
  static const int _maxImageBytes = 32 * 1024 * 1024;
  static const int _maxSections = 5000;
  static const int _txtFallbackChunk = 20000;

  static const Set<String> _documentExtensions = <String>{
    '.xhtml',
    '.html',
    '.htm',
    '.xml',
  };

  static const Set<String> _imageExtensions = <String>{
    '.png',
    '.jpg',
    '.jpeg',
    '.gif',
    '.webp',
    '.bmp',
    '.avif',
  };

  static const Set<String> _fontExtensions = <String>{
    '.otf',
    '.ttf',
    '.ttc',
    '.woff',
    '.woff2',
  };

  /// 本地小说图片 URL 的 scheme；路径部分是 EPUB 根相对条目路径。
  static const String imageScheme = 'triomi-novel-image';

  /// 解析文件结构，返回标题、作者、封面与章节位置。
  static Future<LocalNovelMetadata> inspect(
    File file, {
    required String displayName,
    required LocalNovelFormat format,
    String? textEncoding,
  }) async {
    switch (format) {
      case LocalNovelFormat.txt:
        return _inspectTxt(file, displayName, textEncoding);
      case LocalNovelFormat.epub:
        return _inspectEpub(file, displayName);
    }
  }

  /// 读取指定章节正文。
  static Future<ChapterContent> read(
    File file,
    LocalNovelFormat format,
    LocalNovelMetadata metadata,
    LocalNovelSection section,
  ) async {
    switch (format) {
      case LocalNovelFormat.txt:
        return _readTxt(file, metadata, section);
      case LocalNovelFormat.epub:
        return _readEpub(file, section);
    }
  }

  /// 读取 EPUB 内的图片条目；[entryPath] 可以是原始路径或 URI 解码后的路径。
  static Future<Uint8List> readEpubImage(File file, String entryPath) async {
    final epub = await _EpubArchive.open(file);
    try {
      final entry = epub.findImage(entryPath);
      if (entry == null) {
        throw const FormatException('EPUB 中找不到插圖');
      }
      return _readArchiveEntry(entry, limit: _maxImageBytes, kind: 'EPUB 插圖');
    } finally {
      await epub.close();
    }
  }

  // ---------------------------------------------------------------------------
  // TXT
  // ---------------------------------------------------------------------------

  static Future<LocalNovelMetadata> _inspectTxt(
    File file,
    String displayName,
    String? textEncoding,
  ) async {
    final bytes = await _readLocalFile(file, _maxTxtBytes, 'TXT 文件');
    final decoded = _decodeTextBytes(bytes, textEncoding);
    final text = _normalizeNewlines(decoded.text);
    if (text.trim().isEmpty) {
      throw const FormatException('TXT 文件为空或没有可读内容');
    }

    final drafts = _splitTxtSections(text, decoded.encoding);
    if (drafts.isEmpty) {
      throw const FormatException('TXT 文件没有可读章节');
    }
    final parts = <_SectionDraft>[];
    for (final draft in drafts) {
      var start = draft.start!;
      final end = draft.end!;
      var index = 1;
      do {
        final next = end - start <= _maxTxtChapterChars
            ? end
            : _txtBoundary(
                text,
                start,
                start + _maxTxtChapterChars,
                decoded.encoding,
              );
        parts.add(
          _SectionDraft(
            title: index == 1 ? draft.title : '${draft.title}（续 $index）',
            volume: draft.volume,
            start: start,
            end: next,
          ),
        );
        start = next;
        index++;
      } while (start < end);
    }
    if (parts.length > _maxSections) {
      throw const FormatException('TXT 章节数量超过限制');
    }
    final positions = _txtBytePositions(bytes, decoded.encoding, text, parts);
    return LocalNovelMetadata(
      title: _titleFromDisplayName(displayName),
      sections: _finalizeSections([
        for (final part in parts)
          _SectionDraft(
            title: part.title,
            volume: part.volume,
            start: positions[part.start]!,
            end: positions[part.end]!,
          ),
      ]),
      encoding: decoded.encoding,
    );
  }

  static Future<ChapterContent> _readTxt(
    File file,
    LocalNovelMetadata metadata,
    LocalNovelSection section,
  ) async {
    final start = section.start;
    final end = section.end;
    final encoding = metadata.encoding;
    if (start == null ||
        end == null ||
        encoding == null ||
        start < 0 ||
        end < start ||
        end - start > _maxTxtChapterChars * 4 + 2) {
      throw const FormatException('TXT 章节区间无效');
    }
    if (start == end) return ChapterContent(text: section.title);
    final source = await file.open();
    final Uint8List bytes;
    try {
      if (end > await source.length()) {
        throw const FormatException('TXT 章节超出文件范围');
      }
      await source.setPosition(start);
      bytes = await source.read(end - start);
    } finally {
      await source.close();
    }
    if (bytes.length != end - start) throw const FormatException('TXT 章节读取不完整');
    final text = _normalizeNewlines(_decodeWithCanonical(bytes, encoding))
        .trim();
    final body = text.isEmpty ? section.title : text;
    return ChapterContent(text: body);
  }

  // Translate only section boundaries while the import's decoded text and bytes
  // are available. UTF-16 and CJK trail bytes never need searching at runtime.
  static Map<int, int> _txtBytePositions(
    Uint8List bytes,
    String encoding,
    String text,
    List<_SectionDraft> sections,
  ) {
    final offsets = <int>{text.length};
    for (final part in sections) {
      offsets.add(part.start!);
      offsets.add(part.end!);
    }
    final boundaries = offsets.toList()..sort();
    final result = <int, int>{};
    final utf16 = encoding == 'utf-16le' || encoding == 'utf-16be';
    final utf8 = encoding == 'utf-8';
    final le = encoding == 'utf-16le';
    int unit(int at) => !utf16
        ? bytes[at]
        : le
        ? bytes[at] | (bytes[at + 1] << 8)
        : (bytes[at] << 8) | bytes[at + 1];
    final asciiWidth = utf16 ? 2 : 1;
    var position = utf16 && unit(0) == 0xfeff
        ? 2
        : utf8 && _startsWith(bytes, const [0xef, 0xbb, 0xbf])
        ? 3
        : 0;
    var chars = 0;
    for (final boundary in boundaries) {
      while (chars < boundary && position < bytes.length) {
        final lead = unit(position);
        final first = text.codeUnitAt(chars);
        var width = (first & 0xfc00) == 0xd800 ? 2 : 1;
        if (utf16) {
          position += 2;
          width = 1;
        } else if (lead < 0x80) {
          position++;
        } else if (utf8) {
          position += lead < 0xe0
              ? 2
              : lead < 0xf0
              ? 3
              : 4;
        } else {
          final next = bytes[position + 1];
          if (encoding == 'big5hkscs' &&
              big5hkscs.layout.startsTwoUnitChar(first)) {
            width = big5hkscs.layout.textOf(lead, next)!.length;
          }
          position += encoding == 'gb18030' && next >= 0x30 && next <= 0x39
              ? 4
              : 2;
        }
        if (lead == 0x0d &&
            position + asciiWidth <= bytes.length &&
            unit(position) == 0x0a) {
          position += asciiWidth;
        }
        chars += width;
      }
      if (chars != boundary || position > bytes.length) {
        throw const FormatException('TXT 无法定位章节字符边界');
      }
      result[boundary] = position;
    }
    if (position != bytes.length) throw const FormatException('TXT 编码与文件内容不一致');
    return result;
  }

  static int _txtBoundary(String text, int start, int end, String encoding) {
    if (end == text.length) return end;
    final midpoint = start + (end - start) ~/ 2;
    for (var i = end - 1; i >= midpoint; i--) {
      if (text.codeUnitAt(i) == 0x0a) return i + 1;
    }
    final next = text.codeUnitAt(end);
    if ((next & 0xfc00) == 0xdc00 ||
        (encoding == 'big5hkscs' &&
            (next == 0x0304 || next == 0x030c) &&
            big5hkscs.layout.startsTwoUnitChar(text.codeUnitAt(end - 1)))) {
      return end - 1;
    }
    return end;
  }

  static List<_SectionDraft> _splitTxtSections(String text, String encoding) {
    final drafts = <_SectionDraft>[];
    final headingStarts = <int>[];
    String? volume;
    final lines = text.split('\n');
    var offset = 0;
    var prefaceHasText = false;

    for (final line in lines) {
      final lineStart = offset;
      offset += line.length + 1;
      final title = _collapse(line);
      if (title == null || title.isEmpty) continue;

      if (_volumeHeading.hasMatch(title)) {
        volume = _clampTitle(title);
        headingStarts.add(lineStart);
        continue;
      }
      if (!_chapterHeading.hasMatch(title) || !_looksLikeHeading(title)) {
        prefaceHasText = true;
        continue;
      }

      headingStarts.add(lineStart);
      if (drafts.isEmpty && prefaceHasText) {
        drafts.add(_SectionDraft(title: '前言', start: 0, end: lineStart));
      }
      drafts.add(
        _SectionDraft(
          title: _clampTitle(title),
          volume: volume,
          start: offset.clamp(0, text.length),
          end: text.length,
          headingStart: lineStart,
        ),
      );
      if (drafts.length > _maxSections) {
        throw const FormatException('TXT 章节数量超过限制');
      }
    }

    // 补齐每个章节的结束位置：下一个章节或卷标题开始处（或文件末尾）。
    if (drafts.isNotEmpty) {
      var boundaryIndex = 0;
      for (var i = 0; i < drafts.length; i++) {
        final draft = drafts[i];
        final ownStart = draft.headingStart;
        if (ownStart == null) continue;
        while (boundaryIndex < headingStarts.length &&
            headingStarts[boundaryIndex] <= ownStart) {
          boundaryIndex++;
        }
        final end = boundaryIndex < headingStarts.length
            ? headingStarts[boundaryIndex]
            : text.length;
        drafts[i] = draft.copyWithEnd(end);
      }
    }

    return drafts.isEmpty ? _splitTxtFallback(text, encoding) : drafts;
  }

  static List<_SectionDraft> _splitTxtFallback(String text, String encoding) {
    final drafts = <_SectionDraft>[];
    var start = 0;
    while (start < text.length) {
      final end = _txtBoundary(
        text,
        start,
        math.min(start + _txtFallbackChunk, text.length),
        encoding,
      );
      drafts.add(
        _SectionDraft(
          title: drafts.isEmpty && end >= text.length
              ? '正文'
              : '正文 ${drafts.length + 1}',
          start: start,
          end: end,
        ),
      );
      start = end;
    }
    return drafts;
  }

  // ---------------------------------------------------------------------------
  // EPUB structure
  // ---------------------------------------------------------------------------

  static Future<LocalNovelMetadata> _inspectEpub(
    File file,
    String displayName,
  ) async {
    final epub = await _EpubArchive.open(file);
    try {
      if (_hasDrm(epub)) {
        throw const FormatException('EPUB 受 DRM/加密保护，无法导入');
      }

      final opfPath = _findOpfPath(epub);
      final opfBytes = _readArchiveEntry(
        epub.require(opfPath, 'EPUB 元数据'),
        limit: _maxMarkupBytes,
        kind: 'EPUB 元数据',
      );
      final opf = _parseXml(_decodeMarkupBytes(opfBytes), 'EPUB 元数据');
      final root = opf.rootElement;
      if (root.name.local != 'package') {
        throw const FormatException('EPUB 元数据格式不受支持');
      }
      if (_isFixedLayout(root)) {
        throw const FormatException('EPUB 为固定版式（fixed layout），暂不支持');
      }

      final manifest = _readManifest(root, opfPath);
      final spine = _readSpine(root, manifest, epub);

      final title =
          _collapse(_firstDescendantText(root, 'metadata', 'title')) ??
          _titleFromDisplayName(displayName);
      final author = _readAuthor(root);
      final cover = _readCover(root, manifest, epub, opfPath);

      var drafts = _readEpub3Navigation(epub, manifest);
      if (drafts.isEmpty) {
        drafts = _readNcxNavigation(epub, manifest, root);
      }
      if (drafts.isEmpty) drafts = _readSpineFallback(epub, spine);

      if (drafts.isEmpty) {
        throw const FormatException('EPUB 没有可读章节');
      }
      return LocalNovelMetadata(
        title: _clampTitle(title),
        author: author,
        sections: _finalizeSections(drafts),
        cover: cover,
      );
    } finally {
      await epub.close();
    }
  }

  static Future<ChapterContent> _readEpub(
    File file,
    LocalNovelSection section,
  ) async {
    final epub = await _EpubArchive.open(file);
    try {
      if (_hasDrm(epub)) {
        throw const FormatException('EPUB 受 DRM/加密保护，无法读取');
      }
      return _readEpubSection(epub, section);
    } finally {
      await epub.close();
    }
  }

  /// 已打开压缩包时读取一章；同一文档的多章可复用 [documents] 缓存。
  static ChapterContent _readEpubSection(
    _EpubArchive epub,
    LocalNovelSection section, {
    Map<String, dom.Element>? documents,
  }) {
    final href = section.href;
    if (href == null || href.isEmpty) {
      throw const FormatException('EPUB 章节缺少文件位置');
    }
    var body = documents?[href];
    if (body == null) {
      final entry = epub.find(href);
      if (entry == null) {
        throw const FormatException('EPUB 章节文件不存在');
      }
      final bytes = _readArchiveEntry(
        entry,
        limit: _maxMarkupBytes,
        kind: 'EPUB 章节',
      );
      final document = html_parser.parse(_decodeMarkupBytes(bytes));
      body = document.body ?? document.documentElement;
      if (body == null) {
        throw const FormatException('EPUB 章节内容为空');
      }
      _sanitizeDocument(body, href, epub);
      // Keep a single XHTML tree resident while scanning the EPUB.
      documents?.clear();
      documents?[href] = body;
    }
    return _extractEpubSection(body, section);
  }

  /// 在整本书的离线正文里搜索关键词：单次打开文件，不联网。
  ///
  /// 只返回正文命中；章节标题由调用方按目录搜索。
  static Future<List<NovelSearchResult>> search(
    File file,
    LocalNovelFormat format,
    LocalNovelMetadata metadata,
    String query, {
    ZhConverter? converter,
    ZhConversionMode mode = ZhConversionMode.off,
    int maxResults = novelSearchMaxResults,
    bool Function()? isCancelled,
  }) async {
    if (query.trim().isEmpty) return const <NovelSearchResult>[];
    switch (format) {
      case LocalNovelFormat.txt:
        return _searchTxt(
          file,
          metadata,
          query,
          converter,
          mode,
          maxResults,
          isCancelled,
        );
      case LocalNovelFormat.epub:
        return _searchEpub(
          file,
          metadata,
          query,
          converter,
          mode,
          maxResults,
          isCancelled,
        );
    }
  }

  static Future<List<NovelSearchResult>> _searchTxt(
    File file,
    LocalNovelMetadata metadata,
    String query,
    ZhConverter? converter,
    ZhConversionMode mode,
    int maxResults,
    bool Function()? isCancelled,
  ) async {
    final bytes = await _readLocalFile(file, _maxTxtBytes, 'TXT 文件');
    final encoding = metadata.encoding;
    final results = <NovelSearchResult>[];
    for (var index = 0; index < metadata.sections.length; index++) {
      // 让出事件循环，输入变化才能真正中断这轮扫描。
      if (index % 32 == 0) await Future<void>.delayed(Duration.zero);
      if (isCancelled?.call() ?? false) return results;
      final section = metadata.sections[index];
      final start = section.start, end = section.end;
      if (encoding == null ||
          start == null ||
          end == null ||
          start < 0 ||
          end < start ||
          end > bytes.length) {
        continue;
      }
      final content = (
        html: '',
        text: start == end
            ? section.title
            : _normalizeNewlines(
                _decodeWithCanonical(
                  Uint8List.sublistView(bytes, start, end),
                  encoding,
                ),
              ).trim(),
      );
      results.addAll(
        _searchSection(
          index: index,
          section: section,
          content: content,
          query: query,
          converter: converter,
          mode: mode,
          remaining: maxResults - results.length,
        ),
      );
      if (results.length >= maxResults) break;
    }
    return results;
  }

  static Future<List<NovelSearchResult>> _searchEpub(
    File file,
    LocalNovelMetadata metadata,
    String query,
    ZhConverter? converter,
    ZhConversionMode mode,
    int maxResults,
    bool Function()? isCancelled,
  ) async {
    final epub = await _EpubArchive.open(file);
    try {
      if (_hasDrm(epub)) {
        throw const FormatException('EPUB 受 DRM/加密保护，无法搜索');
      }
      final documents = <String, dom.Element>{};
      final results = <NovelSearchResult>[];
      for (var index = 0; index < metadata.sections.length; index++) {
        // 让出事件循环，输入变化才能真正中断这轮扫描。
        if (index % 8 == 0) await Future<void>.delayed(Duration.zero);
        if (isCancelled?.call() ?? false) return results;
        final section = metadata.sections[index];
        final ChapterContent content;
        try {
          content = _readEpubSection(epub, section, documents: documents);
        } on FormatException {
          // 损坏的单章不阻断整本搜索。
          continue;
        }
        results.addAll(
          _searchSection(
            index: index,
            section: section,
            content: (html: content.html ?? '', text: content.text ?? ''),
            query: query,
            converter: converter,
            mode: mode,
            remaining: maxResults - results.length,
          ),
        );
        if (results.length >= maxResults) break;
      }
      return results;
    } finally {
      await epub.close();
    }
  }

  static List<NovelSearchResult> _searchSection({
    required int index,
    required LocalNovelSection section,
    required ({String html, String text}) content,
    required String query,
    required ZhConverter? converter,
    required ZhConversionMode mode,
    required int remaining,
  }) {
    if (remaining <= 0) return const <NovelSearchResult>[];
    return searchNovelChapterContent(
      chapterIndex: index,
      chapterTitle: section.title,
      volumeTitle: section.volume,
      content: content,
      query: query,
      converter: converter,
      mode: mode,
      maxHits: math.min(novelSearchMaxHits, remaining),
    );
  }

  static String _findOpfPath(_EpubArchive epub) {
    final container = epub.find('META-INF/container.xml');
    if (container != null) {
      final bytes = _readArchiveEntry(
        container,
        limit: _maxMarkupBytes,
        kind: 'EPUB 容器信息',
      );
      final document = _parseXml(_decodeMarkupBytes(bytes), 'EPUB 容器信息');
      final rootfile = _firstDescendant(document.rootElement, 'rootfile');
      final path = rootfile == null ? null : _attr(rootfile, 'full-path');
      if (path != null && path.trim().isNotEmpty) {
        final resolved = _resolveReference('META-INF/container.xml', path);
        if (resolved != null && epub.hasFile(resolved.$1)) {
          return resolved.$1;
        }
        final direct = _safeArchivePath(path);
        if (direct != null && epub.hasFile(direct)) return direct;
      }
    }

    final candidates = epub.paths
        .where((path) => path.toLowerCase().endsWith('.opf'))
        .toList();
    if (candidates.length == 1) return candidates.single;
    throw const FormatException('EPUB 缺少或损坏 OPF 元数据');
  }

  static Map<String, _ManifestItem> _readManifest(
    XmlElement package,
    String opfPath,
  ) {
    final manifestElement = _firstChild(package, 'manifest');
    if (manifestElement == null) {
      throw const FormatException('EPUB 缺少 manifest');
    }
    final items = <String, _ManifestItem>{};
    for (final element in manifestElement.childElements) {
      if (element.name.local != 'item') continue;
      final id = _attr(element, 'id');
      final href = _attr(element, 'href');
      if (id == null || id.isEmpty || href == null || href.isEmpty) continue;
      final resolved = _resolveReference(opfPath, href);
      if (resolved == null) continue;
      final properties = (_attr(element, 'properties') ?? '')
          .split(RegExp(r'\s+'))
          .where((value) => value.isNotEmpty)
          .toSet();
      items[id] = _ManifestItem(
        path: resolved.$1,
        mediaType: (_attr(element, 'media-type') ?? '').toLowerCase(),
        properties: properties,
      );
    }
    return items;
  }

  static List<_SpineDoc> _readSpine(
    XmlElement package,
    Map<String, _ManifestItem> manifest,
    _EpubArchive epub,
  ) {
    final spine = _firstChild(package, 'spine');
    if (spine == null) return const <_SpineDoc>[];
    final docs = <_SpineDoc>[];
    for (final itemref in spine.childElements) {
      if (itemref.name.local != 'itemref') continue;
      if (_attr(itemref, 'linear') == 'no') continue;
      final idref = _attr(itemref, 'idref');
      final item = idref == null ? null : manifest[idref];
      if (item == null || !epub.hasFile(item.path)) continue;
      if (!_isDocumentPath(item.path) ||
          !_isDocumentMediaType(item.mediaType)) {
        continue;
      }
      docs.add(_SpineDoc(item: item));
    }
    if (docs.isNotEmpty) return docs;

    // 全部标记为非 linear 时仍按顺序展示。
    for (final itemref in spine.childElements) {
      if (itemref.name.local != 'itemref') continue;
      final idref = _attr(itemref, 'idref');
      final item = idref == null ? null : manifest[idref];
      if (item == null || !epub.hasFile(item.path)) continue;
      if (!_isDocumentPath(item.path) ||
          !_isDocumentMediaType(item.mediaType)) {
        continue;
      }
      docs.add(_SpineDoc(item: item));
    }
    return docs;
  }

  static String? _readAuthor(XmlElement package) {
    final metadata = _firstChild(package, 'metadata');
    if (metadata == null) return null;
    final authors = <String>[];
    for (final creator in metadata.childElements) {
      if (creator.name.local != 'creator') continue;
      final value = _collapse(creator.innerText);
      if (value != null && value.isNotEmpty) authors.add(value);
    }
    if (authors.isEmpty) return null;
    return _clampTitle(authors.join('、'));
  }

  static String? _readCover(
    XmlElement package,
    Map<String, _ManifestItem> manifest,
    _EpubArchive epub,
    String opfPath,
  ) {
    final metadata = _firstChild(package, 'metadata');
    if (metadata != null) {
      for (final meta in metadata.childElements) {
        if (meta.name.local != 'meta') continue;
        if ((_attr(meta, 'name') ?? '').toLowerCase() != 'cover') continue;
        final id = _attr(meta, 'content');
        final item = id == null ? null : manifest[id];
        if (item != null &&
            item.mediaType.startsWith('image/') &&
            epub.hasFile(item.path)) {
          return item.path;
        }
      }
    }
    for (final item in manifest.values) {
      if (!item.properties.contains('cover-image')) continue;
      if (epub.hasFile(item.path)) return item.path;
    }
    final guide = _firstChild(package, 'guide');
    if (guide != null) {
      for (final reference in guide.childElements) {
        if (reference.name.local != 'reference') continue;
        if ((_attr(reference, 'type') ?? '').toLowerCase() != 'cover') continue;
        final href = _attr(reference, 'href');
        if (href == null) continue;
        final resolved = _resolveReference(opfPath, href);
        if (resolved != null && epub.hasFile(resolved.$1)) {
          return resolved.$1;
        }
        final direct = _safeArchivePath(href);
        if (direct != null && epub.hasFile(direct)) return direct;
      }
    }
    return null;
  }

  static bool _isFixedLayout(XmlElement package) {
    for (final meta in package.findAllElements('meta', namespaceUri: '*')) {
      final property = (_attr(meta, 'property') ?? '').toLowerCase();
      final propertyTokens = property.split(RegExp(r'\s+'));
      if (propertyTokens.contains('rendition:layout')) {
        final value = (_collapse(meta.innerText) ?? '').toLowerCase();
        if (value == 'pre-paginated') return true;
      }
      final name = (_attr(meta, 'name') ?? '').toLowerCase();
      if (name == 'fixed-layout' || name == 'rendition:layout') {
        final content =
            (_attr(meta, 'content') ?? _collapse(meta.innerText) ?? '')
                .toLowerCase();
        if (content == 'true' || content == 'pre-paginated') return true;
      }
    }
    for (final itemref in package.findAllElements(
      'itemref',
      namespaceUri: '*',
    )) {
      final properties = (_attr(itemref, 'properties') ?? '')
          .toLowerCase()
          .split(RegExp(r'\s+'));
      if (properties.contains('rendition:layout-pre-paginated') ||
          properties.contains('pre-paginated')) {
        return true;
      }
    }
    return false;
  }

  static bool _hasDrm(_EpubArchive epub) {
    final encryption = epub.find('META-INF/encryption.xml');
    if (encryption == null) return false;
    try {
      final bytes = _readArchiveEntry(
        encryption,
        limit: _maxMarkupBytes,
        kind: 'EPUB 加密信息',
      );
      final document = _parseXml(_decodeMarkupBytes(bytes), 'EPUB 加密信息');
      for (final reference in document.findAllElements(
        'CipherReference',
        namespaceUri: '*',
      )) {
        final uri = _attr(reference, 'URI');
        if (uri == null || uri.trim().isEmpty) continue;
        final decoded = _decodeUriComponent(uri).toLowerCase();
        final extension = p.url.extension(decoded);
        // IDPF/Adobe 字体混淆只影响字体文件；其余加密视为 DRM。
        if (!_fontExtensions.contains(extension)) return true;
      }
      return false;
    } catch (_) {
      return true;
    }
  }

  // ---------------------------------------------------------------------------
  // EPUB navigation
  // ---------------------------------------------------------------------------

  static List<_SectionDraft> _readEpub3Navigation(
    _EpubArchive epub,
    Map<String, _ManifestItem> manifest,
  ) {
    _ManifestItem? navItem;
    for (final item in manifest.values) {
      if (item.properties.contains('nav') &&
          _isDocumentPath(item.path) &&
          epub.hasFile(item.path)) {
        navItem = item;
        break;
      }
    }
    if (navItem == null) return const <_SectionDraft>[];

    final bytes = _readArchiveEntry(
      epub.require(navItem.path, 'EPUB 目录'),
      limit: _maxMarkupBytes,
      kind: 'EPUB 目录',
    );
    final document = html_parser.parse(_decodeMarkupBytes(bytes));
    final navs = <dom.Element>[];
    void collect(dom.Node node) {
      if (node is dom.Element) {
        if (node.localName == 'nav') navs.add(node);
        for (final child in node.nodes.toList()) {
          collect(child);
        }
      }
    }

    final root = document.documentElement;
    if (root == null) return const <_SectionDraft>[];
    collect(root);

    dom.Element? toc;
    for (final nav in navs) {
      final type = (_htmlAttr(nav, 'type') ?? '').toLowerCase();
      if (type.split(RegExp(r'\s+')).contains('toc')) {
        toc = nav;
        break;
      }
    }
    toc ??= navs.isEmpty ? null : navs.first;
    if (toc == null) return const <_SectionDraft>[];

    final drafts = <_SectionDraft>[];
    final seen = <String>{};
    void add(String title, String href, String? volume) {
      if (drafts.length >= _maxSections) {
        throw const FormatException('EPUB 章节数量超过限制');
      }
      final resolved = _resolveReference(navItem!.path, href);
      if (resolved == null) return;
      if (!epub.hasFile(resolved.$1)) return;
      if (!_isDocumentPath(resolved.$1)) return;
      final key = '${resolved.$1}#${resolved.$2 ?? ''}';
      if (!seen.add(key)) return;
      drafts.add(
        _SectionDraft(
          title: _sectionTitle(title, resolved.$2, resolved.$1),
          volume: volume == null ? null : _clampTitle(volume),
          href: resolved.$1,
          fragment: resolved.$2,
        ),
      );
    }

    final list = _firstDescendantElement(toc, 'ol');
    if (list != null) {
      _walkHtmlNav(list, null, add);
    } else {
      for (final anchor in toc.querySelectorAll('a[href]')) {
        final href = _htmlAttr(anchor, 'href');
        if (href == null || href.trim().isEmpty) continue;
        add(_collapse(anchor.text) ?? '', href, null);
      }
    }
    return drafts;
  }

  static void _walkHtmlNav(
    dom.Element list,
    String? volume,
    void Function(String title, String href, String? volume) add,
  ) {
    for (final li in list.children) {
      if (li.localName != 'li') continue;
      final anchor = _firstChildElement(li, 'a');
      final span = _firstChildElement(li, 'span');
      final nested = _firstChildElement(li, 'ol');
      final label =
          _collapse(anchor?.text) ?? _collapse(span?.text) ?? _ownText(li);
      final href = anchor == null ? null : _htmlAttr(anchor, 'href');
      if (href != null && href.trim().isNotEmpty) {
        add(label, href, volume);
        if (nested != null) {
          _walkHtmlNav(nested, label.isEmpty ? volume : label, add);
        }
      } else if (nested != null) {
        _walkHtmlNav(nested, label.isEmpty ? volume : label, add);
      }
    }
  }

  static List<_SectionDraft> _readNcxNavigation(
    _EpubArchive epub,
    Map<String, _ManifestItem> manifest,
    XmlElement package,
  ) {
    _ManifestItem? ncx;
    final spine = _firstChild(package, 'spine');
    if (spine != null) {
      final tocId = _attr(spine, 'toc');
      ncx = tocId == null ? null : manifest[tocId];
    }
    if (ncx == null) {
      for (final item in manifest.values) {
        if (item.mediaType == 'application/x-dtbncx+xml' &&
            epub.hasFile(item.path)) {
          ncx = item;
          break;
        }
      }
    }
    if (ncx == null) {
      for (final item in manifest.values) {
        if (item.path.toLowerCase().endsWith('.ncx') &&
            epub.hasFile(item.path)) {
          ncx = item;
          break;
        }
      }
    }
    if (ncx == null) return const <_SectionDraft>[];

    final ncxItem = ncx;
    final bytes = _readArchiveEntry(
      epub.require(ncxItem.path, 'EPUB NCX'),
      limit: _maxMarkupBytes,
      kind: 'EPUB NCX',
    );
    final document = _parseXml(_decodeMarkupBytes(bytes), 'EPUB NCX');
    final navMap = _firstDescendant(document.rootElement, 'navMap');
    if (navMap == null) return const <_SectionDraft>[];

    final drafts = <_SectionDraft>[];
    final seen = <String>{};
    void add(String title, String href, String? volume) {
      if (drafts.length >= _maxSections) {
        throw const FormatException('EPUB 章节数量超过限制');
      }
      final resolved = _resolveReference(ncxItem.path, href);
      if (resolved == null) return;
      if (!epub.hasFile(resolved.$1)) return;
      if (!_isDocumentPath(resolved.$1)) return;
      final key = '${resolved.$1}#${resolved.$2 ?? ''}';
      if (!seen.add(key)) return;
      drafts.add(
        _SectionDraft(
          title: _sectionTitle(title, resolved.$2, resolved.$1),
          volume: volume == null ? null : _clampTitle(volume),
          href: resolved.$1,
          fragment: resolved.$2,
        ),
      );
    }

    _walkNcx(navMap, null, add);
    return drafts;
  }

  static void _walkNcx(
    XmlElement parent,
    String? volume,
    void Function(String title, String href, String? volume) add,
  ) {
    for (final navPoint in parent.childElements) {
      if (navPoint.name.local != 'navPoint') continue;
      final labelElement = _firstDescendant(navPoint, 'navLabel');
      final textElement = labelElement == null
          ? null
          : _firstDescendant(labelElement, 'text');
      final label =
          _collapse(textElement?.innerText) ??
          _collapse(labelElement?.innerText) ??
          '';
      final content = _firstChild(navPoint, 'content');
      final href = content == null ? null : _attr(content, 'src');
      if (href != null && href.trim().isNotEmpty) {
        add(label, href, volume);
      }
      final hasNested = navPoint.childElements.any(
        (element) => element.name.local == 'navPoint',
      );
      if (hasNested) {
        _walkNcx(navPoint, label.isEmpty ? volume : label, add);
      }
    }
  }

  static List<_SectionDraft> _readSpineFallback(
    _EpubArchive epub,
    List<_SpineDoc> spine,
  ) {
    final drafts = <_SectionDraft>[];
    for (final doc in spine) {
      if (drafts.length >= _maxSections) {
        throw const FormatException('EPUB 章节数量超过限制');
      }
      var title = p.url.basenameWithoutExtension(doc.item.path);
      try {
        final bytes = _readArchiveEntry(
          epub.require(doc.item.path, 'EPUB 章节'),
          limit: _maxMarkupBytes,
          kind: 'EPUB 章节',
        );
        final document = html_parser.parse(_decodeMarkupBytes(bytes));
        final heading = document.querySelector('h1, h2, h3');
        final documentTitle = document.querySelector('title');
        final resolved =
            _collapse(heading?.text) ?? _collapse(documentTitle?.text);
        if (resolved != null && resolved.isNotEmpty) title = resolved;
      } catch (_) {
        // 标题读取失败时保留文件名，不影响导入。
      }
      drafts.add(_SectionDraft(title: _clampTitle(title), href: doc.item.path));
    }
    return drafts;
  }

  // ---------------------------------------------------------------------------
  // EPUB chapter extraction / sanitizing
  // ---------------------------------------------------------------------------

  static ChapterContent _extractEpubSection(
    dom.Element body,
    LocalNovelSection section,
  ) {
    final order = <dom.Element, int>{};
    final byId = <String, dom.Element>{};
    var counter = 0;
    void visit(dom.Node node) {
      if (node is dom.Element) {
        order[node] = counter++;
        final id = _htmlAttr(node, 'id');
        if (id != null && byId[id] == null) byId[id] = node;
        for (final child in node.nodes.toList()) {
          visit(child);
        }
      }
    }

    visit(body);

    dom.Element? startElement;
    var startOrder = 0;
    final fragment = section.fragment;
    if (fragment != null && fragment.isNotEmpty) {
      startElement = byId[fragment];
      if (startElement == null) {
        throw FormatException('EPUB 章节锚点缺失：$fragment');
      }
      final nearest = _nearestContentElement(startElement);
      startOrder = order[nearest ?? startElement]!;
    }

    var endOrder = 1 << 30;
    final endFragment = section.endFragment;
    if (endFragment != null && endFragment.isNotEmpty) {
      final endElement = byId[endFragment];
      if (endElement != null) {
        final nearest = _nearestContentElement(endElement);
        endOrder = order[nearest ?? endElement]!;
      }
    }

    final candidates = <dom.Element>[];
    void collect(dom.Node node) {
      if (node is dom.Element) {
        final name = node.localName;
        if (_contentTags.contains(name) &&
            !(name == 'img' && _hasContentAncestor(node))) {
          candidates.add(node);
        }
        for (final child in node.nodes.toList()) {
          collect(child);
        }
      }
    }

    collect(body);

    final buffer = StringBuffer();
    for (final element in candidates) {
      final position = order[element];
      if (position == null || position < startOrder || position >= endOrder) {
        continue;
      }
      if (buffer.isNotEmpty) buffer.write('\n');
      buffer.write(element.outerHtml);
    }

    final html = buffer.toString().trim();
    if (html.isNotEmpty) {
      return ChapterContent(html: html);
    }

    final container = startElement ?? body;
    final text = container.text.trim();
    return ChapterContent(text: text.isEmpty ? '本章暂无正文' : text);
  }

  static const Set<String> _contentTags = <String>{
    'p',
    'h1',
    'h2',
    'h3',
    'h4',
    'h5',
    'h6',
    'img',
  };

  static const Set<String> _dropTags = <String>{
    'script',
    'style',
    'iframe',
    'object',
    'embed',
    'form',
    'input',
    'button',
    'select',
    'option',
    'textarea',
    'link',
    'meta',
    'base',
    'video',
    'audio',
    'canvas',
    'noscript',
    'template',
    'svg',
    'math',
    'nav',
  };

  static dom.Element? _nearestContentElement(dom.Element element) {
    dom.Element? current = element;
    while (current != null) {
      if (_contentTags.contains(current.localName)) return current;
      current = current.parent;
    }
    return null;
  }

  static bool _hasContentAncestor(dom.Element element) {
    var current = element.parent;
    while (current != null) {
      if (_contentTags.contains(current.localName)) return true;
      current = current.parent;
    }
    return false;
  }

  static void _sanitizeDocument(
    dom.Element root,
    String documentPath,
    _EpubArchive epub,
  ) {
    final removals = <dom.Node>[];

    void visit(dom.Node node) {
      if (node is dom.Comment) {
        removals.add(node);
        return;
      }
      if (node is! dom.Element) return;
      final name = node.localName ?? '';
      if (_dropTags.contains(name)) {
        removals.add(node);
        return;
      }
      if (name == 'img' && !_rewriteImage(node, documentPath, epub)) {
        removals.add(node);
        return;
      }
      for (final key in node.attributes.keys.toList()) {
        final attribute = key.toString().toLowerCase();
        final value = node.attributes[key];
        if (!_allowedAttribute(name, attribute, value?.toString() ?? '')) {
          node.attributes.remove(key);
        }
      }
      for (final child in node.nodes.toList()) {
        visit(child);
      }
    }

    visit(root);
    for (final node in removals) {
      node.remove();
    }
  }

  static bool _allowedAttribute(String tag, String name, String value) {
    if (name.startsWith('on')) return false;
    if (name == 'id') return true;
    if (tag == 'img') {
      return name == 'src' ||
          name == 'alt' ||
          name == 'width' ||
          name == 'height';
    }
    if (name == 'class') return true;
    if (name == 'style') {
      final lower = value.toLowerCase();
      return !lower.contains('url(') &&
          !lower.contains('@import') &&
          !lower.contains('expression(') &&
          !lower.contains('javascript:');
    }
    return false;
  }

  static bool _rewriteImage(
    dom.Element image,
    String documentPath,
    _EpubArchive epub,
  ) {
    final source = _htmlAttr(image, 'src');
    if (source == null) return false;
    final raw = source.trim();
    if (raw.isEmpty) return false;
    final uri = Uri.tryParse(raw);
    if (uri == null || uri.hasScheme || raw.startsWith('//')) return false;

    final resolved = _resolveReference(documentPath, raw);
    String? target = resolved?.$1;
    if (target == null || !epub.hasFile(target)) {
      final direct = _safeArchivePath(_decodeUriComponent(uri.path));
      target = direct != null && epub.hasFile(direct) ? direct : null;
    }
    if (target == null || !epub.hasFile(target)) return false;
    final extension = p.url.extension(target).toLowerCase();
    if (!_imageExtensions.contains(extension)) return false;
    image.attributes['src'] = Uri(scheme: imageScheme, path: target).toString();
    return true;
  }

  // ---------------------------------------------------------------------------
  // Sections / JSON helpers
  // ---------------------------------------------------------------------------

  static List<LocalNovelSection> _finalizeSections(List<_SectionDraft> drafts) {
    final endFragments = <int, String>{};
    final byHref = <String, List<int>>{};
    for (var i = 0; i < drafts.length; i++) {
      final href = drafts[i].href;
      if (href == null) continue;
      (byHref[href] ??= <int>[]).add(i);
    }
    for (final indexes in byHref.values) {
      for (var i = 0; i + 1 < indexes.length; i++) {
        final next = drafts[indexes[i + 1]].fragment;
        if (next != null && next.isNotEmpty) {
          endFragments[indexes[i]] = next;
        }
      }
    }
    return <LocalNovelSection>[
      for (var i = 0; i < drafts.length; i++)
        LocalNovelSection(
          id: 's${i + 1}',
          title: drafts[i].title,
          volume: drafts[i].volume,
          start: drafts[i].start,
          end: drafts[i].end,
          href: drafts[i].href,
          fragment: drafts[i].fragment,
          endFragment: endFragments[i],
        ),
    ];
  }

  static String _sectionTitle(String title, String? fragment, String href) {
    final cleaned = _collapse(title);
    if (cleaned != null && cleaned.isNotEmpty) return _clampTitle(cleaned);
    if (fragment != null && fragment.isNotEmpty) return _clampTitle(fragment);
    return _clampTitle(p.url.basenameWithoutExtension(href));
  }

  static String _clampTitle(String value) {
    final trimmed = value.trim();
    return trimmed.length <= 200 ? trimmed : '${trimmed.substring(0, 200)}…';
  }

  static String _titleFromDisplayName(String displayName) {
    final base = p.basename(displayName.trim());
    if (base.isEmpty) return '未命名';
    final extension = p.extension(base);
    final name = extension.isEmpty
        ? base
        : base.substring(0, base.length - extension.length);
    final trimmed = name.trim();
    return _clampTitle(trimmed.isEmpty ? base : trimmed);
  }

  // ---------------------------------------------------------------------------
  // Encoding
  // ---------------------------------------------------------------------------

  static String _normalizeNewlines(String text) =>
      text.replaceAll('\r\n', '\n').replaceAll('\r', '\n');

  static ({String text, String encoding}) _decodeTextBytes(
    Uint8List bytes,
    String? requested,
  ) {
    final explicit = requested == null ? null : _canonicalEncoding(requested);
    if (requested != null && requested.trim().isNotEmpty) {
      if (explicit == null) {
        throw FormatException('不支持的文本编码：$requested');
      }
      final encoding = explicit == 'utf-16'
          ? _detectUtf16Endianness(bytes)
          : explicit;
      return (text: _decodeTxt(bytes, encoding), encoding: encoding);
    }

    if (_startsWith(bytes, const <int>[0xef, 0xbb, 0xbf])) {
      return (text: utf8.decode(bytes), encoding: 'utf-8');
    }
    if (_startsWith(bytes, const <int>[0xff, 0xfe])) {
      return (text: _decodeTxt(bytes, 'utf-16le'), encoding: 'utf-16le');
    }
    if (_startsWith(bytes, const <int>[0xfe, 0xff])) {
      return (text: _decodeTxt(bytes, 'utf-16be'), encoding: 'utf-16be');
    }

    final utf16 = _guessUtf16(bytes);
    if (utf16 != null) {
      return (text: _decodeTxt(bytes, utf16), encoding: utf16);
    }

    try {
      return (text: utf8.decode(bytes), encoding: 'utf-8');
    } on FormatException {
      // 继续尝试中文编码。
    }

    try {
      return (text: gb18030.decode(bytes), encoding: 'gb18030');
    } on FormatException {
      throw const FormatException('无法识别 TXT 文件编码（支持 UTF-8/UTF-16/GB18030）');
    }
  }

  static String _decodeTxt(Uint8List bytes, String encoding) {
    final decoded = _decodeWithCanonical(bytes, encoding);
    return encoding.startsWith('utf-16') ? _stripBomText(decoded) : decoded;
  }

  static String _decodeMarkupBytes(Uint8List bytes) {
    if (_startsWith(bytes, const <int>[0xef, 0xbb, 0xbf])) {
      return _stripBomText(utf8.decode(bytes.sublist(3)));
    }
    if (_startsWith(bytes, const <int>[0xff, 0xfe])) {
      return _decodeUtf16(bytes.sublist(2), littleEndian: true);
    }
    if (_startsWith(bytes, const <int>[0xfe, 0xff])) {
      return _decodeUtf16(bytes.sublist(2), littleEndian: false);
    }

    final head = latin1.decode(bytes.sublist(0, math.min(bytes.length, 1024)));
    final declaration = RegExp(
      r'''encoding\s*=\s*["']([^"']+)["']''',
      caseSensitive: false,
    ).firstMatch(head);
    final canonical = declaration == null
        ? null
        : _canonicalEncoding(declaration.group(1)!);
    if (canonical != null) {
      try {
        return _stripBomText(_decodeWithCanonical(bytes, canonical));
      } on FormatException {
        // 声明的编码与内容不符时回退到 UTF-8/GB18030。
      }
    }
    try {
      return _stripBomText(utf8.decode(bytes));
    } on FormatException {
      final codec = chineseEncodingByName('gb18030');
      if (codec == null) throw const FormatException('不支持的 EPUB 文本编码');
      return _stripBomText(codec.decode(bytes));
    }
  }

  static String _decodeWithCanonical(Uint8List bytes, String canonical) {
    switch (canonical) {
      case 'utf-8':
        return utf8.decode(bytes);
      case 'utf-16':
        return _decodeUtf16Auto(bytes);
      case 'utf-16le':
        return _decodeUtf16(bytes, littleEndian: true);
      case 'utf-16be':
        return _decodeUtf16(bytes, littleEndian: false);
      case 'gb18030':
      case 'gbk':
      case 'gb2312':
      case 'big5':
      case 'big5hkscs':
        final codec = chineseEncodingByName(canonical);
        if (codec == null) {
          throw FormatException('不支持的文本编码：$canonical');
        }
        return codec.decode(bytes);
      default:
        throw FormatException('不支持的文本编码：$canonical');
    }
  }

  static String? _canonicalEncoding(String raw) {
    final value = raw.trim().toLowerCase().replaceAll('_', '-');
    switch (value) {
      case 'utf8':
      case 'utf-8':
        return 'utf-8';
      case 'utf16':
      case 'utf-16':
        return 'utf-16';
      case 'utf16le':
      case 'utf-16le':
        return 'utf-16le';
      case 'utf16be':
      case 'utf-16be':
        return 'utf-16be';
      case 'gb18030':
      case 'gb-18030':
        return 'gb18030';
      case 'gbk':
      case 'cp936':
      case 'euc-cn':
      case 'x-gbk':
        return 'gbk';
      case 'gb2312':
      case 'gb-2312':
        return 'gb2312';
      case 'big5':
      case 'cp950':
        return 'big5';
      case 'big5-hkscs':
        return 'big5hkscs';
      default:
        return null;
    }
  }

  static String _decodeUtf16(Uint8List bytes, {required bool littleEndian}) {
    if (bytes.length.isOdd) {
      throw const FormatException('UTF-16 字节长度异常');
    }
    final units = Uint16List(bytes.length ~/ 2);
    for (var i = 0; i < units.length; i++) {
      final offset = i * 2;
      units[i] = littleEndian
          ? bytes[offset] | (bytes[offset + 1] << 8)
          : (bytes[offset] << 8) | bytes[offset + 1];
    }
    return String.fromCharCodes(units);
  }

  static String _decodeUtf16Auto(Uint8List bytes) {
    if (_startsWith(bytes, const <int>[0xff, 0xfe])) {
      return _decodeUtf16(bytes.sublist(2), littleEndian: true);
    }
    if (_startsWith(bytes, const <int>[0xfe, 0xff])) {
      return _decodeUtf16(bytes.sublist(2), littleEndian: false);
    }
    return _decodeUtf16(
      bytes,
      littleEndian: _detectUtf16Endianness(bytes) == 'utf-16le',
    );
  }

  static String? _guessUtf16(Uint8List bytes) {
    if (bytes.length < 4) return null;
    final sample = math.min(bytes.length, 4096);
    var zeros = 0;
    var evenZeros = 0;
    var oddZeros = 0;
    for (var i = 0; i < sample; i++) {
      if (bytes[i] != 0) continue;
      zeros++;
      if (i.isEven) {
        evenZeros++;
      } else {
        oddZeros++;
      }
    }
    if (zeros * 4 < sample) return null;
    return oddZeros >= evenZeros ? 'utf-16le' : 'utf-16be';
  }

  static String _detectUtf16Endianness(Uint8List bytes) {
    if (_startsWith(bytes, const <int>[0xff, 0xfe])) return 'utf-16le';
    if (_startsWith(bytes, const <int>[0xfe, 0xff])) return 'utf-16be';
    return _guessUtf16(bytes) ?? 'utf-16le';
  }

  static String _stripBomText(String text) =>
      text.startsWith('\uFEFF') ? text.substring(1) : text;

  static bool _startsWith(Uint8List bytes, List<int> prefix) {
    if (bytes.length < prefix.length) return false;
    for (var i = 0; i < prefix.length; i++) {
      if (bytes[i] != prefix[i]) return false;
    }
    return true;
  }

  // ---------------------------------------------------------------------------
  // Paths / archive access
  // ---------------------------------------------------------------------------

  static (String, String?)? _resolveReference(String basePath, String rawHref) {
    final raw = rawHref.trim();
    if (raw.isEmpty) return null;
    final uri = Uri.tryParse(raw);
    if (uri == null || uri.hasScheme || raw.startsWith('//')) return null;

    final decodedPath = _decodeUriComponent(uri.path);
    final fragment = uri.fragment.isEmpty
        ? null
        : _decodeUriComponent(uri.fragment);
    if (decodedPath.isEmpty) {
      final normalized = _normalizeArchivePath(basePath);
      return normalized == null ? null : (normalized, fragment);
    }

    var relative = _normalizeArchivePath(decodedPath);
    if (relative == null) return null;
    if (relative.startsWith('/')) relative = relative.substring(1);
    final baseDirectory = p.url.dirname(basePath);
    final resolved = p.url.normalize(p.url.join(baseDirectory, relative));
    if (!_isSafeRelativePath(resolved)) return null;
    return (resolved, fragment);
  }

  static String? _safeArchivePath(String raw) {
    final normalized = _normalizeArchivePath(_decodeUriComponent(raw));
    if (normalized == null) return null;
    final withoutSlash = normalized.startsWith('/')
        ? normalized.substring(1)
        : normalized;
    return _isSafeRelativePath(withoutSlash) ? withoutSlash : null;
  }

  static String? _normalizeArchivePath(String value) {
    var path = value.replaceAll(r'\', '/');
    while (path.startsWith('./')) {
      path = path.substring(2);
    }
    if (path.isEmpty) return null;
    if (path.contains('\u0000')) return null;
    return path;
  }

  static bool _isSafeRelativePath(String path) {
    if (path.isEmpty || path.startsWith('/')) return false;
    if (RegExp(r'^[A-Za-z]:').hasMatch(path)) return false;
    final segments = path.split('/');
    if (segments.any((segment) => segment == '..')) return false;
    return true;
  }

  static String _decodeUriComponent(String value) {
    try {
      return Uri.decodeComponent(value);
    } catch (_) {
      return value;
    }
  }

  static bool _isDocumentPath(String path) {
    final extension = p.url.extension(path).toLowerCase();
    return extension.isEmpty || _documentExtensions.contains(extension);
  }

  static bool _isDocumentMediaType(String mediaType) {
    if (mediaType.isEmpty) return true;
    return mediaType == 'application/xhtml+xml' ||
        mediaType == 'text/html' ||
        mediaType == 'application/xml' ||
        mediaType == 'text/xml';
  }

  static Future<Uint8List> _readLocalFile(
    File file,
    int limit,
    String kind,
  ) async {
    final stat = await file.stat();
    if (stat.type != FileSystemEntityType.file) {
      throw FormatException('$kind 不存在或不是普通文件');
    }
    if (stat.size <= 0) {
      throw FormatException('$kind 为空');
    }
    if (stat.size > limit) {
      throw FormatException('$kind 超过大小限制');
    }
    return file.readAsBytes();
  }

  static Uint8List _readArchiveEntry(
    ArchiveFile entry, {
    required int limit,
    required String kind,
  }) {
    if (!entry.isFile) {
      throw FormatException('$kind 不是文件');
    }
    if (entry.size > limit) {
      throw FormatException('$kind 超过大小限制');
    }
    final bytes = entry.readBytes();
    if (bytes == null || bytes.length != entry.size || bytes.length > limit) {
      throw FormatException('$kind 解压大小异常');
    }
    if (getCrc32(bytes) != entry.crc32) {
      throw FormatException('$kind CRC 校验失败');
    }
    return bytes;
  }

  // ---------------------------------------------------------------------------
  // XML / HTML helpers
  // ---------------------------------------------------------------------------

  static XmlDocument _parseXml(String text, String kind) {
    try {
      return XmlDocument.parse(text);
    } on XmlException catch (error) {
      throw FormatException('$kind 损坏：${error.message}');
    }
  }

  static XmlElement? _firstChild(XmlElement parent, String localName) {
    for (final element in parent.childElements) {
      if (element.name.local == localName) return element;
    }
    return null;
  }

  static XmlElement? _firstDescendant(XmlElement parent, String localName) {
    for (final element in parent.descendants.whereType<XmlElement>()) {
      if (element.name.local == localName) return element;
    }
    return null;
  }

  static String? _firstDescendantText(
    XmlElement parent,
    String container,
    String child,
  ) {
    final element = _firstDescendant(parent, container);
    if (element == null) return null;
    final found = _firstChild(element, child);
    return found == null ? null : _collapse(found.innerText);
  }

  static String? _attr(XmlElement element, String localName) {
    for (final attribute in element.attributes) {
      if (attribute.name.local == localName) return attribute.value;
    }
    return null;
  }

  static dom.Element? _firstChildElement(dom.Element parent, String localName) {
    for (final child in parent.children) {
      if (child.localName == localName) return child;
    }
    return null;
  }

  static dom.Element? _firstDescendantElement(
    dom.Element parent,
    String localName,
  ) {
    for (final child in parent.nodes) {
      if (child is! dom.Element) continue;
      if (child.localName == localName) return child;
      final nested = _firstDescendantElement(child, localName);
      if (nested != null) return nested;
    }
    return null;
  }

  static String? _htmlAttr(dom.Element element, String localName) {
    for (final entry in element.attributes.entries) {
      final name = entry.key.toString().toLowerCase();
      final simple = name.contains(':')
          ? name.substring(name.lastIndexOf(':') + 1)
          : name;
      if (simple == localName) return entry.value;
    }
    return null;
  }

  static String _ownText(dom.Element element) {
    final direct = StringBuffer();
    for (final child in element.nodes) {
      if (child is dom.Text) direct.write(child.data);
    }
    final value = _collapse(direct.toString());
    if (value != null && value.isNotEmpty) return value;
    for (final child in element.children) {
      final nested = _collapse(child.text);
      if (nested != null && nested.isNotEmpty) return nested;
    }
    return '';
  }

  static String? _collapse(String? value) {
    if (value == null) return null;
    final collapsed = value.replaceAll(RegExp(r'\s+'), ' ').trim();
    return collapsed.isEmpty ? null : collapsed;
  }

  // ---------------------------------------------------------------------------
  // Heading detection
  // ---------------------------------------------------------------------------

  static final RegExp _volumeHeading = RegExp(
    r'^第\s*[0-9零〇一二三四五六七八九十百千万两]+\s*[卷部集篇]',
  );

  static final RegExp _chapterHeading = RegExp(
    r'^第\s*[0-9零〇一二三四五六七八九十百千万两]+\s*[章节節回话話]'
    r'|^(?:Chapter|CHAPTER|Ch\.)\s*\d+'
    r'|^(?:Volume|VOLUME|Vol\.)\s*\d+'
    r'|^(?:序章|楔子|序言|前言|后记|後記|尾声|尾聲|终章|終章|番外(?:篇)?)'
    r'|^(?:Prologue|Epilogue|Afterword|Interlude)(?:\s|$)',
  );

  static bool _looksLikeHeading(String title) {
    if (title.length > 60) return false;
    if (title.endsWith('。') ||
        title.endsWith('！') ||
        title.endsWith('？') ||
        title.endsWith('；') ||
        title.endsWith('，')) {
      return false;
    }
    return _chapterHeading.hasMatch(title);
  }
}

// -----------------------------------------------------------------------------
// Internal records
// -----------------------------------------------------------------------------

class _SectionDraft {
  const _SectionDraft({
    required this.title,
    this.volume,
    this.start,
    this.end,
    this.headingStart,
    this.href,
    this.fragment,
  });

  final String title;
  final String? volume;
  final int? start;
  final int? end;
  final int? headingStart;
  final String? href;
  final String? fragment;

  _SectionDraft copyWithEnd(int value) => _SectionDraft(
    title: title,
    volume: volume,
    start: start,
    end: value,
    headingStart: headingStart,
    href: href,
    fragment: fragment,
  );
}

class _ManifestItem {
  const _ManifestItem({
    required this.path,
    required this.mediaType,
    required this.properties,
  });

  final String path;
  final String mediaType;
  final Set<String> properties;
}

class _SpineDoc {
  const _SpineDoc({required this.item});

  final _ManifestItem item;
}

/// An opened EPUB ZIP. Entry content is read lazily from the file handle, so
/// the whole archive is never materialized in memory.
class _EpubArchive {
  _EpubArchive._(this._input, this._entries);

  final InputFileStream _input;
  final Map<String, ArchiveFile> _entries;

  static Future<_EpubArchive> open(File file) async {
    final stat = await file.stat();
    if (stat.type != FileSystemEntityType.file) {
      throw const FormatException('EPUB 文件不存在或不是普通文件');
    }
    if (stat.size <= 0) {
      throw const FormatException('EPUB 文件为空');
    }
    if (stat.size > LocalNovelParser._maxArchiveBytes) {
      throw const FormatException('EPUB 文件超过大小限制');
    }

    final input = InputFileStream(file.path);
    try {
      final decoder = ZipDecoder();
      final archive = decoder.decodeStream(input);
      if (decoder.directory.fileHeaders.isEmpty) {
        throw const FormatException('不是有效的 EPUB（ZIP）文件');
      }
      if (decoder.directory.fileHeaders.length >
          LocalNovelParser._maxArchiveEntries) {
        throw const FormatException('EPUB 条目数量超过限制');
      }

      final names = <String>{};
      var total = 0;
      for (final header in decoder.directory.fileHeaders) {
        final zipFile = header.file;
        if (zipFile != null && (zipFile.flags & 0x1) != 0) {
          throw const FormatException('EPUB 受密码/加密保护');
        }
        final attributes = header.externalFileAttributes >> 16;
        if (attributes & 0xf000 == 0xa000) {
          throw const FormatException('EPUB 包含符号链接条目');
        }
        final name = _normalize(header.filename);
        if (name == null) {
          throw const FormatException('EPUB 包含不安全的条目路径');
        }
        if (!names.add(name)) {
          throw const FormatException('EPUB 包含重复条目');
        }
        total += zipFile?.uncompressedSize ?? 0;
        if (total > LocalNovelParser._maxTotalUncompressedBytes) {
          throw const FormatException('EPUB 解压大小超过限制');
        }
      }

      final entries = <String, ArchiveFile>{};
      for (final entry in archive) {
        if (!entry.isFile) continue;
        final name = _normalize(entry.name);
        if (name == null) continue;
        entries[name] = entry;
      }
      return _EpubArchive._(input, entries);
    } catch (_) {
      await input.close();
      rethrow;
    }
  }

  List<String> get paths => _entries.keys.toList(growable: false);

  bool hasFile(String path) => find(path) != null;

  ArchiveFile? find(String path) {
    final normalized = _normalize(path);
    if (normalized == null) return null;
    final exact = _entries[normalized];
    if (exact != null) return exact;
    final lower = normalized.toLowerCase();
    for (final entry in _entries.entries) {
      if (entry.key.toLowerCase() == lower) return entry.value;
    }
    return null;
  }

  ArchiveFile? findImage(String entryPath) {
    final raw = entryPath.trim();
    if (raw.isEmpty) return null;
    final candidates = <String>[raw];
    final decoded = LocalNovelParser._decodeUriComponent(raw);
    if (decoded != raw) candidates.add(decoded);
    for (final candidate in candidates) {
      final safe = LocalNovelParser._safeArchivePath(candidate);
      if (safe == null) continue;
      final entry = find(safe);
      if (entry != null) return entry;
    }
    return null;
  }

  ArchiveFile require(String path, String kind) {
    final entry = find(path);
    if (entry == null) throw FormatException('$kind 缺少文件：$path');
    return entry;
  }

  Future<void> close() => _input.close();

  static String? _normalize(String value) {
    var path = value.replaceAll(r'\', '/');
    while (path.startsWith('./')) {
      path = path.substring(2);
    }
    if (path.isEmpty || path.startsWith('/') || path.contains('\u0000')) {
      return null;
    }
    if (RegExp(r'^[A-Za-z]:').hasMatch(path)) return null;
    final segments = path.split('/');
    if (segments.any((segment) => segment == '..')) return null;
    return path;
  }
}
