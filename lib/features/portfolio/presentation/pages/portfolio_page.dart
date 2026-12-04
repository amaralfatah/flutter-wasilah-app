import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:sararia_portfolio/core/router/route_names.dart';
import 'package:sararia_portfolio/core/theme/app_spacing.dart';
import 'package:sararia_portfolio/features/market/providers/market_providers.dart';
import 'package:sararia_portfolio/features/portfolio/data/models/asset.dart';
import 'package:sararia_portfolio/features/portfolio/data/models/portfolio_position.dart';
import 'package:sararia_portfolio/features/portfolio/presentation/utils/asset_category_l10n.dart';
import 'package:sararia_portfolio/features/portfolio/presentation/widgets/asset_list_item.dart';
import 'package:sararia_portfolio/features/portfolio/providers/hide_small_holdings_provider.dart';
import 'package:sararia_portfolio/features/portfolio/providers/portfolio_providers.dart';
import 'package:sararia_portfolio/features/share/data/share_card_models.dart';
import 'package:sararia_portfolio/features/share/presentation/sheets/share_card_sheet.dart';
import 'package:sararia_portfolio/l10n/l10n_extensions.dart';
import 'package:sararia_portfolio/shared/widgets/app_empty_state.dart';
import 'package:sararia_portfolio/shared/widgets/app_list_card.dart';
import 'package:sararia_portfolio/shared/widgets/app_section_band.dart';
import 'package:sararia_portfolio/shared/widgets/async_value_view.dart';
import 'package:sararia_portfolio/shared/widgets/refreshable_page_body.dart';

// Horizontal 0: daftar holding (AppListCard/_ArchivedAssetsSection) full-bleed
// sampai tepi layar. Widget lain yang butuh jarak (mis. AppEmptyState)
// mengatur padding horizontalnya sendiri.
const _portfolioPagePadding = EdgeInsets.fromLTRB(
  0,
  AppSpacing.xl,
  0,
  AppSpacing.xxxl,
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
    ref.invalidate(holdingQuotesProvider);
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

    final hasActivePositions =
        assetsValue.valueOrNull?.any((position) => position.currentValue > 0) ??
        false;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.portfolioTitle),
        actions: [
          if (hasActivePositions)
            IconButton(
              onPressed: () => unawaited(
                showPortfolioShareSheet(
                  context,
                  initialKind: ShareCardKind.allocationByAsset,
                ),
              ),
              tooltip: l10n.shareActionTooltip,
              icon: Icon(Icons.adaptive.share),
            ),
        ],
      ),
      body: AsyncValueView(
        value: assetsValue,
        onRetry: () => ref.invalidate(positionListProvider),
        data: (assets) {
          if (assets.isEmpty) {
            return RefreshablePageBody(
              onRefresh: _refresh,
              padding: _portfolioPagePadding,
              child: const Padding(
                padding: EdgeInsets.symmetric(horizontal: AppSpacing.xl),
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

          // Holding bernilai 0 (sudah dijual/habis) dipisah supaya tidak
          // menyesaki list aktif, tapi datanya tetap tersimpan.
          // Holding di bawah 1 USD ikut disembunyikan bila setelannya aktif.
          final activeAssets = filteredAssets
              .where(
                (asset) =>
                    asset.currentValue != 0 &&
                    (smallHoldingThreshold == null ||
                        asset.currentValue.abs() >= smallHoldingThreshold),
              )
              .toList(growable: false);
          final archivedAssets = filteredAssets
              .where((asset) => asset.currentValue == 0)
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
                    height: 32,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.xl,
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
                if (archivedAssets.isNotEmpty) ...[
                  if (activeAssets.isNotEmpty) const AppSectionBand(),
                  _ArchivedAssetsSection(
                    assets: archivedAssets,
                    onTapAsset: (asset) =>
                        context.push('${RouteNames.portfolio}/${asset.id}'),
                  ),
                ],
                if (activeAssets.isEmpty && archivedAssets.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.xl,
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

/// Bagian "Aset nonaktif" bisa dibuka/tutup: aset bernilai 0 bukan hal yang
/// perlu dilihat tiap buka tab, tapi tetap bisa dicari saat dibutuhkan.
class _ArchivedAssetsSection extends StatelessWidget {
  const _ArchivedAssetsSection({
    required this.assets,
    required this.onTapAsset,
  });

  final List<PortfolioPosition> assets;
  final ValueChanged<PortfolioPosition> onTapAsset;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final mutedColor = colorScheme.onSurfaceVariant;
    final l10n = context.l10n;

    // Sengaja tanpa Card/elevasi: dulu section ini sama menonjolnya dengan
    // daftar aset aktif, padahal isinya cuma arsip yang jarang dilihat.
    // Full-bleed (halaman sudah tanpa padding horizontal) supaya konsisten
    // dengan daftar aktif.
    return Theme(
      data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
      child: ExpansionTileTheme(
        data: ExpansionTileThemeData(
          iconColor: mutedColor,
          collapsedIconColor: mutedColor,
        ),
        child: ExpansionTile(
          title: Text(
            l10n.inactiveAssetsLabel,
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(color: mutedColor),
          ),
          tilePadding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
          childrenPadding: EdgeInsets.zero,
          children: [
            AppListCard(
              children: [
                const AssetTableHeader(),
                ...assets.map(
                  (asset) => AssetListItem(
                    asset: asset,
                    onTap: () => onTapAsset(asset),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Portofolio kosong: arahkan ke daftar aset, tempat membuat aset baru.
class _EmptyPortfolio extends StatelessWidget {
  const _EmptyPortfolio();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    return AppEmptyState(
      title: l10n.emptyPortfolioTitle,
      message: l10n.emptyPortfolioMessage,
      actionLabel: l10n.openAssetListLabel,
      onAction: () => context.push(RouteNames.masterAssets),
    );
  }
}
