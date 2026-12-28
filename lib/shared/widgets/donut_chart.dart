import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:sararia_portfolio/core/theme/app_spacing.dart';
import 'package:sararia_portfolio/shared/widgets/balance_text.dart';

// Ukuran cincin Stockbit, diukur dari layar aslinya (496 px dan 24 px pada
// kerapatan 3,25).
const _diameter = 152.0;
const _strokeWidth = 7.5;

/// Cincin tipis ala "Portfolio Allocation" Stockbit dengan total dan jumlah
/// irisannya di tengah.
class DonutChart extends StatelessWidget {
  const DonutChart({
    required this.values,
    required this.colors,
    required this.semanticsLabel,
    required this.total,
    required this.caption,
    super.key,
  });

  /// Persen tiap irisan.
  final List<double> values;
  final List<Color> colors;
  final String semanticsLabel;

  /// Total di lubang cincin, sudah disamarkan bila saldo disembunyikan.
  final String total;

  /// Keterangan di bawah [total], mis. "7 aset".
  final String caption;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Semantics(
        label: semanticsLabel,
        excludeSemantics: true,
        child: SizedBox.square(
          dimension: _diameter,
          child: CustomPaint(
            painter: _DonutPainter(
              values: values,
              colors: colors,
              trackColor: theme.colorScheme.surfaceContainerHighest,
            ),
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: BalanceText(
                      total,
                      maxLines: 1,
                      style: theme.textTheme.titleMedium,
                    ),
                  ),
                  Text(
                    caption,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DonutPainter extends CustomPainter {
  _DonutPainter({
    required this.values,
    required this.colors,
    required this.trackColor,
  });

  final List<double> values;
  final List<Color> colors;
  final Color trackColor;

  @override
  void paint(Canvas canvas, Size size) {
    const strokeWidth = _strokeWidth;
    final rect = Rect.fromLTWH(
      strokeWidth / 2,
      strokeWidth / 2,
      size.width - strokeWidth,
      size.height - strokeWidth,
    );
    Paint stroke(Color color) => Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;

    canvas.drawArc(rect, 0, 2 * math.pi, false, stroke(trackColor));

    // Dinormalkan terhadap 100% penuh, jadi alokasi tanpa kategori tampak
    // sebagai celah, bukan dibagi ke irisan lain.
    final total = values.fold<double>(0, (sum, value) => sum + value);
    if (total <= 0) {
      return;
    }
    final wholeCircle = math.max(total, 100);

    var startAngle = -math.pi / 2;
    for (var i = 0; i < values.length; i++) {
      final sweepAngle = (values[i] / wholeCircle) * 2 * math.pi;
      canvas.drawArc(rect, startAngle, sweepAngle, false, stroke(colors[i]));
      startAngle += sweepAngle;
    }
  }

  @override
  bool shouldRepaint(covariant _DonutPainter oldDelegate) {
    return oldDelegate.values != values ||
        oldDelegate.colors != colors ||
        oldDelegate.trackColor != trackColor;
  }
}
