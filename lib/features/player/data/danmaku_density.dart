import 'package:flutter/material.dart';

import 'hybrid_danmaku_models.dart';

const int danmakuDensityBucketCount = 60;

/// Quantizes pre-shifted danmaku timestamps into fixed normalized density bins.
List<double> buildDanmakuDensityBuckets(
  List<DanmakuComment> comments,
  Duration duration, {
  int bucketCount = danmakuDensityBucketCount,
}) {
  if (duration <= Duration.zero || comments.isEmpty || bucketCount <= 0) {
    return const [];
  }
  final totalSeconds = duration.inMilliseconds / 1000.0;
  if (!totalSeconds.isFinite || totalSeconds <= 0) return const [];
  final counts = List<int>.filled(bucketCount, 0);
  var maxCount = 0;
  for (final comment in comments) {
    final time = comment.time;
    if (!time.isFinite || time < 0 || time > totalSeconds) continue;
    final index = time == totalSeconds
        ? bucketCount - 1
        : (time / totalSeconds * bucketCount).floor().clamp(0, bucketCount - 1);
    final next = ++counts[index];
    if (next > maxCount) maxCount = next;
  }
  if (maxCount == 0) return const [];
  return List<double>.unmodifiable([
    for (final count in counts) count / maxCount,
  ]);
}

/// Non-interactive density profile sharing the seek track's time axis.
class DanmakuDensityProfile extends StatelessWidget {
  const DanmakuDensityProfile({super.key, required this.buckets});

  final List<double> buckets;

  @override
  Widget build(BuildContext context) {
    if (buckets.isEmpty) return const SizedBox.shrink();
    return IgnorePointer(
      child: RepaintBoundary(
        child: CustomPaint(painter: _DanmakuDensityPainter(buckets)),
      ),
    );
  }
}

class _DanmakuDensityPainter extends CustomPainter {
  _DanmakuDensityPainter(this.buckets);

  final List<double> buckets;

  @override
  void paint(Canvas canvas, Size size) {
    if (buckets.isEmpty || size.width <= 0 || size.height <= 0) return;
    final step = size.width / buckets.length;
    var x = 0.0;
    var y = size.height;
    final area = Path()..moveTo(x, y);
    for (var i = 0; i <= buckets.length; i++) {
      final nextX = i == buckets.length ? size.width : (i + .5) * step;
      final nextY = i == buckets.length
          ? size.height
          : (1 - buckets[i]) * size.height;
      final midpoint = (x + nextX) / 2;
      area.cubicTo(midpoint, y, midpoint, nextY, nextX, nextY);
      x = nextX;
      y = nextY;
    }
    canvas.drawPath(area..close(), Paint()..color = const Color(0x47FFFFFF));
  }

  @override
  bool shouldRepaint(covariant _DanmakuDensityPainter oldDelegate) =>
      !identical(oldDelegate.buckets, buckets);
}
