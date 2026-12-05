import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:sararia_portfolio/core/router/route_names.dart';
import 'package:sararia_portfolio/core/theme/app_spacing.dart';
import 'package:sararia_portfolio/core/utils/currency_formatter.dart';
import 'package:sararia_portfolio/core/utils/profit_loss_formatter.dart';
import 'package:sararia_portfolio/features/portfolio/data/models/portfolio_position.dart';
import 'package:sararia_portfolio/features/portfolio/presentation/widgets/asset_category_icon.dart';
import 'package:sararia_portfolio/features/portfolio/providers/hide_balance_provider.dart';
import 'package:sararia_portfolio/features/portfolio/providers/sold_position_providers.dart';
import 'package:sararia_portfolio/l10n/l10n_extensions.dart';
import 'package:sararia_portfolio/shared/widgets/app_list_card.dart';
import 'package:sararia_portfolio/shared/widgets/async_value_view.dart';
import 'package:sararia_portfolio/shared/widgets/balance_text.dart';

/// Aset yang sudah terjual habis. Riwayat transaksinya tetap dibuka lewat
/// detail aset dan tetap dihitung di return dan grafik.
class SoldAssetsPage extends ConsumerWidget {
  const SoldAssetsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final value = ref.watch(soldPositionListProvider);
    return Scaffold(
      appBar: AppBar(title: Text(context.l10n.soldAssetsLabel)),
      body: AsyncValueView(
        value: value,
        onRetry: () => ref.invalidate(soldPositionListProvider),
        data: (assets) => ListView(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
          children: [
            AppListCard(
              children: [
                for (final asset in assets)
                  SoldAssetTile(
                    asset: asset,
                    onTap: () =>
                        context.push('${RouteNames.portfolio}/${asset.id}'),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Satu aset terjual habis: kode, nama, dan untung terealisasi.
class SoldAssetTile extends ConsumerWidget {
  const SoldAssetTile({required this.asset, required this.onTap, super.key});

  final PortfolioPosition asset;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final hide = ref.watch(hideBalanceProvider);
    final realized = asset.holding.realizedPnl;

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.md,
        ),
        child: Row(
          children: [
            AssetCategoryIcon(
              category: asset.category,
              marketSymbol: asset.marketSymbol,
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    asset.code,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    asset.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            BalanceText(
              context.l10n.soldAssetSummary(
                hide ? maskedBalance : formatSignedCurrency(realized),
              ),
              style: theme.textTheme.bodySmall?.copyWith(
                color: profitLossColorOf(context, realized),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
