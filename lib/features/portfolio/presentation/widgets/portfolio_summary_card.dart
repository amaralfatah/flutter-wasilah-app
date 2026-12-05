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
import 'package:sararia_portfolio/features/portfolio/providers/benchmark_providers.dart';
import 'package:sararia_portfolio/features/portfolio/providers/hide_balance_provider.dart';
import 'package:sararia_portfolio/features/portfolio/providers/overview_providers.dart';
import 'package:sararia_portfolio/l10n/app_localizations.dart';
import 'package:sararia_portfolio/l10n/l10n_extensions.dart';
import 'package:sararia_portfolio/shared/widgets/balance_visibility_tap.dart';
import 'package:sararia_portfolio/shared/widgets/line_chart/line_chart_base.dart';
import 'package:sararia_portfolio/shared/widgets/period_tabs.dart';

/// Bagian atas Beranda ala Stockbit: "Nilai Portofolio" dengan tombol mata,
/// nilai total, perubahan sesuai rentang terpilih, grafik nilai harian yang
/// bisa digeser, dan pemilih rentang.
///
/// 1D memakai [dayChangeProvider] (nilai terkini vs penutupan kemarin).
/// Rentang lain memakai untung/rugi yang sudah disesuaikan arus modal
/// ([portfolioRangeReturnProvider], sama dengan Perbandingan), bukan selisih
/// nilai mentah. Saat grafik digeser, nilai dan perubahan dihitung dari awal
/// rentang sampai tanggal yang disentuh, dan labelnya jadi tanggal itu.
class PortfolioSummaryCard extends ConsumerStatefulWidget {
  const PortfolioSummaryCard({required this.summary, super.key});

  final PortfolioSummary summary;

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
    final rangeReturn = _range == PortfolioChartRange.day
        ? null
        : ref.watch(portfolioRangeReturnProvider(_range)).valueOrNull;
    final total = widget.summary.totalValue;
    final shown = _scrubbed?.close ?? total;
    final change = _changeOf(
      total: total,
      dayChange: dayChange,
      rangeReturn: rangeReturn,
    );
    final changeLabel = _scrubbed != null
        ? _scrubLabel(context, _scrubbed!.time)
        : _periodLabel(l10n, _range);

    return Semantics(
      label: _semanticLabel(l10n, total, change, changeLabel, hide: hide),
      container: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Tombol mata ditumpuk di atas judul, supaya tinggi tombol tidak
          // merenggangkan judul dari nilainya.
          Stack(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.page,
                  AppSpacing.page,
                  AppSpacing.page,
                  0,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(right: AppSpacing.xxxl),
                      child: Text(
                        l10n.homeValueTitle,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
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
                    if (change != null)
                      _ChangeRow(
                        change: change,
                        label: changeLabel,
                        hide: hide,
                      )
                    else if (_scrubbed != null)
                      Text(
                        changeLabel,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                  ],
                ),
              ),
              Positioned(
                // Sejajar dengan tengah baris judul dan tepi kanan halaman.
                top: AppSpacing.page - 11,
                right: AppSpacing.page - 10,
                child: IconButton(
                  visualDensity: VisualDensity.compact,
                  onPressed: () =>
                      ref.read(hideBalanceProvider.notifier).toggle(),
                  tooltip: hide
                      ? l10n.showBalanceTooltip
                      : l10n.hideBalanceTooltip,
                  icon: Icon(
                    hide
                        ? Icons.visibility_off_outlined
                        : Icons.visibility_outlined,
                    size: 20,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          _chartBody(context, chart, hide: hide),
          const SizedBox(height: AppSpacing.sm),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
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
                left: AppSpacing.page,
                right: AppSpacing.page,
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
        height: lineChartPlotHeight + lineChartXLabelsHeight,
        child: Center(child: CircularProgressIndicator()),
      );
    }
    return Semantics(
      label: context.l10n.portfolioChartSemanticLabel,
      child: Padding(
        padding: EdgeInsets.only(
          left: AppSpacing.page,
          right: hide ? AppSpacing.page : AppSpacing.xs,
        ),
        child: PriceLineChart(
          points: points,
          // Seperti Stockbit: tanpa garis acuan, lima label sumbu Y. Tanggal
          // yang digeser sudah tampil di baris perubahan di atas grafik.
          referencePrice: null,
          tickIntervals: 4,
          showScrubLabel: false,
          currency: 'IDR',
          formatValue: formatAxisCompact,
          formatAxis: formatAxisCompact,
          showExtremeLabels: false,
          showYAxis: !hide,
          onScrub: (point) => setState(() => _scrubbed = point),
        ),
      ),
    );
  }

  /// Perubahan yang ditampilkan: sampai hari ini, atau sampai titik yang
  /// sedang digeser. `null` bila belum ada angkanya.
  DayChange? _changeOf({
    required double total,
    required DayChange? dayChange,
    required RangeReturn? rangeReturn,
  }) {
    final scrubbed = _scrubbed;
    if (_range == PortfolioChartRange.day) {
      if (scrubbed == null || dayChange == null) {
        return dayChange;
      }
      // Acuan 1D: nilai penutupan kemarin.
      final reference = total - dayChange.amount;
      return (
        amount: scrubbed.close - reference,
        percent: reference == 0
            ? null
            : (scrubbed.close - reference) / reference * 100,
      );
    }
    if (rangeReturn == null) {
      return null;
    }
    if (scrubbed == null) {
      final amount = rangeReturn.amount;
      return amount == null
          ? null
          : (amount: amount, percent: rangeReturn.percent);
    }
    final point = rangeReturn.at(scrubbed.time);
    final amount = point?.amount;
    return amount == null ? null : (amount: amount, percent: point!.percent);
  }

  String _periodLabel(AppLocalizations l10n, PortfolioChartRange range) =>
      switch (range) {
        PortfolioChartRange.day => l10n.chartPeriodToday,
        PortfolioChartRange.week => l10n.chartPeriodPastWeek,
        PortfolioChartRange.month => l10n.chartPeriodPastMonth,
        PortfolioChartRange.quarter => l10n.chartPeriodPastThreeMonths,
        PortfolioChartRange.ytd => l10n.chartPeriodYearToDate,
        PortfolioChartRange.year => l10n.chartPeriodPastYear,
        PortfolioChartRange.all => l10n.chartPeriodAll,
      };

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
        PortfolioChartRange.day => l10n.chartRange1D,
        PortfolioChartRange.week => l10n.chartRange1W,
        PortfolioChartRange.month => l10n.chartRange1M,
        PortfolioChartRange.quarter => l10n.chartRange3M,
        PortfolioChartRange.ytd => l10n.chartRangeYTD,
        PortfolioChartRange.year => l10n.chartRange1Y,
        PortfolioChartRange.all => l10n.chartRangeAll,
      };

  String _semanticLabel(
    AppLocalizations l10n,
    double total,
    DayChange? change,
    String changeLabel, {
    required bool hide,
  }) {
    final hidden = l10n.hiddenBalanceSemantic;
    final buffer = StringBuffer(
      '${l10n.homeValueTitle} ${hide ? hidden : formatCurrency(total)}.',
    );
    if (change != null) {
      final percent = change.percent;
      buffer.write(
        ' $changeLabel '
        '${hide ? hidden : formatSignedCurrency(change.amount)}'
        '${percent == null ? '' : ' (${formatSignedPercentage(percent)})'}.',
      );
    }
    return buffer.toString();
  }
}

/// "+Rp1.230.000 (+0,99%)  1 bulan terakhir", berwarna sesuai arah.
class _ChangeRow extends StatelessWidget {
  const _ChangeRow({
    required this.change,
    required this.label,
    required this.hide,
  });

  final DayChange change;
  final String label;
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

    // Wrap, bukan Row + ellipsis: angka tidak boleh terpotong. Bila tidak
    // muat satu baris, label periode turun ke baris berikutnya.
    return Wrap(
      spacing: AppSpacing.sm,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text(
          text,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: color,
            fontWeight: FontWeight.w600,
          ),
        ),
        Text(
          label,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}
