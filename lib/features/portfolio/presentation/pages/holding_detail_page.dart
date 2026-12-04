import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show OverflowBoxFit;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:sararia_portfolio/core/router/route_names.dart';
import 'package:sararia_portfolio/core/theme/app_spacing.dart';
import 'package:sararia_portfolio/core/utils/currency_formatter.dart';
import 'package:sararia_portfolio/core/utils/date_formatter.dart';
import 'package:sararia_portfolio/core/utils/percentage_formatter.dart';
import 'package:sararia_portfolio/features/market/providers/market_providers.dart';
import 'package:sararia_portfolio/features/portfolio/data/market_valuation.dart';
import 'package:sararia_portfolio/features/portfolio/data/models/asset.dart';
import 'package:sararia_portfolio/features/portfolio/data/models/portfolio_position.dart';
import 'package:sararia_portfolio/features/portfolio/domain/domain.dart';
import 'package:sararia_portfolio/features/portfolio/presentation/utils/asset_category_l10n.dart';
import 'package:sararia_portfolio/features/portfolio/presentation/widgets/asset_category_icon.dart';
import 'package:sararia_portfolio/features/portfolio/presentation/widgets/holding_metrics_list.dart';
import 'package:sararia_portfolio/features/portfolio/presentation/widgets/manual_price_sheet.dart';
import 'package:sararia_portfolio/features/portfolio/presentation/widgets/transaction_tile.dart';
import 'package:sararia_portfolio/features/portfolio/providers/portfolio_providers.dart';
import 'package:sararia_portfolio/features/portfolio/providers/sold_position_providers.dart';
import 'package:sararia_portfolio/features/portfolio/providers/transaction_controller.dart';
import 'package:sararia_portfolio/features/share/presentation/sheets/share_card_sheet.dart';
import 'package:sararia_portfolio/l10n/l10n_extensions.dart';
import 'package:sararia_portfolio/shared/widgets/app_card.dart';
import 'package:sararia_portfolio/shared/widgets/app_empty_state.dart';
import 'package:sararia_portfolio/shared/widgets/app_error_view.dart';
import 'package:sararia_portfolio/shared/widgets/app_loading.dart';
import 'package:sararia_portfolio/shared/widgets/app_section_band.dart';
import 'package:sararia_portfolio/shared/widgets/refreshable_page_body.dart';

/// Detail satu aset: nilai, modal, untung/rugi, dan daftar transaksinya.
/// Aset yang sudah terjual habis tetap bisa dibuka. Identitas aset (nama,
/// kategori, simbol) hanya ditampilkan; diubah di master aset.
class HoldingDetailPage extends ConsumerStatefulWidget {
  const HoldingDetailPage({required this.assetId, super.key});

  final String assetId;

  @override
  ConsumerState<HoldingDetailPage> createState() => _HoldingDetailPageState();
}

class _HoldingDetailPageState extends ConsumerState<HoldingDetailPage> {
  String get assetId => widget.assetId;

  @override
  Widget build(BuildContext context) {
    final positionValue = ref.watch(holdingDetailProvider(assetId));
    final transactionsValue = ref.watch(assetTransactionsProvider(assetId));
    final l10n = context.l10n;

    return positionValue.when(
      data: (position) {
        if (position == null) {
          return Scaffold(
            appBar: const _HoldingDetailAppBar(),
            body: AppEmptyState(
              title: l10n.assetNotFoundTitle,
              message: l10n.assetNotFoundMessage,
            ),
          );
        }

        final asset = position.asset;
        final isSold = (position.quantity ?? 1) <= 0;
        final isCash = asset.category == AssetCategory.cash;
        final tracksMarket =
            asset.marketSymbol != null && tracksMarketPrice(asset.category);

        return Scaffold(
          appBar: _HoldingDetailAppBar(
            onShare: position.isHeld && position.currentValue > 0
                ? () => unawaited(
                    showHoldingShareSheet(context, position: position),
                  )
                : null,
          ),
          bottomNavigationBar: _TradeBar(asset: asset, canSell: !isSold),
          body: RefreshablePageBody(
            onRefresh: () {
              if (asset.marketSymbol case final marketSymbol?) {
                ref
                  ..invalidate(marketQuoteFetchProvider(marketSymbol))
                  ..invalidate(holdingQuotesProvider);
              }
              return ref.refresh(holdingDetailProvider(assetId).future);
            },
            // Susunan "Portfolio Detail" Stockbit: kartu identitas, kartu
            // metrik, kartu alokasi, lalu kartu transaksi.
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AppCard(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  onTap: asset.marketSymbol == null
                      ? null
                      : () => context.push(
                          '${RouteNames.portfolio}/${asset.id}/'
                          '${RouteNames.portfolioMarketSegment}',
                        ),
                  child: _AssetHeader(asset: asset),
                ),
                const SizedBox(height: AppSpacing.md),
                HoldingMetricsList(position: position),
                if (!isCash && !isSold && !tracksMarket) ...[
                  const SizedBox(height: AppSpacing.md),
                  _ManualPriceCard(position: position),
                ],
                if (!isSold) ...[
                  const SizedBox(height: AppSpacing.md),
                  AppCard(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    child: _AllocationRow(
                      label: l10n.allocationLabel,
                      percentage: position.allocationPercentage,
                    ),
                  ),
                ],
                const SizedBox(height: AppSpacing.md),
                _TransactionsCard(
                  asset: asset,
                  transactions: transactionsValue,
                ),
              ],
            ),
          ),
        );
      },
      loading: () =>
          const Scaffold(appBar: _HoldingDetailAppBar(), body: AppLoading()),
      error: (error, stackTrace) => Scaffold(
        appBar: const _HoldingDetailAppBar(),
        body: AppErrorView(
          onRetry: () => ref.invalidate(holdingDetailProvider(assetId)),
        ),
      ),
    );
  }
}

class _HoldingDetailAppBar extends StatelessWidget
    implements PreferredSizeWidget {
  const _HoldingDetailAppBar({this.onShare});

  final VoidCallback? onShare;

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final onShare = this.onShare;

    return AppBar(
      title: Text(l10n.holdingDetailTitle),
      actions: [
        if (onShare != null)
          IconButton(
            onPressed: onShare,
            tooltip: l10n.shareActionTooltip,
            icon: Icon(Icons.adaptive.share),
          ),
      ],
    );
  }
}

/// Kartu identitas Stockbit: logo, kode tebal + badge, nama abu, dan
/// chevron ke halaman harga pasar bila aset punya simbol pasar.
class _AssetHeader extends StatelessWidget {
  const _AssetHeader({required this.asset});

  final Asset asset;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;

    return Row(
      children: [
        AssetCategoryIcon(
          category: asset.category,
          marketSymbol: asset.marketSymbol,
          radius: 24,
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Flexible(
                    child: Text(
                      asset.code,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  _CategoryBadge(category: asset.category),
                ],
              ),
              const SizedBox(height: 2),
              Text(
                asset.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        if (asset.marketSymbol != null)
          Icon(Icons.chevron_right, color: colorScheme.onSurfaceVariant),
      ],
    );
  }
}

class _CategoryBadge extends StatelessWidget {
  const _CategoryBadge({required this.category});

  final AssetCategory category;

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.primary;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: 2,
      ),
      decoration: BoxDecoration(
        border: Border.all(color: color),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        category.localizedLabel(context.l10n),
        style: Theme.of(
          context,
        ).textTheme.labelSmall?.copyWith(color: color),
      ),
    );
  }
}

/// Baris "Portfolio Allocation" Stockbit: label di kiri, cincin kecil dan
/// persentase tebal di kanan.
class _AllocationRow extends StatelessWidget {
  const _AllocationRow({required this.label, required this.percentage});

  final String label;
  final double percentage;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Row(
      children: [
        Expanded(child: Text(label, style: textTheme.bodyMedium)),
        SizedBox.square(
          dimension: 18,
          child: CircularProgressIndicator(
            value: (percentage / 100).clamp(0, 1),
            strokeWidth: 2.5,
            backgroundColor: colorScheme.surfaceContainerHighest,
            color: colorScheme.primary,
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Text(
          formatPercentage(percentage),
          style: textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
        ),
      ],
    );
  }
}

/// Bilah bawah "Jual / Beli" ala Stockbit. Kas memakai Tarik / Setor. Jual
/// mati selama tidak ada yang bisa dijual.
class _TradeBar extends StatelessWidget {
  const _TradeBar({required this.asset, required this.canSell});

  final Asset asset;
  final bool canSell;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final isCash = asset.category == AssetCategory.cash;

    void open(TxType type) => unawaited(
      context.push(
        RouteNames.transactionNewPath(assetId: asset.id, type: type.name),
      ),
    );

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.sm,
          AppSpacing.lg,
          AppSpacing.sm,
        ),
        child: Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: canSell ? () => open(TxType.sell) : null,
                child: Text(isCash ? l10n.txTypeWithdraw : l10n.txTypeSell),
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: FilledButton(
                onPressed: () => open(TxType.buy),
                child: Text(isCash ? l10n.txTypeDeposit : l10n.txTypeBuy),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Harga terakhir yang Anda catat untuk aset tanpa harga pasar, dengan
/// tombol untuk memperbaruinya.
class _ManualPriceCard extends ConsumerWidget {
  const _ManualPriceCard({required this.position});

  final PortfolioPosition position;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final manual = ref
        .watch(latestManualPriceProvider(position.id))
        .valueOrNull;
    final locale = Localizations.localeOf(context);

    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (manual == null)
            Text(
              l10n.manualPriceNone,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            )
          else
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.manualPriceLatestLabel,
                        style: theme.textTheme.bodyMedium,
                      ),
                      Text(
                        l10n.manualPriceLatestAt(
                          formatShortDate(manual.recordedAt, locale),
                        ),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                Text(
                  formatPrice(manual.price, manual.currency),
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          const SizedBox(height: AppSpacing.md),
          OutlinedButton(
            onPressed: () => unawaited(
              showManualPriceSheet(
                context,
                asset: position.asset,
                currency: manual?.currency ?? position.effectivePriceCurrency,
              ),
            ),
            child: Text(l10n.manualPriceTitle),
          ),
        ],
      ),
    );
  }
}

/// Kartu "Transaksi": semua transaksi aset ini, terbaru dulu.
class _TransactionsCard extends StatelessWidget {
  const _TransactionsCard({required this.asset, required this.transactions});

  final Asset asset;
  final AsyncValue<List<Tx>> transactions;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final items = transactions.valueOrNull ?? const <Tx>[];

    // Pita judul selebar layar, keluar dari padding halaman (full-bleed).
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth + AppSpacing.lg * 2;
        return OverflowBox(
          minWidth: width,
          maxWidth: width,
          fit: OverflowBoxFit.deferToChild,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Pola judul bagian Beranda: pita pemisah polos, lalu judul
              // tebal di latar halaman.
              const AppSectionBand(),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    minHeight: kMinInteractiveDimension,
                  ),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      l10n.txSectionTitle,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ),
              if (items.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: Text(
                    l10n.txEmptyMessage,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                )
              else
                TransactionHistory(
                  transactions: items,
                  asset: asset,
                  onTapTransaction: (tx) => unawaited(
                    context.push(RouteNames.transactionEditPath(tx.id)),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
