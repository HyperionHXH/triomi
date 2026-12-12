import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/models/media_type.dart';
import 'library_providers.dart';

/// Latest shared progress for one chapter, keyed by work and chapter source
/// identity so no caller has to reload a catalog.
class ChapterReadingProgress {
  const ChapterReadingProgress({
    this.position = 0,
    this.totalUnits,
    this.isComplete = false,
    this.visitedAt,
    this.chapterTitle = '',
  });

  /// Same anchor as `HistoryView.position`: anime seconds, manga page index,
  /// novel layout-block index plus visible fraction.
  final double position;

  /// Anime seconds, manga page count, novel layout-block count.
  final double? totalUnits;

  /// Chapter finished at its actual end, or explicitly marked read.
  final bool isComplete;

  final DateTime? visitedAt;
  final String chapterTitle;

  /// Exact, short progress copy. Null means unread or completed, so completed
  /// titles only fade and get no "完读" filler.
  String? label(MediaType type) {
    if (isComplete || !position.isFinite || position < 0) return null;
    final total = totalUnits;
    final hasTotal = total != null && total.isFinite && total > 0;
    if (!hasTotal && position == 0) return null;
    switch (type) {
      case MediaType.anime:
        final seconds = position.floor();
        final duration = Duration(seconds: seconds);
        String pair(int value) => value.toString().padLeft(2, '0');
        final clock =
            '${pair(duration.inMinutes.remainder(60))}:'
            '${pair(duration.inSeconds.remainder(60))}';
        return duration.inHours == 0 ? clock : '${duration.inHours}:$clock';
      case MediaType.manga:
        final page = position.floor() + 1;
        return hasTotal ? '$page / ${total.round()} 页' : '第 $page 页';
      case MediaType.novel:
        final paragraph = position.floor() + 1;
        return hasTotal ? '$paragraph / ${total.round()} 段' : '第 $paragraph 段';
    }
  }
}

/// Keyed work source/id plus chapter source/id.
final readingProgressProvider =
    StreamProvider<
      Map<(String, String, String, String), ChapterReadingProgress>
    >((ref) => ref.watch(libraryRepositoryProvider).watchReadingProgress());
