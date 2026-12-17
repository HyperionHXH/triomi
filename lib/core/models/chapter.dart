import 'dart:convert';

import 'source_metadata.dart';

/// 播放线路（番剧多线路，对齐 Kazumi 的多视频源）。
class PlaySource {
  const PlaySource({
    required this.name,
    required this.url,
    this.headers = const {},
    this.webPage = false,
    this.unavailableVideoUrls = const [],
    this.useLegacyParser = false,
    this.mimeType,
    this.omitCookies = false,
  });

  final String name;
  final String url;
  final Map<String, String> headers;

  /// 动态网页由隔离 WebView 解析，不能把 HTML 直接交给解码器。
  final bool webPage;

  /// 来源声明的错误占位视频；命中时提示换线路，不冒充正片。
  final List<String> unavailableVideoUrls;

  /// Legacy Kazumi rules expose the media URL through an iframe query value.
  final bool useLegacyParser;

  /// Observed stream format for URLs without an informative filename suffix.
  final String? mimeType;

  /// The observed request deliberately excluded browser credentials.
  final bool omitCookies;
}

/// Read-only source discussion, rendered as native text rather than fake images.
class ChapterComment {
  const ChapterComment({
    required this.author,
    required this.text,
    this.replyTo,
  });

  final String author;
  final String text;
  final String? replyTo;

  Map<String, Object?> toJson() => {
    'author': author,
    'text': text,
    if (replyTo != null) 'replyTo': replyTo,
  };

  static ChapterComment? fromJson(Object? raw) {
    if (raw is! Map || raw['author'] is! String || raw['text'] is! String) {
      return null;
    }
    return ChapterComment(
      author: raw['author'] as String,
      text: raw['text'] as String,
      replyTo: raw['replyTo'] is String ? raw['replyTo'] as String : null,
    );
  }
}

/// Portable image context only. Account credentials stay in the secure HTTP host.
Map<String, String> publicImageHeaders(Object? value) {
  if (value is! Map) return const {};
  const allowed = {
    'referer',
    'user-agent',
    'origin',
    'accept',
    'accept-language',
  };
  return {
    for (final entry in value.entries)
      if (entry.key is String &&
          entry.value is String &&
          allowed.contains((entry.key as String).toLowerCase()) &&
          !(entry.value as String).contains(RegExp(r'[\r\n]')))
        entry.key as String: entry.value as String,
  };
}

/// 章节正文内容：按内容形态取其中一种。
class ChapterContent {
  const ChapterContent({
    this.images = const <String>[],
    this.text,
    this.html,
    this.playSources = const <PlaySource>[],
    this.danmakuUrl,
    this.fontFamily,
    this.fontData,
    this.comments = const <ChapterComment>[],
    this.commentMode,
    this.imageHeaders = const {},
  });

  /// 漫画：图片地址列表。
  final List<String> images;

  final Map<String, String> imageHeaders;

  /// 小说：纯文本正文（与 [html] 二选一，html 优先）。
  final String? text;

  /// 小说：HTML 正文（含插图段落，如轻之国度的 body_html）。
  final String? html;

  /// 番剧：播放线路列表。
  final List<PlaySource> playSources;

  /// 番剧：弹幕数据地址（返回弹弹play 格式的 JSON）。
  final String? danmakuUrl;

  /// 小说：正文需要的专用字体族（来源下发，如轻书架 B7）。
  ///
  /// 有值时阅读器必须用它渲染——站点把字形做了替换，用系统字体会显示乱码。
  final String? fontFamily;

  /// Base64 TTF/OTF required to render substituted glyphs after a restart.
  /// Stored with chapter content so offline downloads and backups are portable.
  final String? fontData;

  final List<ChapterComment> comments;

  /// Null means no discussion supplied; merge/separate also represent an empty
  /// discussion chapter, which is distinct from an unavailable image chapter.
  final String? commentMode;

  bool get isEmpty =>
      images.isEmpty &&
      (text == null || text!.isEmpty) &&
      (html == null || html!.isEmpty) &&
      playSources.isEmpty &&
      danmakuUrl == null &&
      comments.isEmpty &&
      commentMode == null;

  ChapterContent copyWith({
    List<String>? images,
    Map<String, String>? imageHeaders,
    List<ChapterComment>? comments,
  }) => ChapterContent(
    images: images ?? this.images,
    imageHeaders: imageHeaders ?? this.imageHeaders,
    text: text,
    html: html,
    playSources: playSources,
    danmakuUrl: danmakuUrl,
    fontFamily: fontFamily,
    fontData: fontData,
    comments: comments ?? this.comments,
    commentMode: commentMode,
  );

  /// 序列化为 JSON（离线缓存与备份共用）。
  Map<String, Object?> toJson() => <String, Object?>{
    'images': images,
    if (imageHeaders.isNotEmpty)
      'imageHeaders': publicImageHeaders(imageHeaders),
    'text': text,
    'html': html,
    'play': <Object?>[
      for (final source in playSources)
        <String, Object?>{
          'name': source.name,
          'url': source.url,
          'headers': source.headers,
          'webPage': source.webPage,
          'unavailableVideoUrls': source.unavailableVideoUrls,
          'useLegacyParser': source.useLegacyParser,
          if (source.mimeType != null) 'mimeType': source.mimeType,
          if (source.omitCookies) 'omitCookies': true,
        },
    ],
    'danmaku': danmakuUrl,
    'font': fontFamily,
    'fontData': fontData,
    if (comments.isNotEmpty || commentMode != null)
      'comments': [for (final comment in comments) comment.toJson()],
    if (commentMode != null) 'commentMode': commentMode,
  };

  static ChapterContent? decodeStored(String? raw) {
    if (raw == null || raw.isEmpty) return null;
    try {
      return fromJson(jsonDecode(raw));
    } on FormatException {
      return null;
    } on TypeError {
      return null;
    }
  }

  /// 反序列化；内容为空或格式不对时返回 null。
  static ChapterContent? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final content = ChapterContent(
      images: <String>[
        for (final url in (raw['images'] as List?) ?? const <Object?>[])
          if (url != null) url.toString(),
      ],
      text: raw['text'] as String?,
      html: raw['html'] as String?,
      playSources: <PlaySource>[
        for (final source in (raw['play'] as List?) ?? const <Object?>[])
          if (source is Map)
            PlaySource(
              name: '${source['name'] ?? '线路'}',
              url: '${source['url'] ?? ''}',
              headers: {
                if (source['headers'] is Map)
                  for (final e in (source['headers'] as Map).entries)
                    e.key.toString(): e.value.toString(),
              },
              webPage: source['webPage'] == true,
              useLegacyParser: source['useLegacyParser'] == true,
              mimeType: source['mimeType'] == 'application/vnd.apple.mpegurl'
                  ? 'application/vnd.apple.mpegurl'
                  : null,
              omitCookies: source['omitCookies'] == true,
              unavailableVideoUrls: [
                for (final url
                    in (source['unavailableVideoUrls'] as List?) ?? const [])
                  if (url is String) url,
              ],
            ),
      ],
      danmakuUrl: raw['danmaku'] as String?,
      fontFamily: raw['font'] as String?,
      fontData: raw['fontData'] as String?,
      imageHeaders: publicImageHeaders(raw['imageHeaders']),
      comments: [
        for (final value
            in raw['comments'] is List ? raw['comments'] as List : const [])
          ?ChapterComment.fromJson(value),
      ],
      commentMode: const {'merge', 'separate'}.contains(raw['commentMode'])
          ? raw['commentMode'] as String
          : null,
    );
    return content.isEmpty ? null : content;
  }
}

/// 章节 / 剧集。
///
/// 小说沿用 Mixn 的「卷 → 章」两级结构：[volumeTitle] 有值时表示该章属于某一卷；
/// 番剧与漫画为 null。
class Chapter {
  /// Source metadata key for display labels synthesized from catalog order.
  static const generatedEpisodeTitle = 'generatedEpisodeTitle';

  const Chapter({
    required this.sourceId,
    required this.remoteId,
    required this.title,
    this.url,
    this.number,
    this.sortIndex = 0,
    this.volumeTitle,
    this.releaseDate,
    this.locked = false,
    this.content,
    this.sourceMetadata,
  });

  final String sourceId;
  final String remoteId;
  final String title;

  /// 章节页地址；内容解析所需。
  final String? url;

  /// 章节号，支持 4.5 / 4.a 这类写法；无法识别时为 null。
  final double? number;

  /// 来源顺序（章节号缺失时仍能稳定排序）。
  final int sortIndex;

  final String? volumeTitle;
  final DateTime? releaseDate;

  /// 付费 / 锁定章节：只标注，不绕过、不缓存、不导出。
  final bool locked;

  /// 内容解析结果（未解析时为 null）。
  final ChapterContent? content;
  final SourceMetadata? sourceMetadata;

  Chapter copyWith({ChapterContent? content}) => Chapter(
    sourceId: sourceId,
    remoteId: remoteId,
    title: title,
    url: url,
    number: number,
    sortIndex: sortIndex,
    volumeTitle: volumeTitle,
    releaseDate: releaseDate,
    locked: locked,
    content: content ?? this.content,
    sourceMetadata: sourceMetadata,
  );

  /// 从章节标题里尽力解析章节号（对齐 Mihon 的章节号识别的简化版）。
  ///
  /// 支持 `第12话`、`第 12.5 章`、`Ch.4`、`4.a`、`Vol.1 Ch.2` 等常见写法，
  /// 取标题中第一个数字（可带小数）作为章节号；解析不到返回 null。
  static double? parseNumber(String title) {
    final match = RegExp(r'(\d+(?:\.\d+)?)').firstMatch(title);
    if (match == null) return null;
    return double.tryParse(match.group(1)!);
  }
}
