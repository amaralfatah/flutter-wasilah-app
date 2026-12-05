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
import 'package:sararia_portfolio/l10n/l10n_extensions.dart';
import 'package:sararia_portfolio/shared/widgets/app_empty_state.dart';
import 'package:sararia_portfolio/shared/widgets/async_value_view.dart';
import 'package:sararia_portfolio/shared/widgets/balance_visibility_tap.dart';
import 'package:sararia_portfolio/shared/widgets/refreshable_page_body.dart';

/// Return per bulan atau per tahun seperti tabel "Total Equity Return"
/// Stockbit: nilai akhir periode dan untung/rugi periode itu (bersih dari
/// setoran dan penarikan), terbaru dulu.
class ReturnsPage extends ConsumerStatefulWidget {
  const ReturnsPage({super.key});

  @override
  ConsumerState<ReturnsPage> createState() => _ReturnsPageState();
}

class _ReturnsPageState extends ConsumerState<ReturnsPage> {
  bool _yearly = false;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final provider = _yearly ? yearlyReturnsProvider : monthlyReturnsProvider;
    final rows = ref.watch(provider);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.returnsPageTitle)),
      body: AsyncValueView(
        value: rows,
        onRetry: () => ref.invalidate(provider),
        data: (data) => RefreshablePageBody(
          onRefresh: () => ref.refresh(provider.future),
          padding: const EdgeInsets.only(
            top: AppSpacing.lg,
            bottom: AppSpacing.xl,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                child: Row(
                  children: [
                    ChoiceChip(
                      visualDensity: VisualDensity.standard,
                      label: Text(l10n.historyMonthlyLabel),
                      selected: !_yearly,
                      onSelected: (_) => setState(() => _yearly = false),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    ChoiceChip(
                      visualDensity: VisualDensity.standard,
                      label: Text(l10n.historyYearlyLabel),
                      selected: _yearly,
                      onSelected: (_) => setState(() => _yearly = true),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              if (data.isEmpty)
                AppEmptyState(
                  title: l10n.commonEmptyHistoryTitle,
                  message: l10n.returnsEmptyMessage,
                  icon: Icons.history_toggle_off_outlined,
                )
              else ...[
                const _ReturnsHeader(),
                const Divider(),
                for (final row in data) _ReturnsRow(row: row, yearly: _yearly),
              ],
            ],
          ),
        ),
      ),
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
        horizontal: AppSpacing.lg,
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
  const _ReturnsRow({required this.row, required this.yearly});

  final PeriodReturnRow row;
  final bool yearly;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final style = Theme.of(context).textTheme.bodyMedium?.copyWith(
      fontSize: 13,
    );
    final hide = ref.watch(hideBalanceProvider);
    final locale = Localizations.localeOf(context);
    final amount = row.amount;
    final percent = row.percent;
    final year = row.period.year;
    final label = yearly
        ? '$year'
        : '${formatMonthName(row.period, locale).substring(0, 3)} '
              '${(year % 100).toString().padLeft(2, '0')}';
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
