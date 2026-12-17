import 'package:flutter/foundation.dart';

import '../../../core/models/chapter.dart';
import '../episode_selector.dart';
import 'danmaku_session.dart';

/// Only an explicit regular episode label is safe across sites. Several
/// adapters report a chapter number even when it was inferred from list order.
final _regularLabel = RegExp(
  r'^(?:第\s*([0-9]+)\s*[集话話](?:\s|[:：·\-]|$)|(?:EP(?:ISODE)?\.?\s*)?([0-9]+)(?:\s*[集话話])?$)',
  caseSensitive: false,
);

final _nonRegularLabel = RegExp(
  r'\b(?:recap|preview|trailer|bonus)\b|总集|總集|特别|特別|先行',
  caseSensitive: false,
);

int? _regularNumber(Chapter chapter) {
  if (DanmakuSession.specialChapter(chapter) ||
      _nonRegularLabel.hasMatch(chapter.title)) {
    return null;
  }
  final label = _regularLabel.firstMatch(chapter.title.trim());
  if (label == null ||
      chapter.sourceMetadata?.toJson()[Chapter.generatedEpisodeTitle] == true) {
    return null;
  }
  final number = int.tryParse(label[1] ?? label[2]!);
  return number != null &&
          number > 0 &&
          (chapter.number == null || chapter.number == number)
      ? number
      : null;
}

typedef OpenedEpisodeMedia = ({
  Uri uri,
  Map<String, String> headers,
  bool omitCookies,
});

class EpisodeHandoff {
  EpisodeHandoff({
    required Chapter chapter,
    required List<Chapter> catalog,
    required this.position,
    required this.media,
  }) : previousTitle = chapter.title,
       _number = _uniqueOriginNumber(chapter, catalog);

  final String previousTitle;
  final int? _number;
  final Duration position;
  final OpenedEpisodeMedia? media;

  static int? _uniqueOriginNumber(Chapter previous, List<Chapter> catalog) {
    final number = _regularNumber(previous);
    if (number == null) return null;
    final road = playbackListOf(previous);
    var matches = 0;
    for (final chapter in catalog) {
      if (chapter.sourceId == previous.sourceId &&
          playbackListOf(chapter) == road &&
          _regularNumber(chapter) == number &&
          ++matches > 1) {
        return null;
      }
    }
    return matches == 1 ? number : null;
  }

  /// Multiple candidates (including multiple playback lists) need a choice.
  int? match(List<Chapter> catalog) {
    final number = _number;
    if (number == null) return null;
    int? index;
    for (var i = 0; i < catalog.length; i++) {
      if (_regularNumber(catalog[i]) != number) continue;
      if (index != null) return null;
      index = i;
    }
    return index == null || catalog[index].locked ? null : index;
  }

  /// A shared exact direct media URL and request headers are positive evidence
  /// for the same cut. Title, episode number and duration alone are not.
  Duration resumeAt(OpenedEpisodeMedia target) {
    final from = media;
    if (position <= Duration.zero ||
        from == null ||
        from.uri != target.uri ||
        from.omitCookies != target.omitCookies ||
        !mapEquals(from.headers, target.headers) ||
        !const {'http', 'https'}.contains(target.uri.scheme) ||
        target.uri.userInfo.isNotEmpty ||
        !RegExp(
          r'\.(?:mp4|m4v|webm|mkv|mov)$',
          caseSensitive: false,
        ).hasMatch(target.uri.path)) {
      return Duration.zero;
    }
    return position;
  }
}
