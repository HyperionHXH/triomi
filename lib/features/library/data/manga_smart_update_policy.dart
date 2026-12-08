/// Per-work smart background update eligibility policy for manga.
///
/// Uses existing local metadata (`checkedAt`, `unreadCount`, recent new-chapter
/// discovery) with a simple elapsed-time schedule. Manual refreshes bypass this
/// policy completely.
enum MangaSmartSkipReason {
  hasUnread('有未读章节'),
  checkedRecently('近期已检查');

  const MangaSmartSkipReason(this.label);

  final String label;
}

class MangaSmartCheckDecision {
  const MangaSmartCheckDecision.check({required this.interval})
    : skipReason = null,
      nextEligibleAt = null;

  const MangaSmartCheckDecision.skip({
    required this.skipReason,
    required this.interval,
    this.nextEligibleAt,
  });

  final MangaSmartSkipReason? skipReason;
  final Duration interval;
  final DateTime? nextEligibleAt;

  bool get shouldCheck => skipReason == null;
}

abstract final class MangaSmartUpdatePolicy {
  /// Active works (new chapter discovered within [recentActivityWindow]) check
  /// at the normal 12-hour background cadence.
  static const Duration activeInterval = Duration(hours: 12);

  /// Quiet works (no recent new chapter) cool down to a 72-hour cadence.
  static const Duration quietInterval = Duration(hours: 72);

  /// Window during which a newly discovered chapter marks a work as active.
  static const Duration recentActivityWindow = Duration(days: 14);

  static MangaSmartCheckDecision evaluate({
    required int unreadCount,
    required DateTime? checkedAt,
    DateTime? lastNewChapterAt,
    int lastAdded = 0,
    String? lastStatus,
    DateTime? now,
  }) {
    final instant = now ?? DateTime.now();
    final effectiveNewAt = _latestNewChapterAt(
      lastNewChapterAt: lastNewChapterAt,
      checkedAt: checkedAt,
      lastAdded: lastAdded,
    );
    final isActive =
        effectiveNewAt != null &&
        !instant.isBefore(effectiveNewAt) &&
        instant.difference(effectiveNewAt) < recentActivityWindow;
    final interval = isActive ? activeInterval : quietInterval;

    if (unreadCount > 0) {
      return MangaSmartCheckDecision.skip(
        skipReason: MangaSmartSkipReason.hasUnread,
        interval: interval,
      );
    }

    if (checkedAt == null ||
        lastStatus == 'failed' ||
        instant.isBefore(checkedAt)) {
      return MangaSmartCheckDecision.check(interval: interval);
    }

    final elapsed = instant.difference(checkedAt);
    if (elapsed < interval) {
      return MangaSmartCheckDecision.skip(
        skipReason: MangaSmartSkipReason.checkedRecently,
        interval: interval,
        nextEligibleAt: checkedAt.add(interval),
      );
    }
    return MangaSmartCheckDecision.check(interval: interval);
  }

  static DateTime? _latestNewChapterAt({
    required DateTime? lastNewChapterAt,
    required DateTime? checkedAt,
    required int lastAdded,
  }) {
    final fromCheck = lastAdded > 0 ? checkedAt : null;
    if (lastNewChapterAt == null) return fromCheck;
    if (fromCheck == null) return lastNewChapterAt;
    return lastNewChapterAt.isAfter(fromCheck) ? lastNewChapterAt : fromCheck;
  }
}
