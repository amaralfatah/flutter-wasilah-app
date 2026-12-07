import 'package:flutter/material.dart';
import 'package:sararia_portfolio/core/theme/app_colors.dart';
import 'package:sararia_portfolio/core/utils/currency_formatter.dart';
import 'package:sararia_portfolio/features/market/data/models/price_series.dart';
import 'package:sararia_portfolio/l10n/l10n_extensions.dart';
import 'package:sararia_portfolio/shared/widgets/line_chart/line_chart_base.dart';

/// Ruang di atas dan bawah skala saat label nilai ekstrem tampil.
const double _extremeLabelInset = 18;

/// Chart garis harga penutupan ala Stockbit di atas [LineChartBase]: isian
/// gradien, label titik ekstrem, dan scrub lewat [onScrub] / [onScrubIndex].
class PriceLineChart extends StatelessWidget {
  const PriceLineChart({
    required this.points,
    required this.referencePrice,
    required this.currency,
    super.key,
    this.onScrub,
    this.onScrubIndex,
    this.formatValue,
    this.formatAxis,
    this.secondaryValues,
    this.secondaryColor,
    this.secondaryDashed = false,
    this.positive,
    this.tickTarget = 5,
    this.showExtremeLabels = true,
    this.showYAxis = true,
    this.tickIntervals,
    this.showScrubLabel = true,
    this.formatXLabel,
  });

  /// Titik chart, terurut lama ke baru.
  final List<PricePoint> points;

  /// Garis acuan putus-putus (penutupan kemarin, atau titik pertama range).
  final double? referencePrice;
  final String currency;

  /// Dipanggil dengan titik yang sedang di-scrub, atau `null` saat jari
  /// dilepas.
  final ValueChanged<PricePoint?>? onScrub;

  /// Sama seperti [onScrub] tapi dengan indeks titik.
  final ValueChanged<int?>? onScrubIndex;

  /// Format label titik ekstrem; default harga dalam [currency].
  final String Function(double value)? formatValue;

  /// Format label sumbu Y; default harga bulat dalam [currency].
  final String Function(double value)? formatAxis;

  /// Garis pembanding tanpa isian (mis. modal, seperti garis IHSG di chart
  /// performa Stockbit), sejajar indeks dengan [points]; `null` = putus.
  final List<double?>? secondaryValues;
  final Color? secondaryColor;

  /// Lihat [LineChartSeries.dashed].
  final bool secondaryDashed;

  /// Warna naik (hijau) atau turun (merah). Bila `null`, warnanya
  /// ditentukan dari titik terakhir dibanding [referencePrice] atau titik
  /// pertama.
  final bool? positive;

  /// Perkiraan jumlah tick sumbu Y.
  final int tickTarget;

  /// Label nilai tertinggi/terendah di garis; chart performa portofolio
  /// Stockbit tidak menampilkannya.
  final bool showExtremeLabels;

  /// Tampilkan kolom label nominal sumbu Y di kanan; dinonaktifkan saat mode
  /// sembunyikan saldo aktif pada grafik histori portofolio/aset.
  final bool showYAxis;

  /// Lihat [LineChartBase.tickIntervals].
  final int? tickIntervals;

  /// Lihat [LineChartBase.showScrubLabel].
  final bool showScrubLabel;

  /// Format label sumbu X; default jam untuk seri di bawah dua hari,
  /// selain itu tanggal ringkas.
  final String Function(DateTime time, Locale locale)? formatXLabel;

  @override
  Widget build(BuildContext context) {
    if (points.length < 2) {
      return SizedBox(
        height: showScrubLabel
            ? lineChartHeight
            : lineChartHeight - lineChartBandHeight,
        child: Center(
          child: Text(
            context.l10n.marketChartEmpty,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      );
    }

    final closes = points.map((point) => point.close).toList();
    final reference = referencePrice;
    // maxIndex/minIndex mengacu ke titik ekstrem di antara `closes` saja,
    // bukan skala gabungan (yang bisa memasukkan referencePrice).
    final closesMin = closes.reduce((a, b) => a < b ? a : b);
    final closesMax = closes.reduce((a, b) => a > b ? a : b);
    final maxIndex = closes.indexOf(closesMax);
    final minIndex = closes.indexOf(closesMin);

    final isPositive = positive ?? closes.last >= (reference ?? closes.first);
    final lineColor = isPositive
        ? AppColors.positiveOf(context)
        : AppColors.negativeOf(context);
    final colorScheme = Theme.of(context).colorScheme;
    final format = formatValue ?? (value) => formatPrice(value, currency);
    final intraday =
        points.last.time.difference(points.first.time) <
        const Duration(days: 2);

    return LineChartBase(
      series: [
        if (secondaryValues case final secondary?)
          LineChartSeries(
            color: secondaryColor ?? colorScheme.tertiary,
            values: secondary,
            dashed: secondaryDashed,
          ),
        LineChartSeries(color: lineColor, values: closes),
      ],
      times: [for (final p in points) p.time],
      referenceValue: reference,
      tickTarget: tickTarget,
      // Label ekstrem digambar di luar garis, jadi perlu ruang lebih.
      insetY: showExtremeLabels ? _extremeLabelInset : lineChartInsetY,
      showYAxis: showYAxis,
      tickIntervals: tickIntervals,
      showScrubLabel: showScrubLabel,
      formatAxis: formatAxis ?? (value) => formatAxisPrice(value, currency),
      formatXLabel:
          formatXLabel ?? (intraday ? (time, _) => _formatClock(time) : null),
      formatScrubLabel: intraday ? (time, _) => _formatClock(time) : null,
      onScrub: (index) {
        onScrubIndex?.call(index);
        onScrub?.call(index == null ? null : points[index]);
      },
      paintUnder: (canvas, g) {
        final linePath = Path()..moveTo(0, g.yOf(closes.first));
        for (var i = 1; i < closes.length; i++) {
          final o = g.offsetOf(i, closes[i]);
          linePath.lineTo(o.dx, o.dy);
        }
        final fillPath = Path.from(linePath)
          ..lineTo(g.stepX * (closes.length - 1), g.size.height)
          ..lineTo(0, g.size.height)
          ..close();
        canvas.drawPath(
          fillPath,
          Paint()
            ..shader = LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                lineColor.withValues(alpha: 0.25),
                lineColor.withValues(alpha: 0),
              ],
            ).createShader(Offset.zero & g.size),
        );
      },
      paintOver: showExtremeLabels
          ? (canvas, g) {
              _drawExtremeLabel(
                canvas,
                g.size,
                g.offsetOf(maxIndex, closesMax),
                format(closesMax),
                lineColor,
                isMax: true,
              );
              _drawExtremeLabel(
                canvas,
                g.size,
                g.offsetOf(minIndex, closesMin),
                format(closesMin),
                lineColor,
                isMax: false,
              );
            }
          : null,
    );
  }
}

String _formatClock(DateTime time) {
  final hour = time.hour.toString().padLeft(2, '0');
  final minute = time.minute.toString().padLeft(2, '0');
  return '$hour.$minute';
}

void _drawExtremeLabel(
  Canvas canvas,
  Size size,
  Offset point,
  String text,
  Color color, {
  required bool isMax,
}) {
  final painter = TextPainter(
    text: TextSpan(
      text: text,
      // TextPainter tidak mewarisi tema, jadi font aplikasi disebut di
      // sini supaya label sama dengan teks lain.
      style: TextStyle(
        color: color,
        fontSize: 11,
        fontFamily: 'Inter',
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
    ),
    textDirection: TextDirection.ltr,
  )..layout();

  final maxDx = (size.width - painter.width).clamp(0.0, size.width);
  final dx = (point.dx - painter.width / 2).clamp(0.0, maxDx);
  final maxDy = (size.height - painter.height).clamp(0.0, size.height);
  final dy = (isMax ? point.dy - painter.height - 4 : point.dy + 4).clamp(
    0.0,
    maxDy,
  );
  painter.paint(canvas, Offset(dx, dy));
}
