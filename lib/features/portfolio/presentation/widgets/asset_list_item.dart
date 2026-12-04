import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sararia_portfolio/core/theme/app_spacing.dart';
import 'package:sararia_portfolio/core/utils/currency_formatter.dart';
import 'package:sararia_portfolio/core/utils/percentage_formatter.dart';
import 'package:sararia_portfolio/core/utils/profit_loss_formatter.dart';
import 'package:sararia_portfolio/features/market/providers/market_providers.dart';
import 'package:sararia_portfolio/features/portfolio/data/models/asset.dart';
import 'package:sararia_portfolio/features/portfolio/data/models/portfolio_position.dart';
import 'package:sararia_portfolio/features/portfolio/providers/hide_balance_provider.dart';
import 'package:sararia_portfolio/l10n/app_localizations.dart';
import 'package:sararia_portfolio/l10n/l10n_extensions.dart';
import 'package:sararia_portfolio/shared/widgets/balance_visibility_tap.dart';

/// Baris aset bergaya tabel portofolio (ala Stockbit): kode, modal, nilai,
/// dan untung/rugi terlihat sekaligus tanpa membuka detail.
///
/// Tiap kolom dua baris — angka utama di atas, keterangan kecil di bawah —
/// dan urutannya dijelaskan oleh [AssetTableHeader]. Pasang header itu
/// sebagai baris pertama kartu daftar yang sama.
class AssetListItem extends ConsumerWidget {
  const AssetListItem({required this.asset, super.key, this.onTap});

  final PortfolioPosition asset;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    // Ukuran tabel portofolio Stockbit: kode tebal, angka 13, keterangan
    // abu 12.
    final primaryStyle = textTheme.bodyMedium?.copyWith(fontSize: 13);
    final captionStyle = textTheme.bodySmall?.copyWith(
      color: colorScheme.onSurfaceVariant,
    );

    final cost = asset.totalCost;
    final profitLoss = asset.profitLoss;
    final profitLossPercentage = asset.profitLossPercentage;
    final hide = ref.watch(hideBalanceProvider);
    final isCash = asset.category == AssetCategory.cash;
    final quantity = isCash ? null : asset.quantity;
    final avgPrice = isCash ? null : asset.avgBuyPrice;
    final dayChangePercent = _dayChangePercent(ref);
    final profitLossStyle = profitLoss == null
        ? primaryStyle
        : primaryStyle?.copyWith(
            color: profitLossColorOf(context, profitLoss),
            fontWeight: FontWeight.w500,
          );

    return Semantics(
      button: onTap != null,
      label: _semanticLabel(context, l10n, hide: hide),
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        child: _AssetTableRow(
          code: _Cell(
            primary: Text(
              asset.code,
              style: textTheme.titleSmall?.copyWith(
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            secondary: Text(
              asset.name,
              style: captionStyle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            tertiary: quantity == null
                ? null
                : Text(
                    hide ? maskedBalance : formatQuantity(quantity),
                    style: captionStyle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
          ),
          cost: _Cell.number(
            primary: cost == null
                ? '-'
                : (hide ? maskedBalance : formatNumber(cost)),
            secondary: formatPercentage(asset.allocationPercentage),
            primaryStyle: primaryStyle,
            secondaryStyle: captionStyle,
            tertiary: avgPrice == null
                ? null
                : l10n.assetRowAvgPrice(
                    formatAvgPrice(avgPrice, asset.effectivePriceCurrency),
                  ),
            tertiaryStyle: captionStyle,
            toggleBalanceOnTap: cost != null,
          ),
          value: _Cell.number(
            primary: hide ? maskedBalance : formatNumber(asset.currentValue),
            secondary: _currentPriceText(ref),
            primaryStyle: primaryStyle,
            // Harga kini berwarna sesuai perubahan harian, seperti Stockbit.
            secondaryStyle: switch (_dayChange(ref)) {
              final change? when change != 0 => captionStyle?.copyWith(
                color: profitLossColorOf(context, change),
              ),
              _ => captionStyle,
            },
            tertiary: dayChangePercent == null
                ? null
                : formatSignedPercentage(dayChangePercent),
            tertiaryStyle: captionStyle?.copyWith(
              color: profitLossColorOf(context, dayChangePercent ?? 0),
            ),
            toggleBalanceOnTap: true,
          ),
          profitLoss: _Cell.number(
            primary: profitLoss == null
                ? '-'
                : (hide ? maskedBalance : formatSignedNumber(profitLoss)),
            secondary: profitLossPercentage == null
                ? '-'
                : formatSignedPercentage(profitLossPercentage),
            primaryStyle: profitLossStyle,
            secondaryStyle: profitLoss == null
                ? captionStyle
                : captionStyle?.copyWith(
                    color: profitLossColorOf(context, profitLoss),
                  ),
            toggleBalanceOnTap: profitLoss != null,
          ),
        ),
      ),
    );
  }

  /// Harga pasar terkini via Yahoo Finance; `-` bila aset tidak punya
  /// simbol pasar atau quote belum/gagal dimuat.
  String _currentPriceText(WidgetRef ref) {
    final marketSymbol = asset.marketSymbol;
    if (marketSymbol == null) {
      return '-';
    }

    final quoteResult = ref
        .watch(marketQuoteProvider(marketSymbol))
        .valueOrNull;
    if (quoteResult == null) {
      return '-';
    }

    return formatPrice(quoteResult.quote.price, quoteResult.quote.currency);
  }

  /// Perubahan harga 24 jam dalam persen, dari quote yang sama dengan harga
  /// kini; `null` bila tidak ada simbol pasar atau acuan penutupan.
  double? _dayChangePercent(WidgetRef ref) {
    final marketSymbol = asset.marketSymbol;
    if (marketSymbol == null) {
      return null;
    }
    return ref
        .watch(marketQuoteProvider(marketSymbol))
        .valueOrNull
        ?.quote
        .changePercent;
  }

  double? _dayChange(WidgetRef ref) {
    final marketSymbol = asset.marketSymbol;
    if (marketSymbol == null) {
      return null;
    }
    return ref
        .watch(marketQuoteProvider(marketSymbol))
        .valueOrNull
        ?.quote
        .change;
  }

  String _semanticLabel(
    BuildContext context,
    AppLocalizations l10n, {
    required bool hide,
  }) {
    final hiddenWord = l10n.hiddenBalanceSemantic;
    final buffer = StringBuffer(
      '${asset.code}, ${asset.name}. '
      '${l10n.assetSemanticValueAllocation(
        hide ? hiddenWord : formatCurrency(asset.currentValue),
        formatPercentage(asset.allocationPercentage),
      )}.',
    );
    final cost = asset.totalCost;
    final profitLoss = asset.profitLoss;
    if (cost != null && profitLoss != null) {
      buffer.write(
        ' ${l10n.assetSemanticCostProfitLoss(
          hide ? hiddenWord : formatCurrency(cost),
          profitLossLabel(context, profitLoss),
          hide ? hiddenWord : formatCurrency(profitLoss.abs()),
        )}.',
      );
    }
    return buffer.toString();
  }
}

/// Judul kolom untuk [AssetListItem]; baris kedua menjelaskan keterangan
/// kecil di bawah setiap angka.
class AssetTableHeader extends StatelessWidget {
  const AssetTableHeader({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final primaryStyle = textTheme.labelMedium?.copyWith(
      color: colorScheme.onSurface,
      fontWeight: FontWeight.w500,
    );
    final secondaryStyle = textTheme.labelSmall?.copyWith(
      color: colorScheme.onSurfaceVariant,
      fontWeight: FontWeight.w400,
    );

    Widget cell(String primary, String secondary, {bool number = true}) {
      final alignment = number ? Alignment.centerRight : Alignment.centerLeft;
      Widget fit(String text, TextStyle? style) => FittedBox(
        fit: BoxFit.scaleDown,
        alignment: alignment,
        child: Text(text, style: style, maxLines: 1),
      );

      return _Cell(
        crossAxisAlignment: number
            ? CrossAxisAlignment.end
            : CrossAxisAlignment.start,
        primary: fit(primary, primaryStyle),
        secondary: fit(secondary, secondaryStyle),
      );
    }

    return ExcludeSemantics(
      child: _AssetTableRow(
        code: cell(
          l10n.assetTableCodeHeader,
          l10n.assetTableNameHeader,
          number: false,
        ),
        cost: cell(
          l10n.dashboardCapitalLabel,
          l10n.assetTableAllocationHeader,
        ),
        value: cell(
          l10n.assetTableValueHeader,
          l10n.assetTableCurrentPriceHeader,
        ),
        profitLoss: cell(
          l10n.assetTableProfitLossHeader,
          l10n.commonReturnLabel,
        ),
      ),
    );
  }
}

/// Tata letak kolom bersama header dan baris supaya selalu sejajar.
class _AssetTableRow extends StatelessWidget {
  const _AssetTableRow({
    required this.code,
    required this.cost,
    required this.value,
    required this.profitLoss,
  });

  final Widget code;
  final Widget cost;
  final Widget value;
  final Widget profitLoss;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.xl,
        vertical: AppSpacing.sm,
      ),
      child: Row(
        children: [
          Expanded(flex: 5, child: code),
          const SizedBox(width: AppSpacing.sm),
          Expanded(flex: 6, child: cost),
          const SizedBox(width: AppSpacing.sm),
          Expanded(flex: 6, child: value),
          const SizedBox(width: AppSpacing.sm),
          Expanded(flex: 6, child: profitLoss),
        ],
      ),
    );
  }
}

class _Cell extends StatelessWidget {
  const _Cell({
    required this.primary,
    required this.secondary,
    this.tertiary,
    this.crossAxisAlignment = CrossAxisAlignment.start,
  });

  /// Sel angka rata kanan. Angka mengecil seperlunya (tidak pernah
  /// terpotong) di layar sempit atau skala teks besar.
  factory _Cell.number({
    required String primary,
    required String secondary,
    required TextStyle? primaryStyle,
    required TextStyle? secondaryStyle,
    String? tertiary,
    TextStyle? tertiaryStyle,
    bool toggleBalanceOnTap = false,
  }) {
    Widget fit(String text, TextStyle? style) => FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerRight,
      child: Text(text, style: style, maxLines: 1),
    );

    final primaryWidget = fit(primary, primaryStyle);

    return _Cell(
      crossAxisAlignment: CrossAxisAlignment.end,
      primary: toggleBalanceOnTap
          ? BalanceVisibilityTap(child: primaryWidget)
          : primaryWidget,
      secondary: fit(secondary, secondaryStyle),
      tertiary: tertiary == null ? null : fit(tertiary, tertiaryStyle),
    );
  }

  final Widget primary;
  final Widget secondary;

  /// Baris ketiga opsional (jumlah, harga rata-rata, perubahan 24 jam).
  final Widget? tertiary;
  final CrossAxisAlignment crossAxisAlignment;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: crossAxisAlignment,
      mainAxisSize: MainAxisSize.min,
      children: [
        primary,
        const SizedBox(height: AppSpacing.xs),
        secondary,
        if (tertiary != null) ...[
          const SizedBox(height: AppSpacing.xs),
          tertiary!,
        ],
      ],
    );
  }
}
