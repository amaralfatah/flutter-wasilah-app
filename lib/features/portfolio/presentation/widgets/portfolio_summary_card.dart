import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sararia_portfolio/core/theme/app_spacing.dart';
import 'package:sararia_portfolio/core/utils/currency_formatter.dart';
import 'package:sararia_portfolio/core/utils/percentage_formatter.dart';
import 'package:sararia_portfolio/core/utils/profit_loss_formatter.dart';
import 'package:sararia_portfolio/features/portfolio/data/models/asset.dart';
import 'package:sararia_portfolio/features/portfolio/data/models/portfolio_return.dart';
import 'package:sararia_portfolio/features/portfolio/data/models/portfolio_summary.dart';
import 'package:sararia_portfolio/features/portfolio/providers/hide_balance_provider.dart';
import 'package:sararia_portfolio/l10n/app_localizations.dart';
import 'package:sararia_portfolio/l10n/l10n_extensions.dart';
import 'package:sararia_portfolio/shared/widgets/app_card.dart';
import 'package:sararia_portfolio/shared/widgets/balance_visibility_tap.dart';
import 'package:sararia_portfolio/shared/widgets/summary_metric.dart';

/// Ringkasan portofolio ala kartu akun Stockbit: grid 3x2 dengan kas di kiri
/// atas (padanan Trading Balance) dan total nilai di kanan bawah (padanan
/// Total Equity), ditutup baris pintasan ke histori. Beda dengan Stockbit,
/// modal dan return ikut menghitung kas karena kas di sini dana serok yang
/// jadi bagian strategi, bukan saldo menganggur.
class PortfolioSummaryCard extends ConsumerWidget {
  const PortfolioSummaryCard({
    required this.summary,
    super.key,
    this.onViewHistory,
  });

  final PortfolioSummary summary;
  final VoidCallback? onViewHistory;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final hide = ref.watch(hideBalanceProvider);
    final activeAssets = activePositionsOf(summary.positions);
    final cash = activeAssets
        .where((asset) => asset.category == AssetCategory.cash)
        .fold<double>(0, (sum, asset) => sum + asset.currentValue);
    final profitLoss = totalPortfolioReturn(activeAssets);
    // Modal yang ditampilkan di kartu ringkasan sengaja beda dari modal yang
    // dipakai hitung return (profitLoss.cost): di sini kas dikeluarkan
    // supaya angka "Modal" merepresentasikan aset investasi murni.
    final capital = investedCapitalOf(activeAssets);

    return AppCard(
      padding: EdgeInsets.zero,
      child: Semantics(
        label: _semanticLabel(context, l10n, cash, profitLoss, hide: hide),
        excludeSemantics: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.lg,
                vertical: AppSpacing.xl,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: BalanceVisibilityTap(
                          child: SummaryMetric(
                            label: l10n.dashboardCashLabel,
                            value: hide ? maskedBalance : formatNumber(cash),
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: capital == null
                            ? SummaryMetric(
                                label: l10n.dashboardCapitalLabel,
                                alignment: MetricAlignment.center,
                                value: '-',
                              )
                            : BalanceVisibilityTap(
                                child: SummaryMetric(
                                  label: l10n.dashboardCapitalLabel,
                                  alignment: MetricAlignment.center,
                                  value: hide
                                      ? maskedBalance
                                      : formatNumber(capital),
                                ),
                              ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: SummaryMetric(
                          label: l10n.dashboardAssetCountLabel,
                          alignment: MetricAlignment.end,
                          value: '${activeAssets.length}',
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Row(
                    children: [
                      Expanded(
                        child: profitLoss == null
                            ? SummaryMetric(
                                label: l10n.dashboardProfitLossLabel,
                                value: '-',
                              )
                            : BalanceVisibilityTap(
                                child: SummaryMetric(
                                  label: l10n.dashboardProfitLossLabel,
                                  value: hide
                                      ? maskedBalance
                                      : formatSignedNumber(profitLoss.amount),
                                  valueColor: profitLossColorOf(
                                    context,
                                    profitLoss.amount,
                                  ),
                                ),
                              ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: SummaryMetric(
                          label: l10n.commonReturnLabel,
                          alignment: MetricAlignment.center,
                          value: profitLoss?.percentage == null
                              ? '-'
                              : formatSignedPercentage(
                                  profitLoss!.percentage!,
                                ),
                          valueColor: profitLoss == null
                              ? null
                              : profitLossColorOf(context, profitLoss.amount),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: BalanceVisibilityTap(
                          child: SummaryMetric(
                            label: l10n.dashboardPortfolioValueLabel,
                            alignment: MetricAlignment.end,
                            value: hide
                                ? maskedBalance
                                : formatNumber(summary.totalValue),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            if (onViewHistory != null) ...[
              const Divider(),
              InkWell(
                onTap: onViewHistory,
                child: Padding(
                  // Diukur dari "View Performance" Stockbit: ikon lebih
                  // dekat ke tepi kiri, chevron lebih dekat ke tepi kanan,
                  // dan baris lebih pendek dari metrik di atasnya.
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.md,
                    10,
                    AppSpacing.sm,
                    10,
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.trending_up,
                        size: 20,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Text(
                          l10n.dashboardViewHistoryLabel,
                          style: Theme.of(context).textTheme.bodyMedium
                              ?.copyWith(
                                color: Theme.of(
                                  context,
                                ).colorScheme.onSurfaceVariant,
                              ),
                        ),
                      ),
                      Icon(
                        Icons.chevron_right,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  String _semanticLabel(
    BuildContext context,
    AppLocalizations l10n,
    double cash,
    PortfolioReturn? profitLoss, {
    required bool hide,
  }) {
    final hiddenWord = l10n.hiddenBalanceSemantic;
    final buffer = StringBuffer(
      '${l10n.dashboardTotalPortfolioSemantic(
        hide ? hiddenWord : formatCurrency(summary.totalValue),
        hide ? hiddenWord : formatCurrency(cash),
      )}.',
    );
    if (profitLoss != null) {
      final percentage = profitLoss.percentage;
      final suffix = percentage == null
          ? ''
          : ' (${formatSignedPercentage(percentage)})';
      final amountText = hide
          ? hiddenWord
          : formatCurrency(profitLoss.amount.abs());
      buffer.write(
        ' ${l10n.dashboardProfitLossSemantic(
          hide ? hiddenWord : formatCurrency(profitLoss.cost),
          profitLossLabel(context, profitLoss.amount),
          '$amountText$suffix',
        )}.',
      );
    }
    return buffer.toString();
  }
}
