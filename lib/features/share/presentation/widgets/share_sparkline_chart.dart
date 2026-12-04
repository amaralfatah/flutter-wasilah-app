import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Grafik garis kurva return untuk kartu share v7:
/// - garis putus-putus baseline `0%`
/// - arsir gradien lembut dari kurva ke garis nol
/// - garis kurva 2px ujung membulat
/// - titik akhir dengan halo tipis 22%
class ShareSparklineChart extends StatelessWidget {
  const ShareSparklineChart({
    required this.series,
    required this.toneColor,
    required this.baselineColor,
    required this.unit,
    this.fillAlpha = 0.18,
    super.key,
  });

  final List<double> series;
  final Color toneColor;
  final Color baselineColor;

  /// `1cqw` dari lebar kartu induk (untuk ukuran titik akhir proporsional).
  final double unit;

  /// Opasitas awal arsiran gradien di bawah kurva.
  final double fillAlpha;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _SparklinePainter(
        series: series,
        toneColor: toneColor,
        baselineColor: baselineColor,
        unit: unit,
        fillAlpha: fillAlpha,
      ),
      child: const SizedBox.expand(),
    );
  }
}

class _SparklinePainter extends CustomPainter {
  const _SparklinePainter({
    required this.series,
    required this.toneColor,
    required this.baselineColor,
    required this.unit,
    required this.fillAlpha,
  });

  final List<double> series;
  final Color toneColor;
  final Color baselineColor;
  final double unit;
  final double fillAlpha;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 0 || size.height <= 0 || series.isEmpty) {
      return;
    }

    final points = series.length == 1 ? [0.0, series.first] : series;
    var lo = 0.0;
    var hi = 0.0;
    for (final value in points) {
      if (value < lo) lo = value;
      if (value > hi) hi = value;
    }
    final span = (hi - lo).abs() < 1e-9 ? 1.0 : hi - lo;

    // Seperti v7, titik akhir tepat di tepi kanan (segaris dengan teks rata
    // kanan); halo boleh melewati kanvas karena kartu punya padding.
    final haloRadius = unit * 2.6;
    final drawWidth = math.max<double>(1, size.width);
    final padY = size.height * 0.12;
    final usableHeight = math.max<double>(1, size.height - padY * 2);

    double yOf(double value) => padY + (1 - (value - lo) / span) * usableHeight;
    double xOf(int index) => points.length <= 1
        ? drawWidth
        : (index / (points.length - 1)) * drawWidth;

    final zeroY = yOf(0);
    final isUp = points.last >= 0;

    // 1. Garis putus-putus baseline 0%.
    final baselinePaint = Paint()
      ..color = baselineColor
      ..strokeWidth = 1
      ..style = PaintingStyle.stroke;
    const dashLen = 3.0;
    const gapLen = 4.0;
    for (var x = 0.0; x < drawWidth; x += dashLen + gapLen) {
      canvas.drawLine(
        Offset(x, zeroY),
        Offset(math.min(x + dashLen, drawWidth), zeroY),
        baselinePaint,
      );
    }

    // 2. Path kurva & area gradien menuju baseline nol.
    final linePath = Path()..moveTo(xOf(0), yOf(points.first));
    for (var i = 1; i < points.length; i++) {
      linePath.lineTo(xOf(i), yOf(points[i]));
    }

    final areaPath = Path.from(linePath)
      ..lineTo(drawWidth, zeroY)
      ..lineTo(0, zeroY)
      ..close();

    final areaPaint = Paint()
      ..shader = LinearGradient(
        begin: isUp ? Alignment.topCenter : Alignment.bottomCenter,
        end: isUp ? Alignment.bottomCenter : Alignment.topCenter,
        colors: [
          toneColor.withValues(alpha: fillAlpha),
          toneColor.withValues(alpha: 0),
        ],
      ).createShader(Rect.fromLTWH(0, 0, drawWidth, size.height))
      ..style = PaintingStyle.fill;
    canvas.drawPath(areaPath, areaPaint);

    // 3. Garis kurva utama.
    final linePaint = Paint()
      ..color = toneColor
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;
    canvas.drawPath(linePath, linePaint);

    // 4. Titik akhir + halo tipis 22%.
    final endCenter = Offset(drawWidth, yOf(points.last));
    canvas
      ..drawCircle(
        endCenter,
        haloRadius,
        Paint()..color = toneColor.withValues(alpha: 0.22),
      )
      ..drawCircle(
        endCenter,
        unit * 1.2,
        Paint()..color = toneColor,
      );
  }

  @override
  bool shouldRepaint(covariant _SparklinePainter oldDelegate) {
    return oldDelegate.series != series ||
        oldDelegate.toneColor != toneColor ||
        oldDelegate.baselineColor != baselineColor ||
        oldDelegate.unit != unit ||
        oldDelegate.fillAlpha != fillAlpha;
  }
}
