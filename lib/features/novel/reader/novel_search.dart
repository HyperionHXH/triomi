import 'dart:math' as math;

import '../../../core/models/chapter.dart';
import '../../../core/text/zh_converter.dart';
import 'novel_blocks.dart';

/// 搜索结果类型：章节标题或正文片段。
enum NovelSearchKind { title, body }

/// 一条搜索结果：所属章节、展示片段与正文位置。
class NovelSearchResult {
  const NovelSearchResult({
    required this.kind,
    required this.chapterIndex,
    required this.chapterTitle,
    required this.snippet,
    required this.matchStart,
    required this.matchEnd,
    this.volumeTitle,
    this.position = 0,
  });

  final NovelSearchKind kind;
  final int chapterIndex;
  final String chapterTitle;
  final String? volumeTitle;

  /// 展示片段；[matchStart]..[matchEnd] 是片段内的命中区间。
  final String snippet;
  final int matchStart;
  final int matchEnd;

  /// 正文命中在本章的位置：块号 + 块内字符比例；标题命中为 0。
  final double position;
}

/// 每章最多返回的正文命中数（长章节不会刷满结果列表）。
const int novelSearchMaxHits = 20;

/// 一次搜索最多返回的结果数（跨章离线搜索的总上限）。
const int novelSearchMaxResults = 200;

final RegExp _whitespace = RegExp(r'\s+');

RegExp _queryPattern(String query) =>
    RegExp(RegExp.escape(query), caseSensitive: false);

/// 章节标题搜索：按目录顺序返回命中章节，忽略大小写。
List<NovelSearchResult> searchNovelChapterTitles(
  List<Chapter> chapters,
  String query,
) {
  final trimmed = query.trim();
  if (trimmed.isEmpty) return const <NovelSearchResult>[];
  final pattern = _queryPattern(trimmed);
  final results = <NovelSearchResult>[];
  for (var index = 0; index < chapters.length; index++) {
    final chapter = chapters[index];
    final match = pattern.firstMatch(chapter.title);
    if (match == null) continue;
    results.add(
      NovelSearchResult(
        kind: NovelSearchKind.title,
        chapterIndex: index,
        chapterTitle: chapter.title,
        volumeTitle: chapter.volumeTitle,
        snippet: chapter.title,
        matchStart: match.start,
        matchEnd: match.end,
      ),
    );
  }
  return results;
}

/// 在已排版的正文块中搜索关键词；插图不参与。
List<NovelSearchResult> searchNovelBlocks({
  required int chapterIndex,
  required String chapterTitle,
  String? volumeTitle,
  required List<ReaderBlock> blocks,
  required String query,
  int maxHits = novelSearchMaxHits,
}) {
  final trimmed = query.trim();
  if (trimmed.isEmpty || blocks.isEmpty || maxHits <= 0) {
    return const <NovelSearchResult>[];
  }
  final pattern = _queryPattern(trimmed);
  final results = <NovelSearchResult>[];
  for (var index = 0; index < blocks.length; index++) {
    final text = switch (blocks[index]) {
      HeadingBlock(:final text) => text,
      ParagraphBlock(:final text) => text,
      IllustrationBlock() => null,
    };
    if (text == null || text.isEmpty) continue;
    for (final match in pattern.allMatches(text)) {
      final snippet = novelSearchSnippet(text, match.start, match.end);
      results.add(
        NovelSearchResult(
          kind: NovelSearchKind.body,
          chapterIndex: chapterIndex,
          chapterTitle: chapterTitle,
          volumeTitle: volumeTitle,
          snippet: snippet.text,
          matchStart: snippet.start,
          matchEnd: snippet.end,
          position: index + match.start / (text.length + 1),
        ),
      );
      if (results.length >= maxHits) return results;
    }
  }
  return results;
}

/// 搜索一章离线原始正文（本地书或已下载章节），不做任何网络请求。
List<NovelSearchResult> searchNovelChapterContent({
  required int chapterIndex,
  required String chapterTitle,
  String? volumeTitle,
  required ({String html, String text}) content,
  required String query,
  ZhConverter? converter,
  ZhConversionMode mode = ZhConversionMode.off,
  int maxHits = novelSearchMaxHits,
}) {
  if (query.trim().isEmpty) return const <NovelSearchResult>[];
  final blocks = ReaderContentParser.parse(
    bodyHtml: converter?.convert(content.html, mode) ?? content.html,
    bodyText: converter?.convert(content.text, mode) ?? content.text,
    preserveEmphasis: true,
  );
  return searchNovelBlocks(
    chapterIndex: chapterIndex,
    chapterTitle: chapterTitle,
    volumeTitle: volumeTitle,
    blocks: blocks,
    query: query,
    maxHits: maxHits,
  );
}

/// 截取命中前后的上下文并压平空白，返回片段与片段内的命中区间。
({String text, int start, int end}) novelSearchSnippet(
  String source,
  int start,
  int end, {
  int before = 18,
  int after = 30,
}) {
  final from = _safeBoundary(source, math.max(0, start - before));
  final to = _safeBoundary(source, math.min(source.length, end + after));
  final prefix = source.substring(from, start).replaceAll(_whitespace, ' ');
  final hit = source.substring(start, end).replaceAll(_whitespace, ' ');
  final suffix = source.substring(end, to).replaceAll(_whitespace, ' ');
  final head = from > 0 ? '…' : '';
  final tail = to < source.length ? '…' : '';
  return (
    text: '$head$prefix$hit$suffix$tail',
    start: head.length + prefix.length,
    end: head.length + prefix.length + hit.length,
  );
}

/// 不要把 UTF-16 代理对切成半个字符。
int _safeBoundary(String source, int index) {
  if (index <= 0 || index >= source.length) return index;
  final unit = source.codeUnitAt(index);
  return unit & 0xfc00 == 0xdc00 ? index - 1 : index;
}
