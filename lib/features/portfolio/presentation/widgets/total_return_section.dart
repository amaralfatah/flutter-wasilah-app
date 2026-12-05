import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sararia_portfolio/core/theme/app_spacing.dart';
import 'package:sararia_portfolio/core/utils/currency_formatter.dart';
import 'package:sararia_portfolio/core/utils/date_formatter.dart';
import 'package:sararia_portfolio/core/utils/percentage_formatter.dart';
import 'package:sararia_portfolio/core/utils/profit_loss_formatter.dart';
import 'package:sararia_portfolio/features/portfolio/data/portfolio_overview.dart';
import 'package:sararia_portfolio/features/portfolio/providers/hide_balance_provider.dart';
import 'package:sararia_portfolio/features/portfolio/providers/overview_providers.dart';
import 'package:sararia_portfolio/l10n/app_localizations.dart';
import 'package:sararia_portfolio/l10n/l10n_extensions.dart';
import 'package:sararia_portfolio/shared/widgets/async_value_view.dart';
import 'package:sararia_portfolio/shared/widgets/balance_visibility_tap.dart';
import 'package:sararia_portfolio/shared/widgets/section_title.dart';

/// Baris yang tampil sebelum tombol panah diketuk.
const _collapsedRows = 12;

/// Pilihan rentang di kanan chip ("Last 1 Month" Stockbit).
enum ReturnRange {
  month,
  quarter,
  year,
  threeYears,
  all;

  String label(AppLocalizations l10n) => switch (this) {
    month => l10n.chartPeriodPastMonth,
    quarter => l10n.chartPeriodPastThreeMonths,
    year => l10n.chartPeriodPastYear,
    threeYears => l10n.returnRangePastThreeYears,
    all => l10n.chartPeriodAll,
  };

  /// Jumlah bulan ke belakang; `null` untuk semua.
  int? get months => switch (this) {
    month => 1,
    quarter => 3,
    year => 12,
    threeYears => 36,
    all => null,
  };
}

/// Rentang yang ditawarkan per jenis baris; yang pertama jadi pilihan awal.
/// Tabel tahunan selalu menampilkan semuanya.
const Map<ReturnPeriod, List<ReturnRange>> _rangesOf = {
  ReturnPeriod.daily: [
    ReturnRange.month,
    ReturnRange.quarter,
    ReturnRange.year,
  ],
  ReturnPeriod.monthly: [
    ReturnRange.year,
    ReturnRange.threeYears,
    ReturnRange.all,
  ],
  ReturnPeriod.yearly: <ReturnRange>[],
};

/// Baris yang masuk [range] dihitung mundur dari [now].
List<PeriodReturnRow> returnRowsInRange(
  List<PeriodReturnRow> rows,
  ReturnPeriod by,
  ReturnRange? range,
  DateTime now,
) {
  final months = range?.months;
  if (months == null) {
    return rows;
  }
  // Bulanan: "1 tahun" berarti 12 baris termasuk bulan berjalan.
  final start = by == ReturnPeriod.daily
      ? DateTime(now.year, now.month - months, now.day)
      : DateTime(now.year, now.month - months + 1);
  return rows.where((row) => !row.period.isBefore(start)).toList();
}

/// "Total Equity Return" Stockbit: chip Harian/Bulanan/Tahunan, pilihan
/// rentang, lalu nilai akhir tiap periode dan untung/ruginya (bersih dari
/// setoran dan penarikan), terbaru dulu.
class TotalReturnSection extends ConsumerStatefulWidget {
  const TotalReturnSection({super.key});

  @override
  ConsumerState<TotalReturnSection> createState() => _TotalReturnSectionState();
}

class _TotalReturnSectionState extends ConsumerState<TotalReturnSection> {
  ReturnPeriod _by = ReturnPeriod.daily;
  final Map<ReturnPeriod, ReturnRange> _range = {};
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final provider = returnsProvider(_by);
    final value = ref.watch(provider);
    final ranges = _rangesOf[_by]!;
    final range = ranges.isEmpty ? null : _range[_by] ?? ranges.first;

    Widget chip(ReturnPeriod by, String label) => ChoiceChip(
      label: Text(label),
      selected: _by == by,
      onSelected: (_) => setState(() {
        _by = by;
        _expanded = false;
      }),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionTitle(
          title: l10n.totalReturnTitle,
          infoTooltip: l10n.comparisonInfoTooltip,
          notes: [l10n.totalReturnInfoNote],
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
          // Wrap: di layar sempit pilihan rentang turun ke baris sendiri.
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Wrap(
                spacing: AppSpacing.sm,
                children: [
                  chip(ReturnPeriod.daily, l10n.historyDailyLabel),
                  chip(ReturnPeriod.monthly, l10n.historyMonthlyLabel),
                  chip(ReturnPeriod.yearly, l10n.historyYearlyLabel),
                ],
              ),
              if (range != null)
                PopupMenuButton<ReturnRange>(
                  initialValue: range,
                  onSelected: (picked) => setState(() {
                    _range[_by] = picked;
                    _expanded = false;
                  }),
                  itemBuilder: (_) => [
                    for (final option in ranges)
                      PopupMenuItem(
                        value: option,
                        child: Text(option.label(l10n)),
                      ),
                  ],
                  child: SizedBox(
                    height: kMinInteractiveDimension,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          range.label(l10n),
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.primary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Icon(
                          Icons.keyboard_arrow_down,
                          color: theme.colorScheme.primary,
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
        AsyncValueView(
          value: value,
          onRetry: () => ref.invalidate(provider),
          data: (data) {
            final rows = returnRowsInRange(
              data,
              _by,
              range,
              ref.watch(nowProvider),
            );
            if (rows.isEmpty) {
              return Padding(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Text(
                  l10n.returnsEmptyMessage,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              );
            }
            final collapsible = rows.length > _collapsedRows;
            final shown = collapsible && !_expanded
                ? rows.take(_collapsedRows)
                : rows;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const _ReturnsHeader(),
                const Divider(),
                for (final row in shown) _ReturnsRow(row: row, by: _by),
                if (collapsible)
                  IconButton(
                    visualDensity: VisualDensity.standard,
                    tooltip: _expanded
                        ? l10n.returnShowLessTooltip
                        : l10n.returnShowAllTooltip,
                    color: theme.colorScheme.primary,
                    icon: Icon(
                      _expanded
                          ? Icons.keyboard_arrow_up
                          : Icons.keyboard_arrow_down,
                    ),
                    onPressed: () => setState(() => _expanded = !_expanded),
                  ),
              ],
            );
          },
        ),
        const SizedBox(height: AppSpacing.sm),
      ],
    );
  }
}

class _ReturnsLine extends StatelessWidget {
  const _ReturnsLine({
    required this.period,
    required this.value,
    required this.profitLoss,
  });

  final Widget period;
  final Widget value;
  final Widget profitLoss;

  @override
  Widget build(BuildContext context) {
    Widget number(Widget child) => FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerRight,
      child: child,
    );

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.page,
        vertical: AppSpacing.md,
      ),
      child: Row(
        children: [
          Expanded(flex: 4, child: period),
          Expanded(flex: 5, child: number(value)),
          const SizedBox(width: AppSpacing.sm),
          Expanded(flex: 8, child: number(profitLoss)),
        ],
      ),
    );
  }
}

class _ReturnsHeader extends StatelessWidget {
  const _ReturnsHeader();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final style = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    return ExcludeSemantics(
      child: _ReturnsLine(
        period: Text(l10n.txTableDateHeader, style: style),
        value: Text(l10n.assetTableValueHeader, style: style),
        profitLoss: Text(l10n.assetTableProfitLossHeader, style: style),
      ),
    );
  }
}

class _ReturnsRow extends ConsumerWidget {
  const _ReturnsRow({required this.row, required this.by});

  final PeriodReturnRow row;
  final ReturnPeriod by;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final style = Theme.of(context).textTheme.bodyMedium;
    final hide = ref.watch(hideBalanceProvider);
    final locale = Localizations.localeOf(context);
    final amount = row.amount;
    final percent = row.percent;
    final year = row.period.year;
    final month = formatMonthName(row.period, locale).substring(0, 3);
    final shortYear = (year % 100).toString().padLeft(2, '0');
    final label = switch (by) {
      ReturnPeriod.daily => '${row.period.day} $month $shortYear',
      ReturnPeriod.monthly => '$month $shortYear',
      ReturnPeriod.yearly => '$year',
    };
    var profitLoss = '-';
    if (amount != null) {
      profitLoss = hide ? maskedBalance : formatSignedNumber(amount);
      if (percent != null) {
        profitLoss = '$profitLoss (${formatSignedPercentage(percent)})';
      }
    }

    return MergeSemantics(
      child: _ReturnsLine(
        period: Text(label, style: style),
        value: BalanceVisibilityTap(
          child: Text(
            hide ? maskedBalance : formatNumber(row.value),
            style: style,
          ),
        ),
        profitLoss: BalanceVisibilityTap(
          child: Text(
            profitLoss,
            style: style?.copyWith(
              color: amount == null ? null : profitLossColorOf(context, amount),
            ),
          ),
        ),
      ),
    );
  }
}
