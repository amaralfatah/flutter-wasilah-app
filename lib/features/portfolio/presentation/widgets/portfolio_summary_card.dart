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
import 'package:sararia_portfolio/shared/widgets/balance_text.dart';
import 'package:sararia_portfolio/shared/widgets/balance_visibility_tap.dart';
import 'package:sararia_portfolio/shared/widgets/line_chart/line_chart_base.dart';
import 'package:sararia_portfolio/shared/widgets/period_tabs.dart';

/// Bagian atas Beranda ala Stockbit: "Nilai Portofolio" dengan tombol mata,
/// nilai total, perubahan sesuai rentang terpilih, grafik nilai harian yang
/// bisa digeser, dan pemilih rentang.
///
/// 1D adalah 24 jam terakhir: perubahannya dihitung dari titik pertama
/// grafik (nilai 24 jam lalu), jadi angka dan garis selalu searah. Rentang
/// lain memakai untung/rugi yang sudah disesuaikan arus modal
/// ([portfolioRangeReturnProvider]) dengan persen terhadap modal, bukan
/// selisih nilai mentah. Saat grafik digeser, nilai dan perubahan dihitung dari awal
/// rentang sampai tanggal yang disentuh, dan labelnya jadi tanggal itu.
class PortfolioSummaryCard extends ConsumerStatefulWidget {
  const PortfolioSummaryCard({required this.summary, super.key});

  final PortfolioSummary summary;

  @override
  ConsumerState<PortfolioSummaryCard> createState() =>
      _PortfolioSummaryCardState();
}

typedef _Change = ({double amount, double? percent});

class _PortfolioSummaryCardState extends ConsumerState<PortfolioSummaryCard> {
  PortfolioChartRange get _range => ref.watch(homeChartRangeProvider);
  PricePoint? _scrubbed;

  @override
  Widget build(BuildContext context) {
    ref.listen(
      homeChartRangeProvider,
      (_, _) => setState(() => _scrubbed = null),
    );
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final hide = ref.watch(hideBalanceProvider);
    final chart = ref.watch(portfolioChartProvider(_range));
    final costs = ref.watch(portfolioCostLineProvider(_range)).valueOrNull;
    final rangeReturn = _range == PortfolioChartRange.day
        ? null
        : ref.watch(portfolioRangeReturnProvider(_range)).valueOrNull;
    final total = widget.summary.totalValue;
    final shown = _scrubbed?.close ?? total;
    final change = _changeOf(
      total: total,
      points: chart.valueOrNull?.points,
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
                Text(
                  l10n.homeValueTitle,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 6),
                BalanceVisibilityTap(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: BalanceText(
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
                  )
                else
                  // Barisnya tetap ada (setinggi _ChangeRow) selagi rentang
                  // dimuat, supaya isi di bawahnya tidak bergeser.
                  Text(
                    changeLabel,
                    strutStyle: StrutStyle.fromTextStyle(
                      theme.textTheme.bodyMedium!,
                    ),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          _chartBody(
            context,
            chart,
            costs: costs,
            positive: _rangePositive(rangeReturn),
          ),
          const SizedBox(height: AppSpacing.sm),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
            child: PeriodTabs<PortfolioChartRange>(
              options: PortfolioChartRange.values,
              selected: _range,
              labelOf: (range) => _rangeLabel(l10n, range),
              onSelected: (range) =>
                  ref.read(homeChartRangeProvider.notifier).state = range,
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
    required List<double?>? costs,
    required bool? positive,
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
        padding: const EdgeInsets.only(
          left: AppSpacing.page,
          right: AppSpacing.xs,
        ),
        child: PriceLineChart(
          points: points,
          // Tanpa garis putus-putus nilai awal: garis modal + kas sudah jadi
          // pembanding.
          referencePrice: null,
          formatXLabel: _range == PortfolioChartRange.ytd
              ? _ytdAxisLabel
              : null,
          tickIntervals: 4,
          // Tanggal yang digeser sudah tampil di baris perubahan di atas
          // grafik.
          showScrubLabel: false,
          currency: 'IDR',
          formatValue: formatAxisCompact,
          formatAxis: formatAxisCompact,
          showExtremeLabels: false,
          // Modal + kas: jarak garis nilai ke garis ini = untung/rugi.
          secondaryValues: _costsFit(chart, costs) ? costs : null,
          secondaryColor: _costColor(Theme.of(context)),
          // Putus-putus, supaya tak terbaca sebagai garis dasar sumbu.
          secondaryDashed: true,
          positive: positive,
          onScrub: (point) => setState(() => _scrubbed = point),
        ),
      ),
    );
  }

  /// Warna garis mengikuti perubahan rentang di atas grafik (untung/rugi
  /// yang sudah disesuaikan arus modal), bukan titik awal vs akhir, supaya
  /// rentang yang untung tidak tampil merah. Tetap saat grafik digeser.
  bool? _rangePositive(RangeReturn? rangeReturn) {
    if (_range == PortfolioChartRange.day) {
      return null;
    }
    final amount = rangeReturn?.amount;
    return amount == null ? null : amount >= 0;
  }

  /// Garis modal dipakai hanya bila searah dengan titik grafik yang tampil
  /// (saat ganti rentang, keduanya bisa sesaat berasal dari rentang beda)
  /// dan memuat minimal dua titik.
  static bool _costsFit(
    AsyncValue<PortfolioChartData> chart,
    List<double?>? costs,
  ) =>
      costs != null &&
      costs.length == (chart.valueOrNull?.points.length ?? -1) &&
      costs.nonNulls.length >= 2;

  /// Abu-abu, sama dengan garis putus-putus nilai awal di grafik lain.
  static Color _costColor(ThemeData theme) =>
      theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.5);

  /// YTD mulai dari penutupan 31 Desember tahun lalu sebagai acuan, tapi
  /// sumbunya ditulis "1 Jan" supaya terbaca sebagai awal tahun ini.
  static String _ytdAxisLabel(DateTime time, Locale locale) {
    final label =
        time.month == 12 && time.day == 31 && time.year < DateTime.now().year
        ? DateTime(time.year + 1)
        : time;
    return formatDayMonth(label, locale);
  }

  /// Perubahan yang ditampilkan: sampai hari ini, atau sampai titik yang
  /// sedang digeser. `null` bila belum ada angkanya.
  _Change? _changeOf({
    required double total,
    required List<PricePoint>? points,
    required RangeReturn? rangeReturn,
  }) {
    final scrubbed = _scrubbed;
    if (_range == PortfolioChartRange.day) {
      if (points == null || points.isEmpty) {
        return null;
      }
      // Acuan 1D: nilai 24 jam lalu, titik pertama grafik.
      final reference = points.first.close;
      final amount = (scrubbed?.close ?? total) - reference;
      return (
        amount: amount,
        percent: reference == 0 ? null : amount / reference * 100,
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
        PortfolioChartRange.day => l10n.chartPeriodPast24Hours,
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
    _Change? change,
    String changeLabel, {
    required bool hide,
  }) {
    final buffer = StringBuffer(
      '${l10n.homeValueTitle} '
      '${hide ? l10n.hiddenBalanceSemantic : formatCurrency(total)}.',
    );
    if (change != null) {
      final percent = change.percent;
      buffer.write(
        ' $changeLabel '
        '${formatSignedCurrency(change.amount)}'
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
  });

  final _Change change;
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = profitLossColorOf(context, change.amount);
    final percent = change.percent;
    final amountText = formatSignedCurrency(change.amount);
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
