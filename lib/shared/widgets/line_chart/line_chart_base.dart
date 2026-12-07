import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:sararia_portfolio/core/utils/date_formatter.dart';
import 'package:sararia_portfolio/features/market/presentation/chart_math.dart';

/// Tinggi area plot (di bawah pita label scrub). Seukuran chart Performance
/// Stockbit: sekitar 130 dp dari tick teratas ke tick terbawah.
const double lineChartPlotHeight = 146;

/// Pita tetap di atas plot untuk label tanggal saat scrub, supaya tata letak
/// tidak bergeser ketika scrub mulai.
const double lineChartBandHeight = 20;

/// Tinggi baris label tanggal sumbu X.
const double lineChartXLabelsHeight = 20;

/// Tinggi total chart: pita scrub + plot + baris label sumbu X.
const double lineChartHeight =
    lineChartBandHeight + lineChartPlotHeight + lineChartXLabelsHeight;

/// Lebar kolom label sumbu Y di kanan.
const double lineChartAxisWidth = 56;

/// Tebal garis semua seri.
const double lineChartStrokeWidth = 1.5;

/// Jumlah label tanggal sumbu X.
const int lineChartDateLabelCount = 5;

/// Jarak ujung plot ke label sumbu Y. Label rata kiri seperti Stockbit.
const double _axisGap = 8;

/// Ruang kosong bawaan di atas tick tertinggi dan di bawah tick terendah,
/// supaya label di tepi tidak terpotong.
const double lineChartInsetY = 8;

/// Satu garis pada chart; [values] searah dengan sumbu waktu, `null` memutus
/// garis.
class LineChartSeries {
  const LineChartSeries({
    required this.color,
    required this.values,
    this.dashed = false,
  });

  final Color color;
  final List<double?> values;

  /// Garis putus-putus, untuk garis pembanding seperti modal.
  final bool dashed;
}

/// Ukuran dan pemetaan yang dipakai chart, diberikan ke [LineChartBase]
/// `paintUnder` / `paintOver` supaya gambar tambahan (isian, label ekstrem)
/// sejajar dengan garis.
class LineChartGeometry {
  const LineChartGeometry({
    required this.size,
    required this.stepX,
    required this.yOf,
  });

  final Size size;
  final double stepX;
  final double Function(double value) yOf;

  Offset offsetOf(int index, double value) => Offset(stepX * index, yOf(value));
}

typedef LineChartLayer = void Function(Canvas canvas, LineChartGeometry g);

/// Fondasi semua chart garis: tata letak, sumbu Y (tick `niceTicks`), garis
/// acuan putus-putus, label tanggal sumbu X, dan scrub (tekan lama atau geser
/// horizontal) yang sama di mana pun.
///
/// Chart tertentu menambah gambar sendiri lewat [paintUnder] (di bawah garis)
/// dan [paintOver] (di atas garis, di bawah penanda scrub).
class LineChartBase extends StatefulWidget {
  const LineChartBase({
    required this.series,
    required this.formatAxis,
    super.key,
    this.times = const [],
    this.referenceValue,
    this.formatXLabel,
    this.formatScrubLabel,
    this.onScrub,
    this.showYAxis = true,
    this.tickTarget = 5,
    this.tickIntervals,
    this.showScrubLabel = true,
    this.insetY = lineChartInsetY,
    this.plotHeight = lineChartPlotHeight,
    this.paintUnder,
    this.paintOver,
  });

  final List<LineChartSeries> series;

  /// Waktu tiap titik; dipakai untuk label sumbu X. Kosong = tanpa label.
  final List<DateTime> times;

  /// Nilai garis acuan putus-putus, ikut menentukan skala sumbu Y.
  final double? referenceValue;

  /// Format label sumbu Y.
  final String Function(double value) formatAxis;

  /// Format label sumbu X; default tanggal ringkas (`24 Sep`).
  final String Function(DateTime time, Locale locale)? formatXLabel;

  /// Format label scrub di atas plot; default `19 Agu 26`.
  final String Function(DateTime time, Locale locale)? formatScrubLabel;

  /// Dipanggil dengan indeks titik yang di-scrub, atau `null` saat jari
  /// dilepas.
  final ValueChanged<int?>? onScrub;

  /// Tampilkan kolom label sumbu Y.
  final bool showYAxis;

  /// Perkiraan jumlah tick sumbu Y.
  final int tickTarget;

  /// Bila diisi, sumbu Y dibagi tepat sebanyak ini (lihat `evenTicks`),
  /// bukan kira-kira [tickTarget] tick.
  final int? tickIntervals;

  /// Tampilkan tanggal titik yang di-scrub di atas plot. Matikan bila
  /// pemanggil sudah menampilkannya sendiri; pitanya ikut hilang.
  final bool showScrubLabel;

  /// Ruang kosong di atas dan bawah skala; perbesar bila ada gambar tambahan
  /// di sekitar titik ekstrem.
  final double insetY;

  /// Tinggi area plot di bawah pita label scrub.
  final double plotHeight;

  final LineChartLayer? paintUnder;
  final LineChartLayer? paintOver;

  @override
  State<LineChartBase> createState() => _LineChartBaseState();
}

class _LineChartBaseState extends State<LineChartBase> {
  int? _scrubIndex;

  int get _count => widget.series.fold<int>(
    widget.times.length,
    (m, s) => s.values.length > m ? s.values.length : m,
  );

  void _updateScrub(double dx, double width) {
    final count = _count;
    final ratio = width <= 0 ? 0.0 : (dx / width).clamp(0.0, 1.0);
    final index = (ratio * (count - 1)).round().clamp(0, count - 1);
    if (index != _scrubIndex) {
      setState(() => _scrubIndex = index);
      unawaited(HapticFeedback.selectionClick());
      widget.onScrub?.call(index);
    }
  }

  void _clearScrub() {
    if (_scrubIndex == null) {
      return;
    }
    setState(() => _scrubIndex = null);
    widget.onScrub?.call(null);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context);
    final count = _count;
    final times = widget.times;
    final scaleValues = [
      for (final s in widget.series) ...s.values.whereType<double>(),
      ?widget.referenceValue,
    ];
    final lowest = scaleValues.reduce((a, b) => a < b ? a : b);
    final highest = scaleValues.reduce((a, b) => a > b ? a : b);
    final ticks = switch (widget.tickIntervals) {
      final intervals? => evenTicks(lowest, highest, intervals: intervals),
      null => niceTicks(lowest, highest, target: widget.tickTarget),
    };
    final bandHeight = widget.showScrubLabel ? lineChartBandHeight : 0.0;
    final scaleMin = ticks.first;
    final scaleMax = ticks.last;
    final labelStyle = theme.textTheme.bodySmall?.copyWith(
      fontSize: 11,
      color: theme.colorScheme.onSurfaceVariant,
    );

    double yFraction(double v) =>
        scaleMax == scaleMin ? 0.5 : 1 - (v - scaleMin) / (scaleMax - scaleMin);

    final scrub = _scrubIndex?.clamp(0, count - 1);
    final formatX = widget.formatXLabel ?? formatDayMonth;
    final formatScrub = widget.formatScrubLabel ?? formatDayMonthShortYear;
    final scrubLabel =
        widget.showScrubLabel && scrub != null && scrub < times.length
        ? formatScrub(times[scrub], locale)
        : null;

    final xLabels = <String>[
      if (times.length >= 2)
        for (var i = 0; i < lineChartDateLabelCount; i++)
          formatX(
            times[((times.length - 1) * i / (lineChartDateLabelCount - 1))
                .round()],
            locale,
          ),
    ];

    return SizedBox(
      height: bandHeight + widget.plotHeight + lineChartXLabelsHeight,
      child: Column(
        children: [
          SizedBox(
            height: bandHeight + widget.plotHeight,
            child: Row(
              children: [
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final width = constraints.maxWidth;
                      return GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onLongPressStart: (d) =>
                            _updateScrub(d.localPosition.dx, width),
                        onLongPressMoveUpdate: (d) =>
                            _updateScrub(d.localPosition.dx, width),
                        onLongPressEnd: (_) => _clearScrub(),
                        onLongPressCancel: _clearScrub,
                        onHorizontalDragStart: (d) =>
                            _updateScrub(d.localPosition.dx, width),
                        onHorizontalDragUpdate: (d) =>
                            _updateScrub(d.localPosition.dx, width),
                        onHorizontalDragEnd: (_) => _clearScrub(),
                        onHorizontalDragCancel: _clearScrub,
                        child: Stack(
                          children: [
                            Positioned.fill(
                              child: CustomPaint(
                                painter: _Painter(
                                  series: widget.series,
                                  count: count,
                                  min: scaleMin,
                                  max: scaleMax,
                                  referenceValue: widget.referenceValue,
                                  insetY: widget.insetY,
                                  bandHeight: bandHeight,
                                  referenceColor:
                                      theme.colorScheme.onSurfaceVariant,
                                  scrubIndex: scrub,
                                  scrubColor:
                                      theme.colorScheme.onSurfaceVariant,
                                  paintUnder: widget.paintUnder,
                                  paintOver: widget.paintOver,
                                ),
                              ),
                            ),
                            if (scrubLabel != null && scrub != null)
                              _scrubLabelWidget(
                                scrubLabel,
                                width,
                                width / (count - 1) * scrub,
                                labelStyle,
                              ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
                if (widget.showYAxis)
                  SizedBox(
                    width: lineChartAxisWidth,
                    child: Stack(
                      children: [
                        for (final tick in ticks)
                          Positioned(
                            top:
                                bandHeight +
                                widget.insetY +
                                yFraction(tick) *
                                    (widget.plotHeight - 2 * widget.insetY) -
                                8,
                            left: _axisGap,
                            child: Text(
                              widget.formatAxis(tick),
                              style: labelStyle,
                            ),
                          ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          SizedBox(
            height: lineChartXLabelsHeight,
            child: xLabels.isEmpty
                ? null
                : Padding(
                    padding: EdgeInsets.only(
                      top: 2,
                      right: widget.showYAxis ? lineChartAxisWidth : 0,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        for (final l in xLabels) Text(l, style: labelStyle),
                      ],
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

Widget _scrubLabelWidget(
  String text,
  double width,
  double x,
  TextStyle? style,
) {
  final tp = TextPainter(
    text: TextSpan(text: text, style: style),
    textDirection: TextDirection.ltr,
    maxLines: 1,
  )..layout();
  final maxLeft = (width - tp.width).clamp(0.0, width);
  final left = (x - tp.width / 2).clamp(0.0, maxLeft);
  return Positioned(
    left: left,
    top: (lineChartBandHeight - tp.height) / 2,
    child: Text(text, style: style, maxLines: 1),
  );
}

class _Painter extends CustomPainter {
  _Painter({
    required this.series,
    required this.count,
    required this.min,
    required this.max,
    required this.referenceValue,
    required this.insetY,
    required this.bandHeight,
    required this.referenceColor,
    required this.scrubIndex,
    required this.scrubColor,
    required this.paintUnder,
    required this.paintOver,
  });

  final List<LineChartSeries> series;
  final int count;
  final double min;
  final double max;
  final double? referenceValue;
  final double insetY;
  final double bandHeight;
  final Color referenceColor;
  final int? scrubIndex;
  final Color scrubColor;
  final LineChartLayer? paintUnder;
  final LineChartLayer? paintOver;

  @override
  void paint(Canvas canvas, Size size) {
    final plot = size.height - bandHeight - 2 * insetY;
    double yOf(double v) => max == min
        ? bandHeight + (size.height - bandHeight) / 2
        : bandHeight + insetY + plot - (v - min) / (max - min) * plot;
    final stepX = count > 1 ? size.width / (count - 1) : 0.0;
    final geometry = LineChartGeometry(size: size, stepX: stepX, yOf: yOf);

    if (referenceValue case final reference?) {
      final y = yOf(reference);
      final paint = Paint()
        ..color = referenceColor.withValues(alpha: 0.5)
        ..strokeWidth = 1;
      for (var x = 0.0; x < size.width; x += 8) {
        canvas.drawLine(Offset(x, y), Offset(x + 4, y), paint);
      }
    }

    paintUnder?.call(canvas, geometry);

    for (final line in series) {
      final paint = Paint()
        ..color = line.color
        ..style = PaintingStyle.stroke
        ..strokeWidth = lineChartStrokeWidth
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;
      if (line.dashed) {
        paint.strokeWidth = 1.5;
      }
      void draw(Path path) => canvas.drawPath(
        line.dashed ? _dashed(path) : path,
        paint,
      );
      Path? path;
      for (var i = 0; i < line.values.length; i++) {
        final v = line.values[i];
        if (v == null) {
          if (path != null) {
            draw(path);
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
        draw(path);
      }
    }

    paintOver?.call(canvas, geometry);

    if (scrubIndex case final index?) {
      final x = stepX * index;
      final dashPaint = Paint()
        ..color = scrubColor.withValues(alpha: 0.6)
        ..strokeWidth = 1;
      for (var y = bandHeight; y < size.height; y += 6) {
        final end = y + 3 > size.height ? size.height : y + 3;
        canvas.drawLine(Offset(x, y), Offset(x, end), dashPaint);
      }
      for (final line in series) {
        final v = index < line.values.length ? line.values[index] : null;
        if (v != null) {
          final o = Offset(x, yOf(v));
          canvas
            ..drawCircle(o, 4, Paint()..color = line.color)
            ..drawCircle(
              o,
              4,
              Paint()
                ..color = Colors.white
                ..style = PaintingStyle.stroke
                ..strokeWidth = 1.5,
            );
        }
      }
    }
  }

  /// Garis [source] dipotong-potong: 4 px garis, 4 px kosong.
  static Path _dashed(Path source) {
    final result = Path();
    for (final metric in source.computeMetrics()) {
      for (var d = 0.0; d < metric.length; d += 8) {
        result.addPath(metric.extractPath(d, d + 4), Offset.zero);
      }
    }
    return result;
  }

  @override
  bool shouldRepaint(covariant _Painter old) =>
      old.scrubIndex != scrubIndex ||
      old.series != series ||
      old.min != min ||
      old.max != max ||
      old.referenceValue != referenceValue ||
      old.insetY != insetY ||
      old.bandHeight != bandHeight ||
      old.referenceColor != referenceColor ||
      old.paintUnder != paintUnder ||
      old.paintOver != paintOver;
}
