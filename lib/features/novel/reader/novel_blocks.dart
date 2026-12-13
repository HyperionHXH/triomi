import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:html/dom.dart' as dom;
import 'package:html/parser.dart' as html_parser;

/// 小说正文的排版块：标题 / 段落 / 插图。
///
/// 移植自 Mixn 的 ReaderBlock + ReaderContentParser（MIT，用户自有代码）。
sealed class ReaderBlock {
  const ReaderBlock();
}

class HeadingBlock extends ReaderBlock {
  const HeadingBlock(this.text);

  final String text;
}

class ParagraphBlock extends ReaderBlock {
  const ParagraphBlock(
    this.text, {
    this.firstLineIndent = true,
    this.emphasis = const [],
  });

  final String text;
  final List<ReaderEmphasis> emphasis;

  /// 首行缩进两字符（LK 的 ln-paragraph--indent 或 CSS text-indent）。
  final bool firstLineIndent;
}

class ReaderEmphasis {
  const ReaderEmphasis(
    this.start,
    this.end, {
    required this.bold,
    required this.italic,
  });

  final int start, end;
  final bool bold, italic;

  static List<ReaderEmphasis> cut(
    List<ReaderEmphasis> spans,
    int start,
    int end, {
    int indent = 0,
  }) => [
    for (final span in spans)
      if (span.end > start && span.start < end)
        ReaderEmphasis(
          math.max(span.start, start) - start + indent,
          math.min(span.end, end) - start + indent,
          bold: span.bold,
          italic: span.italic,
        ),
  ];

  static TextSpan span(
    String text,
    List<ReaderEmphasis> spans, [
    TextStyle? style,
  ]) {
    if (spans.isEmpty) return TextSpan(text: text, style: style);
    final children = <TextSpan>[];
    var offset = 0;
    for (final span in spans) {
      if (offset < span.start) {
        children.add(TextSpan(text: text.substring(offset, span.start)));
      }
      children.add(
        TextSpan(
          text: text.substring(span.start, span.end),
          style: TextStyle(
            fontWeight: span.bold ? FontWeight.w700 : null,
            fontStyle: span.italic ? FontStyle.italic : null,
          ),
        ),
      );
      offset = span.end;
    }
    if (offset < text.length) {
      children.add(TextSpan(text: text.substring(offset)));
    }
    return TextSpan(style: style, children: children);
  }
}

class IllustrationBlock extends ReaderBlock {
  const IllustrationBlock(this.url, {this.width, this.height});

  final String url;
  final int? width;
  final int? height;

  double get aspectRatio =>
      (width != null && height != null && width! > 0 && height! > 0)
      ? width! / height!
      : 0.72;
}

/// 把正文（HTML 或纯文本）解析成排版块。
abstract final class ReaderContentParser {
  static final RegExp _paragraphRegex = RegExp(
    r'<(p|h[1-6])([^>]*)>(.*?)</\1>',
    caseSensitive: false,
    dotAll: true,
  );
  static final RegExp _imageRegex = RegExp(
    r'''<img\b((?:[^>"']|"[^"]*"|'[^']*')*)>''',
    caseSensitive: false,
    dotAll: true,
  );
  static final RegExp _tagRegex = RegExp(r'<[^>]+>');
  static final RegExp _breakTagRegex = RegExp(
    r'<br\s*/?>',
    caseSensitive: false,
  );
  static final RegExp _htmlEntityRegex = RegExp(
    r'&#(x[0-9a-f]+|[0-9]+);',
    caseSensitive: false,
  );
  // 注意：Dart 的 RegExp 里 `[^]]` 不是「非 ]」（与 Kotlin 不同），必须转义。
  static final RegExp _resourceTagRegex = RegExp(
    r'\[res\][^\]]*?\[/res\]',
    caseSensitive: false,
  );

  /// HTML 优先（保留插图），纯文本兜底。
  static List<ReaderBlock> parse({
    required String bodyHtml,
    required String bodyText,
    String? baseUrl,
    bool preserveEmphasis = false,
  }) {
    final htmlBlocks = _parseHtml(bodyHtml, baseUrl, preserveEmphasis);
    if (htmlBlocks.isNotEmpty) return htmlBlocks;

    final paragraphs = <ReaderBlock>[
      for (final line
          in bodyText
              .replaceAll(_resourceTagRegex, '\n【插图暂时无法加载】\n')
              .split('\n'))
        if (line.trim().isNotEmpty) ParagraphBlock(line.trim()),
    ];
    return paragraphs.isEmpty
        ? <ReaderBlock>[const ParagraphBlock('本章暂无正文', firstLineIndent: false)]
        : paragraphs;
  }

  static List<ReaderBlock> _parseHtml(
    String html,
    String? baseUrl,
    bool preserveEmphasis,
  ) {
    if (html.trim().isEmpty) return const <ReaderBlock>[];
    final blocks = <ReaderBlock>[];

    // 按文档顺序合并两类事件：p/h1-h6 段落块，以及不在任何段落里的独立 img。
    final paragraphMatches = _paragraphRegex.allMatches(html).toList();
    final events = <(int, RegExpMatch, bool)>[
      for (final match in paragraphMatches) (match.start, match, true),
      for (final match in _imageRegex.allMatches(html))
        if (!paragraphMatches.any(
          (paragraph) =>
              match.start >= paragraph.start && match.end <= paragraph.end,
        ))
          (match.start, match, false),
    ]..sort((a, b) => a.$1.compareTo(b.$1));

    for (final (_, match, isParagraph) in events) {
      final tag = (match.group(1) ?? 'img').toLowerCase();
      if (!isParagraph) {
        final illustration = _toIllustration(match, baseUrl);
        if (illustration != null) blocks.add(illustration);
        continue;
      }
      final attributes = match.group(2) ?? '';
      final content = match.group(3) ?? '';
      if (tag != 'p') {
        final text = _stripTags(content).trim();
        if (text.isNotEmpty) blocks.add(HeadingBlock(text));
        continue;
      }
      final indent =
          attributes.toLowerCase().contains('text-indent') ||
          attributes.toLowerCase().contains('ln-paragraph--indent');
      _appendParagraphContent(
        blocks,
        content,
        indent,
        baseUrl,
        preserveEmphasis,
      );
    }
    if (blocks.isEmpty) {
      _appendParagraphContent(
        blocks,
        html,
        false,
        baseUrl,
        preserveEmphasis,
      );
    }
    return blocks;
  }

  static String _stripTags(String raw) => raw
      .replaceAll(_breakTagRegex, '\n')
      .replaceAll(_tagRegex, '')
      .replaceAll('&nbsp;', ' ')
      .replaceAll('&amp;', '&')
      .replaceAll('&lt;', '<')
      .replaceAll('&gt;', '>')
      .replaceAll('&quot;', '"')
      .replaceAll('&#39;', "'")
      .trim();

  static void _appendParagraphContent(
    List<ReaderBlock> out,
    String content,
    bool firstLineIndent,
    String? baseUrl,
    bool preserveEmphasis,
  ) {
    var cursor = 0;
    var firstText = true;
    for (final match in _imageRegex.allMatches(content)) {
      _addText(
        out,
        content.substring(cursor, match.start),
        firstLineIndent && firstText,
        preserveEmphasis,
      );
      firstText = false;
      final illustration = _toIllustration(match, baseUrl);
      if (illustration != null) out.add(illustration);
      cursor = match.end;
    }
    _addText(
      out,
      content.substring(cursor),
      firstLineIndent && firstText,
      preserveEmphasis,
    );
  }

  static void _addText(
    List<ReaderBlock> out,
    String raw,
    bool firstLineIndent,
    bool preserveEmphasis,
  ) {
    if (preserveEmphasis && _emphasisTag.hasMatch(raw)) {
      final buffer = StringBuffer();
      final emphasis = <ReaderEmphasis>[];
      void visit(dom.Node node, bool bold, bool italic) {
        if (node is dom.Text) {
          final start = buffer.length;
          buffer.write(node.data);
          if (buffer.length > start && (bold || italic)) {
            emphasis.add(
              ReaderEmphasis(start, buffer.length, bold: bold, italic: italic),
            );
          }
          return;
        }
        if (node is dom.Element) {
          final tag = node.localName;
          if (tag == 'br') buffer.write('\n');
          bold = bold || tag == 'b' || tag == 'strong';
          italic = italic || tag == 'i' || tag == 'em';
        }
        for (final child in node.nodes) {
          visit(child, bold, italic);
        }
      }

      visit(html_parser.parseFragment(raw), false, false);
      final plain = buffer.toString();
      final text = plain.trim();
      final start = plain.length - plain.trimLeft().length;
      if (text.isNotEmpty) {
        out.add(
          ParagraphBlock(
            text,
            firstLineIndent: firstLineIndent,
            emphasis: ReaderEmphasis.cut(emphasis, start, start + text.length),
          ),
        );
      }
      return;
    }
    final text = raw
        .replaceAll(_breakTagRegex, '\n')
        .replaceAll(_tagRegex, '')
        .replaceAllMapped(_htmlEntityRegex, (Match match) {
          final rawCode = match.group(1) ?? '';
          final code = rawCode.startsWith('x') || rawCode.startsWith('X')
              ? int.tryParse(rawCode.substring(1), radix: 16)
              : int.tryParse(rawCode);
          if (code == null || code < 0 || code > 0x10FFFF) {
            return match.group(0) ?? '';
          }
          return String.fromCharCode(code);
        })
        .replaceAll('&nbsp;', ' ')
        .replaceAll('&amp;', '&')
        .replaceAll('&lt;', '<')
        .replaceAll('&gt;', '>')
        .replaceAll('&quot;', '"')
        .replaceAll('&#39;', "'")
        .trim();
    if (text.isNotEmpty) {
      out.add(ParagraphBlock(text, firstLineIndent: firstLineIndent));
    }
  }

  static final _emphasisTag = RegExp(
    r'<(?:strong|em|b|i)\b',
    caseSensitive: false,
  );

  static IllustrationBlock? _toIllustration(
    RegExpMatch match,
    String? baseUrl,
  ) {
    // The HTML parser handles entity-escaped signed queries, unquoted values,
    // and exact attribute names (a regex for `src` also matches `data-src`).
    final image = html_parser
        .parseFragment(match.group(0)!)
        .querySelector('img');
    if (image == null) return null;
    final attributes = image.attributes;
    final src = <String>[
      for (final name in ['data-src', 'data-original', 'data-url', 'src'])
        if (attributes[name] case final value? when value.trim().isNotEmpty)
          _imageUrl(value.trim(), baseUrl),
    ].firstOrNull;
    if (src == null) return null;
    return IllustrationBlock(
      src,
      width: int.tryParse(attributes['img-width'] ?? attributes['width'] ?? ''),
      height: int.tryParse(
        attributes['img-height'] ?? attributes['height'] ?? '',
      ),
    );
  }

  static String _imageUrl(String value, String? baseUrl) {
    final base = baseUrl == null ? null : Uri.tryParse(baseUrl);
    if (value.startsWith('//')) {
      return '${base?.scheme == 'http' ? 'http' : 'https'}:$value';
    }
    final uri = Uri.tryParse(value);
    if (uri != null &&
        !uri.hasScheme &&
        base != null &&
        (base.scheme == 'https' || base.scheme == 'http')) {
      return base.resolveUri(uri).toString();
    }
    // Explicit schemes and signed query bytes belong to the source. Do not
    // silently upgrade HTTP or split on `//` inside a query parameter.
    return value;
  }
}

/// 分页后的一个元素：文本片段或插图。
sealed class ReaderPageElement {
  const ReaderPageElement({required this.blockIndex});

  final int blockIndex;
}

class TextElement extends ReaderPageElement {
  const TextElement(
    this.text, {
    required this.heading,
    required this.firstLineIndent,
    required super.blockIndex,
    this.startOffset = 0,
    this.emphasis = const [],
  });

  final String text;
  final bool heading;
  final bool firstLineIndent;
  final List<ReaderEmphasis> emphasis;

  /// 原始段落中的字符偏移，不包括显示用的缩进。
  final int startOffset;
}

class IllustrationElement extends ReaderPageElement {
  const IllustrationElement(
    this.block,
    this.heightPx, {
    required super.blockIndex,
  });

  final IllustrationBlock block;
  final double heightPx;
}

/// 分好页的一页。
class ReaderPage {
  const ReaderPage(this.elements);

  final List<ReaderPageElement> elements;
}

/// 分页参数（与阅读设置一一对应）。
class PaginationStyle {
  const PaginationStyle({
    required this.paragraphStyle,
    required this.headingStyle,
    required this.pageWidth,
    required this.pageHeight,
    required this.spacing,
  });

  final TextStyle paragraphStyle;
  final TextStyle headingStyle;

  /// 页面内容区宽度（逻辑像素，已扣除页边距）。
  final double pageWidth;
  final double pageHeight;

  /// 段间距。
  final double spacing;
}

/// 把排版块切成页：跨页段落会按行切断，插图放不下就顺延到下一页。
///
/// 算法移植自 Mixn 的 `paginateReaderBlocks`（TextMeasurer → TextPainter）。
List<ReaderPage> paginateReaderBlocks(
  List<ReaderBlock> blocks,
  PaginationStyle style,
) {
  if (style.pageWidth <= 0 || style.pageHeight <= 0) {
    return const <ReaderPage>[];
  }

  final pages = <ReaderPage>[];
  var elements = <ReaderPageElement>[];
  var remainingHeight = style.pageHeight;
  final lineHeights = <TextStyle, double>{};

  void finishPage() {
    if (elements.isEmpty) return;
    pages.add(ReaderPage(List<ReaderPageElement>.of(elements)));
    elements = <ReaderPageElement>[];
    remainingHeight = style.pageHeight;
  }

  void reserveSpacing(double minimumContentHeight) {
    if (elements.isEmpty) return;
    if (remainingHeight - style.spacing < minimumContentHeight) {
      finishPage();
    } else {
      remainingHeight -= style.spacing;
    }
  }

  for (var blockIndex = 0; blockIndex < blocks.length; blockIndex++) {
    final block = blocks[blockIndex];

    if (block is IllustrationBlock) {
      final desiredHeight = math.min(
        style.pageWidth / block.aspectRatio,
        style.pageHeight,
      );
      reserveSpacing(desiredHeight);
      if (remainingHeight <= 0) finishPage();
      final imageHeight = math
          .min(desiredHeight, remainingHeight)
          .clamp(1.0, style.pageHeight);
      elements.add(
        IllustrationElement(block, imageHeight, blockIndex: blockIndex),
      );
      remainingHeight = math.max(remainingHeight - imageHeight, 0);
      continue;
    }

    // Heading / Paragraph
    final heading = block is HeadingBlock;
    final sourceText = block is HeadingBlock
        ? block.text
        : (block as ParagraphBlock).text;
    final shouldIndent = block is ParagraphBlock && block.firstLineIndent;
    final emphasis = block is ParagraphBlock
        ? block.emphasis
        : const <ReaderEmphasis>[];
    final baseStyle = heading ? style.headingStyle : style.paragraphStyle;
    // Flutter rounds glyph line metrics; fontSize * height can undercount each
    // line and admit a final line that does not actually fit on the page.
    final lineHeight = lineHeights.putIfAbsent(baseStyle, () {
      final probe = TextPainter(
        text: TextSpan(text: ' ', style: baseStyle),
        textDirection: TextDirection.ltr,
        textScaler: TextScaler.noScaling,
      )..layout(maxWidth: style.pageWidth);
      final height = probe.height;
      probe.dispose();
      return height;
    });
    var offset = 0;

    while (offset < sourceText.length) {
      reserveSpacing(lineHeight);
      if (remainingHeight < lineHeight) finishPage();
      final maxLines = math.max((remainingHeight / lineHeight).floor(), 1);
      final indentThisFragment = shouldIndent && offset == 0;

      // 首行缩进用两个全角空格近似（TextPainter 没有 textIndent）；
      // 缩进前缀参与测量，保证行数计算与显示一致。
      final prefix = indentThisFragment ? 2 : 0;
      // Shape a window around the visible lines, not the entire remaining
      // paragraph on every page. Grow when the window fits or ends near the cut.
      var limit = math.max(
        256,
        (style.pageWidth / (baseStyle.fontSize ?? 14) * maxLines * 3).ceil(),
      );
      final painter = TextPainter(
        textDirection: TextDirection.ltr,
        maxLines: maxLines,
        textScaler: TextScaler.noScaling,
      );
      late String remainingText;
      late int end;
      while (true) {
        var boundary = math.min(offset + limit, sourceText.length);
        if (boundary < sourceText.length &&
            sourceText.codeUnitAt(boundary) & 0xfc00 == 0xdc00) {
          boundary++;
        }
        final text = sourceText.substring(offset, boundary);
        remainingText = indentThisFragment ? '　　$text' : text;
        painter.text = ReaderEmphasis.span(
          remainingText,
          emphasis.isEmpty
              ? emphasis
              : ReaderEmphasis.cut(emphasis, offset, boundary, indent: prefix),
          baseStyle,
        );
        painter.layout(maxWidth: style.pageWidth);
        final lastLine = painter.computeLineMetrics().last;
        end = painter
            .getPositionForOffset(Offset(style.pageWidth, lastLine.baseline))
            .offset;
        if (boundary == sourceText.length ||
            (painter.didExceedMaxLines && remainingText.length - end > 64)) {
          break;
        }
        limit *= 2;
      }

      // 取最后一行行尾的字符位置：命中最后一行的右端
      // （整行则行尾，残行则文本末尾）。x 取行中点会命中行中间字符，
      // 导致每个段落都被切成两半。
      var safeEnd = painter.didExceedMaxLines
          ? end.clamp(prefix + 1, remainingText.length)
          : remainingText.length;
      if (safeEnd < remainingText.length &&
          remainingText.codeUnitAt(safeEnd) & 0xfc00 == 0xdc00) {
        safeEnd++;
      }
      elements.add(
        TextElement(
          remainingText.substring(0, safeEnd),
          heading: heading,
          firstLineIndent: indentThisFragment,
          blockIndex: blockIndex,
          startOffset: offset,
          emphasis: emphasis.isEmpty
              ? emphasis
              : ReaderEmphasis.cut(
                  emphasis,
                  offset,
                  offset + safeEnd - prefix,
                  indent: prefix,
                ),
        ),
      );
      remainingHeight = math.max(remainingHeight - painter.height, 0);
      offset += safeEnd - prefix;
      painter.dispose();
      if (offset < sourceText.length) finishPage();
    }
  }
  finishPage();

  return pages.isEmpty
      ? <ReaderPage>[const ReaderPage(<ReaderPageElement>[])]
      : pages;
}

/// position 的整数部分兼容旧版段落号，小数部分保存段内字符比例。
double readerElementPosition(
  ReaderPageElement element,
  List<ReaderBlock> blocks,
) {
  if (element is! TextElement) return element.blockIndex.toDouble();
  final block = blocks[element.blockIndex];
  final text = block is ParagraphBlock
      ? block.text
      : (block as HeadingBlock).text;
  return element.blockIndex + element.startOffset / (text.length + 1);
}

int readerPageForPosition(
  List<ReaderPage> pages,
  List<ReaderBlock> blocks,
  double position,
) {
  var result = 0;
  for (var i = 0; i < pages.length; i++) {
    if (pages[i].elements.isEmpty) continue;
    if (readerElementPosition(pages[i].elements.first, blocks) <=
        position + 1e-9) {
      result = i;
    } else {
      break;
    }
  }
  return result;
}
