import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:sararia_portfolio/core/router/route_names.dart';
import 'package:sararia_portfolio/core/theme/app_spacing.dart';
import 'package:sararia_portfolio/core/utils/currency_formatter.dart';
import 'package:sararia_portfolio/core/utils/profit_loss_formatter.dart';
import 'package:sararia_portfolio/features/market/providers/market_providers.dart';
import 'package:sararia_portfolio/features/portfolio/data/models/asset.dart';
import 'package:sararia_portfolio/features/portfolio/data/models/portfolio_position.dart';
import 'package:sararia_portfolio/features/portfolio/presentation/utils/asset_category_l10n.dart';
import 'package:sararia_portfolio/features/portfolio/presentation/widgets/asset_list_item.dart';
import 'package:sararia_portfolio/features/portfolio/presentation/widgets/market_price_progress_bar.dart';
import 'package:sararia_portfolio/features/portfolio/providers/hide_balance_provider.dart';
import 'package:sararia_portfolio/features/portfolio/providers/hide_small_holdings_provider.dart';
import 'package:sararia_portfolio/features/portfolio/providers/portfolio_providers.dart';
import 'package:sararia_portfolio/features/portfolio/providers/sold_position_providers.dart';
import 'package:sararia_portfolio/features/share/data/share_card_models.dart';
import 'package:sararia_portfolio/features/share/presentation/sheets/share_card_sheet.dart';
import 'package:sararia_portfolio/l10n/l10n_extensions.dart';
import 'package:sararia_portfolio/shared/widgets/app_empty_state.dart';
import 'package:sararia_portfolio/shared/widgets/app_list_card.dart';
import 'package:sararia_portfolio/shared/widgets/app_section_band.dart';
import 'package:sararia_portfolio/shared/widgets/async_value_view.dart';
import 'package:sararia_portfolio/shared/widgets/balance_text.dart';
import 'package:sararia_portfolio/shared/widgets/refreshable_page_body.dart';
import 'package:sararia_portfolio/shared/widgets/share_button.dart';

// Horizontal 0: daftar holding (AppListCard/_SoldAssetsRow) full-bleed
// sampai tepi layar. Widget lain yang butuh jarak (mis. AppEmptyState)
// mengatur padding horizontalnya sendiri.
const _portfolioPagePadding = EdgeInsets.fromLTRB(
  0,
  AppSpacing.xl,
  0,
  // Ruang di bawah supaya tombol Tambah transaksi tidak menutup baris terakhir.
  88,
);

/// Daftar holding portofolio: aset yang punya transaksi dan masih
/// dipegang. Master aset (identitas) dikelola terpisah di Pengaturan, lihat
/// `MasterAssetListPage`.
class PortfolioPage extends ConsumerStatefulWidget {
  const PortfolioPage({super.key});

  @override
  ConsumerState<PortfolioPage> createState() => _PortfolioPageState();
}

class _PortfolioPageState extends ConsumerState<PortfolioPage> {
  AssetCategory? _selectedCategory;

  Future<void> _refresh() {
    ref
      ..invalidate(holdingQuotesProvider)
      ..invalidate(marketQuoteFetchProvider);
    return ref.refresh(positionListProvider.future);
  }

  @override
  Widget build(BuildContext context) {
    final assetsValue = ref.watch(positionListProvider);
    // Batas 1 USD dalam IDR (nilai holding disimpan IDR). Kurs hanya diambil
    // bila setelannya aktif; tanpa kurs (offline, gagal) tidak ada yang
    // disembunyikan.
    final smallHoldingThreshold = ref.watch(hideSmallHoldingsProvider)
        ? ref.watch(fxRateToIdrProvider('USD')).valueOrNull
        : null;
    final l10n = context.l10n;
    final soldAssets =
        ref.watch(soldPositionListProvider).valueOrNull ??
        const <PortfolioPosition>[];

    final hasActivePositions =
        assetsValue.valueOrNull?.any((position) => position.currentValue > 0) ??
        false;

    return Scaffold(
      appBar: AppBar(
        bottom: const MarketPriceProgressBar(),
        title: Text(l10n.portfolioTitle),
        actions: [
          if (hasActivePositions)
            ShareButton(
              onPressed: () => unawaited(
                showPortfolioShareSheet(
                  context,
                  initialKind: ShareCardKind.allocationByAsset,
                ),
              ),
            ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () =>
            unawaited(context.push(RouteNames.transactionNewPath())),
        tooltip: l10n.txAddTitle,
        child: const Icon(Icons.add),
      ),
      body: AsyncValueView(
        value: assetsValue,
        onRetry: () => ref.invalidate(positionListProvider),
        data: (assets) {
          if (assets.isEmpty && soldAssets.isEmpty) {
            return RefreshablePageBody(
              onRefresh: _refresh,
              padding: _portfolioPagePadding,
              child: const Padding(
                padding: EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                child: _EmptyPortfolio(),
              ),
            );
          }

          // Chip kategori hanya untuk kategori yang benar-benar dipakai,
          // supaya tidak menampilkan filter yang pasti kosong.
          final categories = {for (final asset in assets) asset.category};
          // Kategori terpilih bisa hilang (holding terakhirnya dihapus);
          // tanpa reset, list terjebak kosong karena chip-nya ikut hilang.
          if (!categories.contains(_selectedCategory)) {
            _selectedCategory = null;
          }
          final filteredAssets = _selectedCategory == null
              ? assets
              : assets
                    .where((asset) => asset.category == _selectedCategory)
                    .toList(growable: false);

          // Holding di bawah 1 USD ikut disembunyikan bila setelannya aktif.
          final activeAssets = filteredAssets
              .where(
                (asset) =>
                    smallHoldingThreshold == null ||
                    asset.currentValue.abs() >= smallHoldingThreshold,
              )
              .toList(growable: false);

          return RefreshablePageBody(
            onRefresh: _refresh,
            padding: _portfolioPagePadding,
            // Aset sudah datang terurut dari nilai terbesar (lihat
            // getPositions di repository), jadi satu list tanpa pengelompokan
            // kategori sudah cukup jelas.
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (categories.length > 1) ...[
                  SizedBox(
                    height: kMinInteractiveDimension,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.lg,
                      ),
                      children: [
                        ChoiceChip(
                          label: Text(l10n.allFilterLabel),
                          selected: _selectedCategory == null,
                          onSelected: (_) =>
                              setState(() => _selectedCategory = null),
                        ),
                        for (final category in categories) ...[
                          const SizedBox(width: AppSpacing.sm),
                          ChoiceChip(
                            label: Text(category.localizedLabel(l10n)),
                            selected: _selectedCategory == category,
                            onSelected: (_) =>
                                setState(() => _selectedCategory = category),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                ],
                if (activeAssets.isNotEmpty)
                  AppListCard(
                    children: [
                      const AssetTableHeader(),
                      ...activeAssets.map(
                        (asset) => AssetListItem(
                          asset: asset,
                          onTap: () => context.push(
                            '${RouteNames.portfolio}/${asset.id}',
                          ),
                        ),
                      ),
                    ],
                  ),
                if (soldAssets.isNotEmpty) ...[
                  if (activeAssets.isNotEmpty) const AppSectionBand(),
                  _SoldAssetsRow(assets: soldAssets),
                ],
                if (activeAssets.isEmpty && soldAssets.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.lg,
                    ),
                    child: AppEmptyState(
                      title: l10n.commonEmptyAssetsTitle,
                      message: l10n.emptyAssetsInCategoryMessage,
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}

/// Satu baris di bawah daftar aset menuju halaman aset yang sudah terjual
/// habis, seperti Stockbit yang hanya menampilkan saham yang masih dipegang.
class _SoldAssetsRow extends ConsumerWidget {
  const _SoldAssetsRow({required this.assets});

  final List<PortfolioPosition> assets;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hide = ref.watch(hideBalanceProvider);
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final realized = assets.fold<double>(
      0,
      (sum, asset) => sum + asset.holding.realizedPnl,
    );

    return InkWell(
      onTap: () => unawaited(context.push(RouteNames.soldAssets)),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.md,
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.soldAssetsLabel,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    l10n.soldAssetsCount(assets.length),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            BalanceText(
              l10n.soldAssetSummary(
                hide ? maskedBalance : formatSignedCurrency(realized),
              ),
              style: theme.textTheme.bodySmall?.copyWith(
                color: profitLossColorOf(context, realized),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Icon(
              Icons.chevron_right,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ],
        ),
      ),
    );
  }
}

/// Portofolio kosong: arahkan ke form transaksi, tempat memilih atau
/// membuat aset.
class _EmptyPortfolio extends StatelessWidget {
  const _EmptyPortfolio();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    return AppEmptyState(
      title: l10n.emptyPortfolioTitle,
      message: l10n.emptyPortfolioTransactionMessage,
      actionLabel: l10n.txAddTitle,
      onAction: () => unawaited(
        context.push(RouteNames.transactionNewPath()),
      ),
    );
  }
}
