import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sararia_portfolio/core/theme/app_spacing.dart';
import 'package:sararia_portfolio/core/utils/currency_formatter.dart';
import 'package:sararia_portfolio/core/utils/date_formatter.dart';
import 'package:sararia_portfolio/core/utils/percentage_formatter.dart';
import 'package:sararia_portfolio/core/utils/profit_loss_formatter.dart';
import 'package:sararia_portfolio/features/market/data/models/price_series.dart';
import 'package:sararia_portfolio/features/market/presentation/widgets/price_line_chart.dart';
import 'package:sararia_portfolio/features/portfolio/data/models/portfolio_summary.dart';
import 'package:sararia_portfolio/features/portfolio/data/portfolio_overview.dart';
import 'package:sararia_portfolio/features/portfolio/providers/hide_balance_provider.dart';
import 'package:sararia_portfolio/features/portfolio/providers/overview_providers.dart';
import 'package:sararia_portfolio/l10n/app_localizations.dart';
import 'package:sararia_portfolio/l10n/l10n_extensions.dart';
import 'package:sararia_portfolio/shared/widgets/balance_visibility_tap.dart';
import 'package:sararia_portfolio/shared/widgets/period_tabs.dart';

/// Bagian atas Beranda ala Stockbit: "Nilai Portofolio" dengan tombol mata,
/// nilai total, perubahan 24 jam, grafik nilai harian yang bisa digeser,
/// pemilih rentang, dan baris menuju return bulanan & tahunan.
///
/// Angka 24 jam tidak ikut berubah saat rentang grafik diganti. Saat grafik
/// digeser, nilai di atas menunjukkan nilai pada tanggal yang disentuh.
class PortfolioSummaryCard extends ConsumerStatefulWidget {
  const PortfolioSummaryCard({
    required this.summary,
    super.key,
    this.onOpenReturns,
  });

  final PortfolioSummary summary;
  final VoidCallback? onOpenReturns;

  @override
  ConsumerState<PortfolioSummaryCard> createState() =>
      _PortfolioSummaryCardState();
}

class _PortfolioSummaryCardState extends ConsumerState<PortfolioSummaryCard> {
  PortfolioChartRange _range = PortfolioChartRange.month;
  PricePoint? _scrubbed;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final hide = ref.watch(hideBalanceProvider);
    final dayChange = ref.watch(dayChangeProvider);
    final chart = ref.watch(portfolioChartProvider(_range));
    final total = widget.summary.totalValue;
    final shown = _scrubbed?.close ?? total;

    return Semantics(
      label: _semanticLabel(l10n, total, dayChange, hide: hide),
      container: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        l10n.homeValueTitle,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () =>
                          ref.read(hideBalanceProvider.notifier).toggle(),
                      tooltip: hide
                          ? l10n.showBalanceTooltip
                          : l10n.hideBalanceTooltip,
                      visualDensity: VisualDensity.compact,
                      icon: Icon(
                        hide
                            ? Icons.visibility_off_outlined
                            : Icons.visibility_outlined,
                        size: 20,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
                BalanceVisibilityTap(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      hide ? maskedBalance : formatCurrency(shown),
                      style: theme.textTheme.headlineMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                if (_scrubbed != null)
                  Text(
                    _scrubLabel(context, _scrubbed!.time),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  )
                else if (dayChange != null)
                  _DayChangeRow(change: dayChange, hide: hide),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          _chartBody(context, chart, hide: hide),
          const SizedBox(height: AppSpacing.xs),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            child: PeriodTabs<PortfolioChartRange>(
              options: PortfolioChartRange.values,
              selected: _range,
              labelOf: (range) => _rangeLabel(l10n, range),
              onSelected: (range) => setState(() {
                _range = range;
                _scrubbed = null;
              }),
            ),
          ),
          if (chart.valueOrNull?.incomplete ?? false)
            Padding(
              padding: const EdgeInsets.only(
                left: AppSpacing.xl,
                right: AppSpacing.xl,
                top: AppSpacing.xs,
              ),
              child: Text(
                l10n.chartIncompleteCaption,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          const SizedBox(height: AppSpacing.sm),
          const Divider(),
          if (widget.onOpenReturns != null)
            InkWell(
              onTap: widget.onOpenReturns,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.xl,
                  vertical: AppSpacing.md,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        l10n.returnsRowTitle,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                    Icon(
                      Icons.chevron_right,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _chartBody(
    BuildContext context,
    AsyncValue<PortfolioChartData> chart, {
    required bool hide,
  }) {
    final points = chart.valueOrNull?.points ?? const <PricePoint>[];
    if (chart.isLoading && points.isEmpty) {
      return const SizedBox(
        height: 200,
        child: Center(child: CircularProgressIndicator()),
      );
    }
    return Semantics(
      label: context.l10n.portfolioChartSemanticLabel,
      child: Padding(
        padding: EdgeInsets.only(
          left: AppSpacing.xl,
          right: hide ? AppSpacing.xl : AppSpacing.sm,
        ),
        child: PriceLineChart(
          points: points,
          referencePrice: points.isEmpty ? null : points.first.close,
          currency: 'IDR',
          tickTarget: 4,
          formatValue: formatAxisCompact,
          formatAxis: formatAxisCompact,
          showExtremeLabels: false,
          showYAxis: !hide,
          onScrub: (point) => setState(() => _scrubbed = point),
        ),
      ),
    );
  }

  String _scrubLabel(BuildContext context, DateTime time) {
    final locale = Localizations.localeOf(context);
    if (_range == PortfolioChartRange.day) {
      final hour = time.hour.toString().padLeft(2, '0');
      final minute = time.minute.toString().padLeft(2, '0');
      return '${formatShortDate(time, locale)}, $hour.$minute';
    }
    return formatShortDate(time, locale);
  }

  String _rangeLabel(AppLocalizations l10n, PortfolioChartRange range) =>
      switch (range) {
        PortfolioChartRange.day => l10n.portfolioRange24H,
        PortfolioChartRange.week => l10n.portfolioRange7D,
        PortfolioChartRange.month => l10n.portfolioRange30D,
        PortfolioChartRange.quarter => l10n.portfolioRange90D,
        PortfolioChartRange.year => l10n.portfolioRange1Y,
        PortfolioChartRange.all => l10n.portfolioRangeAll,
      };

  String _semanticLabel(
    AppLocalizations l10n,
    double total,
    DayChange? dayChange, {
    required bool hide,
  }) {
    final hidden = l10n.hiddenBalanceSemantic;
    final buffer = StringBuffer(
      '${l10n.homeValueTitle} ${hide ? hidden : formatCurrency(total)}.',
    );
    if (dayChange != null) {
      final percent = dayChange.percent;
      buffer.write(
        ' ${l10n.dayChangeLabel} '
        '${hide ? hidden : formatSignedCurrency(dayChange.amount)}'
        '${percent == null ? '' : ' (${formatSignedPercentage(percent)})'}.',
      );
    }
    return buffer.toString();
  }
}

/// "+Rp1.230.000 (+0,99%)  24 jam", berwarna sesuai arah.
class _DayChangeRow extends StatelessWidget {
  const _DayChangeRow({required this.change, required this.hide});

  final DayChange change;
  final bool hide;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = profitLossColorOf(context, change.amount);
    final percent = change.percent;
    final amountText = hide
        ? maskedBalance
        : formatSignedCurrency(change.amount);
    final text = percent == null
        ? amountText
        : '$amountText (${formatSignedPercentage(percent)})';

    return Row(
      children: [
        Flexible(
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: color,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Text(
          context.l10n.dayChangeLabel,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}
