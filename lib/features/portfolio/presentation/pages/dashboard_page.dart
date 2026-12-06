import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:sararia_portfolio/core/router/route_names.dart';
import 'package:sararia_portfolio/core/theme/app_spacing.dart';
import 'package:sararia_portfolio/features/market/providers/market_providers.dart';
import 'package:sararia_portfolio/features/portfolio/presentation/widgets/allocation_section.dart';
import 'package:sararia_portfolio/features/portfolio/presentation/widgets/comparison_section.dart';
import 'package:sararia_portfolio/features/portfolio/presentation/widgets/market_price_progress_bar.dart';
import 'package:sararia_portfolio/features/portfolio/presentation/widgets/portfolio_summary_card.dart';
import 'package:sararia_portfolio/features/portfolio/presentation/widgets/total_return_section.dart';
import 'package:sararia_portfolio/features/portfolio/providers/overview_providers.dart';
import 'package:sararia_portfolio/features/portfolio/providers/portfolio_providers.dart';
import 'package:sararia_portfolio/features/share/presentation/sheets/share_card_sheet.dart';
import 'package:sararia_portfolio/l10n/l10n_extensions.dart';
import 'package:sararia_portfolio/shared/widgets/app_empty_state.dart';
import 'package:sararia_portfolio/shared/widgets/app_loading.dart';
import 'package:sararia_portfolio/shared/widgets/app_section_band.dart';
import 'package:sararia_portfolio/shared/widgets/async_value_view.dart';
import 'package:sararia_portfolio/shared/widgets/brand_logo.dart';
import 'package:sararia_portfolio/shared/widgets/line_icon.dart';
import 'package:sararia_portfolio/shared/widgets/refreshable_page_body.dart';
import 'package:sararia_portfolio/shared/widgets/share_button.dart';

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
        ..invalidate(marketQuoteFetchProvider)
        // Seri 24 jam Beranda: ambil ulang supaya jendelanya ikut bergeser.
        ..invalidate(priceChartProvider);
      return ref.refresh(portfolioSummaryProvider.future);
    }

    return Scaffold(
      appBar: AppBar(
        bottom: const MarketPriceProgressBar(),
        // Setting di kiri, di posisi avatar Stockbit.
        leadingWidth: 64,
        leading: IconButton(
          onPressed: () => unawaited(context.push(RouteNames.settings)),
          tooltip: l10n.settingsTitle,
          padding: const EdgeInsets.only(top: 4),
          iconSize: 18,
          color: Theme.of(context).colorScheme.onSurfaceVariant,
          icon: const LineIcon.settings(),
        ),
        title: const BrandLogo(),
        actions: [
          if (hasActivePositions)
            ShareButton(
              onPressed: () => unawaited(showPortfolioShareSheet(context)),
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

          return RefreshablePageBody(
            onRefresh: refresh,
            // Horizontal 0: grafik full-bleed sampai tepi layar; tiap
            // bagian mengatur padding horizontalnya sendiri.
            padding: const EdgeInsets.only(bottom: AppSpacing.xl),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Urutannya mengikuti Performance Stockbit: nilai, tabel
                // return, return kumulatif, lalu alokasi.
                PortfolioSummaryCard(summary: summary),
                const AppSectionBand(),
                const TotalReturnSection(),
                // Membawa pita pemisahnya sendiri: tanpa pembelian, seluruh
                // bagiannya tidak tampil.
                const ComparisonSection(),
                if (AllocationSection.hasAllocation(summary.positions)) ...[
                  const AppSectionBand(),
                  AllocationSection(positions: summary.positions),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}
