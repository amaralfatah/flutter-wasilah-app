import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:sararia_portfolio/core/router/route_names.dart';
import 'package:sararia_portfolio/core/theme/app_spacing.dart';
import 'package:sararia_portfolio/features/market/providers/market_providers.dart';
import 'package:sararia_portfolio/features/portfolio/presentation/widgets/asset_list_item.dart';
import 'package:sararia_portfolio/features/portfolio/presentation/widgets/comparison_card.dart';
import 'package:sararia_portfolio/features/portfolio/presentation/widgets/market_price_progress_bar.dart';
import 'package:sararia_portfolio/features/portfolio/presentation/widgets/portfolio_summary_card.dart';
import 'package:sararia_portfolio/features/portfolio/presentation/widgets/total_pnl_metrics.dart';
import 'package:sararia_portfolio/features/portfolio/providers/benchmark_providers.dart';
import 'package:sararia_portfolio/features/portfolio/providers/overview_providers.dart';
import 'package:sararia_portfolio/features/portfolio/providers/portfolio_providers.dart';
import 'package:sararia_portfolio/features/share/presentation/sheets/share_card_sheet.dart';
import 'package:sararia_portfolio/l10n/l10n_extensions.dart';
import 'package:sararia_portfolio/shared/widgets/app_empty_state.dart';
import 'package:sararia_portfolio/shared/widgets/app_list_card.dart';
import 'package:sararia_portfolio/shared/widgets/app_loading.dart';
import 'package:sararia_portfolio/shared/widgets/app_section_band.dart';
import 'package:sararia_portfolio/shared/widgets/async_value_view.dart';
import 'package:sararia_portfolio/shared/widgets/refreshable_page_body.dart';

/// Jumlah aset yang tampil di Beranda; sisanya ada di tab Portofolio.
const _dashboardAssetLimit = 5;

class DashboardPage extends ConsumerWidget {
  const DashboardPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final summaryValue = ref.watch(portfolioSummaryProvider);
    final transactions = ref.watch(allTransactionsProvider);
    final l10n = context.l10n;

    final hasActivePositions =
        summaryValue.valueOrNull?.positions.any(
          (position) => position.currentValue > 0,
        ) ??
        false;

    Future<void> refresh() {
      ref
        ..invalidate(holdingQuotesProvider)
        ..invalidate(marketQuoteFetchProvider);
      return ref.refresh(portfolioSummaryProvider.future);
    }

    return Scaffold(
      appBar: AppBar(
        bottom: const MarketPriceProgressBar(),
        title: const Text('Sararia Portfolio'),
        actions: [
          if (hasActivePositions)
            IconButton(
              onPressed: () => unawaited(showPortfolioShareSheet(context)),
              tooltip: l10n.shareActionTooltip,
              icon: Icon(Icons.adaptive.share),
            ),
          IconButton(
            onPressed: () => unawaited(context.push(RouteNames.settings)),
            tooltip: l10n.settingsTitle,
            icon: const Icon(Icons.settings_outlined),
          ),
        ],
      ),
      body: AsyncValueView(
        value: summaryValue,
        onRetry: () => ref.invalidate(portfolioSummaryProvider),
        data: (summary) {
          final noTransactions = transactions.valueOrNull?.isEmpty ?? false;
          if (summary.positions.isEmpty && transactions.isLoading) {
            return const AppLoading();
          }
          if (summary.positions.isEmpty && noTransactions) {
            return RefreshablePageBody(
              onRefresh: refresh,
              child: AppEmptyState(
                title: l10n.emptyPortfolioTitle,
                message: l10n.emptyPortfolioHomeMessage,
                actionLabel: l10n.dashboardAddTransactionLabel,
                onAction: () => context.push(RouteNames.transactionNew),
              ),
            );
          }

          // Aset bernilai 0 sudah terjual habis atau diarsipkan; Beranda
          // hanya menonjolkan kepemilikan yang masih aktif.
          final activeAssets = summary.positions
              .where((asset) => asset.currentValue != 0)
              .toList(growable: false);
          final pnl = ref.watch(totalPnlProvider).valueOrNull;
          final comparison = ref.watch(benchmarkComparisonProvider).valueOrNull;

          return RefreshablePageBody(
            onRefresh: refresh,
            // Horizontal 0: grafik dan tabel aset full-bleed sampai tepi
            // layar; kartu mengatur padding horizontalnya sendiri.
            padding: const EdgeInsets.only(
              top: AppSpacing.lg,
              bottom: AppSpacing.xl,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                PortfolioSummaryCard(summary: summary),
                const AppSectionBand(),
                TotalPnlMetrics(
                  pnl: pnl,
                  onOpenReturns: () => context.push(RouteNames.returns),
                ),
                if (comparison != null) ...[
                  const AppSectionBand(),
                  ComparisonSummary(
                    rows: comparison,
                    onOpen: () => context.push(RouteNames.compare),
                  ),
                ],
                if (activeAssets.isNotEmpty) ...[
                  const AppSectionBand(),
                  // Tanpa tautan ini pengguna tak tahu masih ada aset lain
                  // di tab Portofolio.
                  if (activeAssets.length > _dashboardAssetLimit)
                    _AssetsTitleRow(
                      onViewAll: () => context.go(RouteNames.portfolio),
                    ),
                  AppListCard(
                    children: [
                      // Tabel yang sama dengan tab Portofolio.
                      const AssetTableHeader(),
                      for (final asset in activeAssets.take(
                        _dashboardAssetLimit,
                      ))
                        AssetListItem(
                          asset: asset,
                          onTap: () => context.push(
                            '${RouteNames.portfolio}/${asset.id}',
                          ),
                        ),
                    ],
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}

/// Judul kecil "Aset" dengan tautan hijau "Lihat semua ›" di atas tabel.
class _AssetsTitleRow extends StatelessWidget {
  const _AssetsTitleRow({required this.onViewAll});

  final VoidCallback onViewAll;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.xl,
        AppSpacing.md,
        AppSpacing.xl,
        AppSpacing.sm,
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              l10n.dashboardAssetsHeader,
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          InkWell(
            onTap: onViewAll,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  l10n.viewAllShortLabel,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Icon(
                  Icons.chevron_right,
                  size: 18,
                  color: theme.colorScheme.primary,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
