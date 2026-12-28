import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:sararia_portfolio/core/utils/date_formatter.dart';
import 'package:sararia_portfolio/shared/widgets/line_chart/line_chart_base.dart';

/// Satu garis pada [ComparisonChart]; [values] searah dengan sumbu hari,
/// `null` memutus garis.
class ChartLine {
  const ChartLine({
    required this.key,
    required this.color,
    required this.values,
  });

  final Object key;
  final Color color;
  final List<double?> values;
}

/// Grafik garis return (persen) dengan banyak garis dan satu skala sumbu Y,
/// di atas [LineChartBase] dengan garis acuan di 0%.
///
/// Tekan lama atau geser horizontal untuk memilih satu hari; indeksnya
/// dilaporkan lewat [onScrub] (`null` saat jari dilepas).
class ComparisonChart extends StatelessWidget {
  const ComparisonChart({
    required this.lines,
    required this.emptyLabel,
    super.key,
    this.days = const [],
    this.onScrub,
  });

  final List<ChartLine> lines;

  /// Tanggal tiap titik; dipakai untuk label sumbu X (lima).
  final List<DateTime> days;
  final String emptyLabel;
  final ValueChanged<int?>? onScrub;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final hasData = lines.any((l) => l.values.whereType<double>().isNotEmpty);
    final count = lines.fold<int>(
      0,
      (m, l) => l.values.length > m ? l.values.length : m,
    );
    if (!hasData || count < 2) {
      return SizedBox(
        height: comparisonChartHeight,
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
    // Seri 1D (24 jam): sumbu memakai jam, label geser tanggal + jam.
    final intraday =
        days.length >= 2 &&
        days.last.difference(days.first) < const Duration(days: 2);
    return LineChartBase(
      formatXLabel: intraday ? (time, _) => _clock(time) : null,
      formatScrubLabel: intraday
          ? (time, locale) => '${formatDayMonth(time, locale)}, ${_clock(time)}'
          : null,
      series: [
        for (final l in lines)
          LineChartSeries(color: l.color, values: l.values),
      ],
      times: days,
      referenceValue: 0,
      plotHeight: _plotHeight,
      formatAxis: formatAxisPercent,
      onScrub: onScrub,
    );
  }
}

/// Grafik "Cumulative Portfolio Return" Stockbit lebih tinggi dari grafik
/// nilai: sekitar 156 dp antara tick teratas dan terbawah.
const double _plotHeight = 172;

/// Tinggi seluruh [ComparisonChart], juga untuk tempat grafik saat dimuat.
const double comparisonChartHeight =
    lineChartHeight - lineChartPlotHeight + _plotHeight;

/// Label sumbu Y persen tanpa tanda `+`, mis. `0%`, `2,5%`, `-10%`.
String formatAxisPercent(double value) {
  final v = value.abs() < 1e-9 ? 0.0 : value;
  return '${NumberFormat('#,##0.##', 'id_ID').format(v)}%';
}

String _clock(DateTime time) =>
    '${time.hour.toString().padLeft(2, '0')}.'
    '${time.minute.toString().padLeft(2, '0')}';
