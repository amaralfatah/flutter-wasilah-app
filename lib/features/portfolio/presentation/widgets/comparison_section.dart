import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sararia_portfolio/core/theme/app_colors.dart';
import 'package:sararia_portfolio/core/theme/app_spacing.dart';
import 'package:sararia_portfolio/core/utils/percentage_formatter.dart';
import 'package:sararia_portfolio/features/portfolio/presentation/utils/comparison_l10n.dart';
import 'package:sararia_portfolio/features/portfolio/presentation/widgets/comparison_chart.dart';
import 'package:sararia_portfolio/features/portfolio/presentation/widgets/comparison_legend_box.dart';
import 'package:sararia_portfolio/features/portfolio/providers/benchmark_providers.dart';
import 'package:sararia_portfolio/l10n/app_localizations.dart';
import 'package:sararia_portfolio/l10n/l10n_extensions.dart';
import 'package:sararia_portfolio/shared/widgets/app_section_band.dart';
import 'package:sararia_portfolio/shared/widgets/period_tabs.dart';
import 'package:sararia_portfolio/shared/widgets/section_title.dart';

/// "Cumulative Portfolio Return" Stockbit: kotak legenda (ketuk untuk
/// menyalakan/mematikan garis), grafik return portofolio dibanding IHSG,
/// S&P 500, dan Bitcoin, lalu pemilih periode. Diawali pita pemisah; tidak
/// tampil sama sekali sebelum ada pembelian.
class ComparisonSection extends ConsumerStatefulWidget {
  const ComparisonSection({super.key});

  @override
  ConsumerState<ComparisonSection> createState() => _ComparisonSectionState();
}

class _ComparisonSectionState extends ConsumerState<ComparisonSection> {
  CompareRange _range = CompareRange.day;
  final Set<Benchmark> _visible = {...Benchmark.values};
  int? _scrubIndex;

  /// Data terakhir yang tampil, supaya tinggi bagian ini tidak melompat
  /// selagi rentang lain dimuat.
  BenchmarkChartData? _last;

  String _rangeLabel(AppLocalizations l10n, CompareRange r) => switch (r) {
    CompareRange.day => l10n.chartRange1D,
    CompareRange.week => l10n.chartRange1W,
    CompareRange.month => l10n.chartRange1M,
    CompareRange.quarter => l10n.chartRange3M,
    CompareRange.ytd => l10n.chartRangeYTD,
    CompareRange.year => l10n.chartRange1Y,
    CompareRange.all => l10n.chartRangeAll,
  };

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final value = ref.watch(benchmarkChartProvider(_range));
    if (value.hasValue) {
      _last = value.value;
    }
    final chart = _last;
    if (chart == null) {
      return const SizedBox.shrink();
    }

    final lines = [
      ChartLine(
        key: 'portfolio',
        color: theme.colorScheme.primary,
        values: chart.portfolio,
      ),
      for (final b in Benchmark.values)
        if (_visible.contains(b))
          ChartLine(
            key: b,
            color: AppColors.benchmarkColorOf(context, b.index),
            values: chart.benchmarks[b]!,
          ),
    ];
    String percentText(double? p) =>
        p == null ? l10n.comparisonNoData : formatSignedPercentage(p);
    final summary = chart.rows
        .map(
          (r) =>
              '${comparisonLabelOf(l10n, r.benchmark)} '
              '${percentText(r.percent)}',
        )
        .join(', ');
    final rangeText = _rangeLabel(l10n, _range);
    final rowOf = {for (final r in chart.rows) r.benchmark: r};
    final scrub = _scrubIndex;
    var portfolioPercent = rowOf[null]?.percent;
    double? benchmarkPercent(Benchmark b) {
      if (scrub == null) {
        return rowOf[b]?.percent;
      }
      final values = chart.benchmarks[b]!;
      return scrub < values.length ? values[scrub] : null;
    }

    if (scrub != null) {
      portfolioPercent = scrub < chart.portfolio.length
          ? chart.portfolio[scrub]
          : null;
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const AppSectionBand(),
        SectionTitle(
          title: l10n.comparisonSectionTitle,
          infoTooltip: l10n.comparisonInfoTooltip,
          notes: [
            l10n.comparisonMethodNote,
            l10n.comparisonDividendNote,
            if (chart.rows.any((r) => r.incomplete))
              l10n.comparisonIncompleteNote,
          ],
        ),
        ComparisonLegendGrid(
          children: [
            ComparisonLegendBox(
              color: theme.colorScheme.primary,
              label: comparisonLabelOf(l10n, null),
              percent: portfolioPercent,
            ),
            for (final b in Benchmark.values)
              ComparisonLegendBox(
                color: AppColors.benchmarkColorOf(context, b.index),
                label: comparisonLabelOf(l10n, b),
                percent: benchmarkPercent(b),
                visible: _visible.contains(b),
                toggleable: true,
                onTap: () => setState(() {
                  if (!_visible.remove(b)) {
                    _visible.add(b);
                  }
                }),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.lg),
        Semantics(
          label:
              '${l10n.comparisonChartSemanticLabel}. '
              '${l10n.comparisonSummarySemantic(rangeText, summary)}',
          child: ExcludeSemantics(
            child: Padding(
              padding: const EdgeInsets.only(
                left: AppSpacing.page,
                right: AppSpacing.xs,
              ),
              child: ComparisonChart(
                lines: lines,
                days: chart.days,
                emptyLabel: l10n.comparisonChartEmpty,
                onScrub: (i) => setState(() => _scrubIndex = i),
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
          child: PeriodTabs<CompareRange>(
            options: CompareRange.values,
            selected: _range,
            labelOf: (r) => _rangeLabel(l10n, r),
            onSelected: (r) => setState(() {
              _range = r;
              _scrubIndex = null;
            }),
          ),
        ),
      ],
    );
  }
}
