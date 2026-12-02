import 'dart:math' as math;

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

/// Compact non-interactive danmaku density strip placed above the seek slider.
class DanmakuDensityBar extends StatelessWidget {
  const DanmakuDensityBar({
    super.key,
    required this.buckets,
    required this.progress,
    this.height = 14,
  });

  final List<double> buckets;
  final double progress;
  final double height;

  @override
  Widget build(BuildContext context) {
    if (buckets.isEmpty) return const SizedBox.shrink();
    return IgnorePointer(
      child: RepaintBoundary(
        child: SizedBox(
          height: height,
          width: double.infinity,
          child: CustomPaint(
            painter: _DanmakuDensityPainter(
              buckets: buckets,
              progress: progress.clamp(0.0, 1.0),
            ),
          ),
        ),
      ),
    );
  }
}

class _DanmakuDensityPainter extends CustomPainter {
  _DanmakuDensityPainter({required this.buckets, required this.progress});

  final List<double> buckets;
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    if (buckets.isEmpty || size.width <= 0 || size.height <= 0) return;
    final slotWidth = size.width / buckets.length;
    final gap = math.min(1.5, slotWidth * 0.25);
    final barWidth = math.max(1.0, slotWidth - gap);
    final activePaint = Paint()..color = Colors.white.withValues(alpha: 0.72);
    final idlePaint = Paint()..color = Colors.white.withValues(alpha: 0.28);
    final radius = Radius.circular(math.min(1.5, barWidth / 2));

    for (var i = 0; i < buckets.length; i++) {
      final level = buckets[i].clamp(0.0, 1.0);
      if (level <= 0) continue;
      final barHeight = math.max(1.5, level * size.height);
      final left = i * slotWidth + (slotWidth - barWidth) / 2;
      final rect = RRect.fromRectAndCorners(
        Rect.fromLTWH(left, size.height - barHeight, barWidth, barHeight),
        topLeft: radius,
        topRight: radius,
      );
      final centerRatio = (i + 0.5) / buckets.length;
      canvas.drawRRect(rect, centerRatio <= progress ? activePaint : idlePaint);
    }
  }

  @override
  bool shouldRepaint(covariant _DanmakuDensityPainter oldDelegate) =>
      !identical(oldDelegate.buckets, buckets) ||
      (oldDelegate.progress - progress).abs() > 0.002;
}
