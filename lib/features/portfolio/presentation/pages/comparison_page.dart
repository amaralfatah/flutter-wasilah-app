import 'dart:async';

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
import 'package:sararia_portfolio/shared/widgets/app_empty_state.dart';
import 'package:sararia_portfolio/shared/widgets/async_value_view.dart';
import 'package:sararia_portfolio/shared/widgets/period_tabs.dart';

/// Perbandingan return portofolio dengan IHSG, S&P 500, dan Bitcoin.
class ComparisonPage extends ConsumerStatefulWidget {
  const ComparisonPage({super.key});

  @override
  ConsumerState<ComparisonPage> createState() => _ComparisonPageState();
}

class _ComparisonPageState extends ConsumerState<ComparisonPage> {
  CompareRange _range = CompareRange.all;
  final Set<Benchmark> _visible = {...Benchmark.values};
  int? _scrubIndex;

  String _rangeLabel(AppLocalizations l10n, CompareRange r) => switch (r) {
    CompareRange.day => l10n.chartRange1D,
    CompareRange.week => l10n.chartRange1W,
    CompareRange.month => l10n.chartRange1M,
    CompareRange.quarter => l10n.chartRange3M,
    CompareRange.ytd => l10n.chartRangeYTD,
    CompareRange.year => l10n.chartRange1Y,
    CompareRange.all => l10n.chartRangeAll,
  };

  void _showInfo(BuildContext context, {required bool incomplete}) {
    final l10n = context.l10n;
    final style = Theme.of(context).textTheme.bodyMedium;
    unawaited(
      showModalBottomSheet<void>(
        context: context,
        showDragHandle: true,
        builder: (_) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              0,
              AppSpacing.lg,
              AppSpacing.xl,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l10n.comparisonMethodNote, style: style),
                const SizedBox(height: AppSpacing.md),
                Text(l10n.comparisonDividendNote, style: style),
                if (incomplete) ...[
                  const SizedBox(height: AppSpacing.md),
                  Text(l10n.comparisonIncompleteNote, style: style),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final provider = benchmarkChartProvider(_range);
    final data = ref.watch(provider);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.comparisonPageTitle)),
      body: AsyncValueView(
        value: data,
        onRetry: () => ref.invalidate(provider),
        data: (chart) {
          if (chart == null) {
            return AppEmptyState(
              title: l10n.comparisonPageTitle,
              message: l10n.comparisonEmptyMessage,
              icon: Icons.insights_outlined,
            );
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
          return ListView(
            padding: const EdgeInsets.only(
              top: AppSpacing.lg,
              bottom: AppSpacing.xl,
            ),
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                child: Row(
                  children: [
                    Text(
                      l10n.comparisonSectionTitle,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    IconButton(
                      tooltip: l10n.comparisonInfoTooltip,
                      icon: Icon(
                        Icons.info_outline,
                        size: 18,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                      onPressed: () => _showInfo(
                        context,
                        incomplete: chart.rows.any((r) => r.incomplete),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),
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
                      left: AppSpacing.lg,
                      right: AppSpacing.sm,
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
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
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
        },
      ),
    );
  }
}
