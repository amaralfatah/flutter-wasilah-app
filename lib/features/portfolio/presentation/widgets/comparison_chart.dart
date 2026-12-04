import 'package:flutter/material.dart';
import 'package:sararia_portfolio/core/utils/date_formatter.dart';
import 'package:sararia_portfolio/features/market/presentation/chart_math.dart';

const double _height = 200;
const double _axisWidth = 52;
const double _insetY = 16;
const int _dateLabelCount = 4;

/// Satu garis pada [ComparisonChart]; [values] searah dengan sumbu hari,
/// `null` memutus garis.
class ChartLine {
  const ChartLine({
    required this.key,
    required this.color,
    required this.values,
    this.width = 1.5,
  });

  final Object key;
  final Color color;
  final List<double?> values;
  final double width;
}

/// Grafik garis return (persen) dengan banyak garis dan satu skala sumbu Y.
class ComparisonChart extends StatelessWidget {
  const ComparisonChart({
    required this.lines,
    required this.emptyLabel,
    super.key,
    this.days = const [],
  });

  final List<ChartLine> lines;

  /// Tanggal tiap titik; dipakai untuk label sumbu X (sekitar empat).
  final List<DateTime> days;
  final String emptyLabel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final all = [for (final l in lines) ...l.values.whereType<double>()];
    final count = lines.fold<int>(
      0,
      (m, l) => l.values.length > m ? l.values.length : m,
    );
    if (all.isEmpty || count < 2) {
      return SizedBox(
        height: _height,
        child: Center(
          child: Text(
            emptyLabel,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      );
    }
    final lo = all.reduce((a, b) => a < b ? a : b);
    final hi = all.reduce((a, b) => a > b ? a : b);
    final ticks = niceTicks(lo < 0 ? lo : 0, hi > 0 ? hi : 0, target: 5);
    final min = ticks.first;
    final max = ticks.last;

    double yFraction(double v) =>
        max == min ? 0.5 : 1 - (v - min) / (max - min);

    final locale = Localizations.localeOf(context);
    final labelStyle = theme.textTheme.bodySmall?.copyWith(
      fontSize: 11,
      color: theme.colorScheme.onSurfaceVariant,
    );
    final dateLabels = <String>[
      if (days.length >= 2)
        for (var i = 0; i < _dateLabelCount; i++)
          formatDayMonth(
            days[((days.length - 1) * i / (_dateLabelCount - 1)).round()],
            locale,
          ),
    ];

    final chart = SizedBox(
      height: _height,
      child: Row(
        children: [
          Expanded(
            child: CustomPaint(
              size: const Size(double.infinity, _height),
              painter: _Painter(
                lines: lines,
                count: count,
                min: min,
                max: max,
                zeroColor: theme.colorScheme.outlineVariant,
              ),
            ),
          ),
          SizedBox(
            width: _axisWidth,
            child: Stack(
              children: [
                for (final tick in ticks)
                  Positioned(
                    top:
                        _insetY + yFraction(tick) * (_height - 2 * _insetY) - 8,
                    left: 8,
                    child: Text(
                      _tickLabel(tick),
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontSize: 11,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
    if (dateLabels.isEmpty) {
      return chart;
    }
    return Column(
      children: [
        chart,
        Padding(
          padding: const EdgeInsets.only(top: 4, right: _axisWidth),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [for (final l in dateLabels) Text(l, style: labelStyle)],
          ),
        ),
      ],
    );
  }
}

String _tickLabel(double v) {
  final text = v == v.roundToDouble()
      ? v.toStringAsFixed(0)
      : v.toStringAsFixed(1).replaceAll('.', ',');
  return '${v > 0 ? '+' : ''}$text%';
}

class _Painter extends CustomPainter {
  _Painter({
    required this.lines,
    required this.count,
    required this.min,
    required this.max,
    required this.zeroColor,
  });

  final List<ChartLine> lines;
  final int count;
  final double min;
  final double max;
  final Color zeroColor;

  @override
  void paint(Canvas canvas, Size size) {
    final plot = size.height - 2 * _insetY;
    double yOf(double v) => max == min
        ? size.height / 2
        : _insetY + plot - (v - min) / (max - min) * plot;
    final stepX = size.width / (count - 1);

    final zeroPaint = Paint()
      ..color = zeroColor
      ..strokeWidth = 1;
    final zeroY = yOf(0);
    for (var x = 0.0; x < size.width; x += 8) {
      canvas.drawLine(Offset(x, zeroY), Offset(x + 4, zeroY), zeroPaint);
    }

    for (final line in lines) {
      final paint = Paint()
        ..color = line.color
        ..style = PaintingStyle.stroke
        ..strokeWidth = line.width
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;
      Path? path;
      for (var i = 0; i < line.values.length; i++) {
        final v = line.values[i];
        if (v == null) {
          if (path != null) {
            canvas.drawPath(path, paint);
          }
          path = null;
          continue;
        }
        final o = Offset(stepX * i, yOf(v));
        if (path == null) {
          path = Path()..moveTo(o.dx, o.dy);
        } else {
          path.lineTo(o.dx, o.dy);
        }
      }
      if (path != null) {
        canvas.drawPath(path, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _Painter old) =>
      old.lines != lines ||
      old.min != min ||
      old.max != max ||
      old.zeroColor != zeroColor;
}
