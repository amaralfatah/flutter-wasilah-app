import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sararia_portfolio/core/theme/app_spacing.dart';
import 'package:sararia_portfolio/core/utils/currency_formatter.dart';
import 'package:sararia_portfolio/core/utils/percentage_formatter.dart';
import 'package:sararia_portfolio/core/utils/profit_loss_formatter.dart';
import 'package:sararia_portfolio/features/portfolio/data/models/portfolio_position.dart';
import 'package:sararia_portfolio/features/portfolio/providers/hide_balance_provider.dart';
import 'package:sararia_portfolio/l10n/l10n_extensions.dart';
import 'package:sararia_portfolio/shared/widgets/balance_visibility_tap.dart';

/// Judul kolom tabel aset di Beranda: Aset, Nilai, Untung/rugi.
class DashboardAssetTableHeader extends StatelessWidget {
  const DashboardAssetTableHeader({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final style = Theme.of(context).textTheme.labelMedium?.copyWith(
      color: Theme.of(context).colorScheme.onSurface,
      fontWeight: FontWeight.w500,
    );

    Widget cell(String text, {bool end = true}) => Align(
      alignment: end ? Alignment.centerRight : Alignment.centerLeft,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(text, style: style, maxLines: 1),
      ),
    );

    return ExcludeSemantics(
      child: _TableRow(
        asset: cell(l10n.dashboardAssetsHeader, end: false),
        value: cell(l10n.assetTableValueHeader),
        profitLoss: cell(l10n.dashboardProfitLossLabel),
      ),
    );
  }
}

/// Satu baris aset di Beranda: kode dan nama, nilai, lalu persen
/// untung/rugi yang belum terealisasi.
class DashboardAssetRow extends ConsumerWidget {
  const DashboardAssetRow({required this.asset, super.key, this.onTap});

  final PortfolioPosition asset;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final hide = ref.watch(hideBalanceProvider);
    final primary = textTheme.bodyMedium?.copyWith(fontSize: 13);
    final caption = textTheme.bodySmall?.copyWith(
      color: colorScheme.onSurfaceVariant,
    );
    final profitLoss = asset.profitLoss;
    final percentage = asset.profitLossPercentage;
    final color = profitLoss == null
        ? null
        : profitLossColorOf(context, profitLoss);

    Widget fit(String text, TextStyle? style) => FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerRight,
      child: Text(text, style: style, maxLines: 1),
    );

    return InkWell(
      onTap: onTap,
      child: _TableRow(
        asset: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              asset.code,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: textTheme.titleSmall?.copyWith(
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              asset.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: caption,
            ),
          ],
        ),
        value: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          mainAxisSize: MainAxisSize.min,
          children: [
            BalanceVisibilityTap(
              child: fit(
                hide ? maskedBalance : formatNumber(asset.currentValue),
                primary,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            fit(formatPercentage(asset.allocationPercentage), caption),
          ],
        ),
        profitLoss: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          mainAxisSize: MainAxisSize.min,
          children: [
            fit(
              percentage == null ? '-' : formatSignedPercentage(percentage),
              primary?.copyWith(color: color, fontWeight: FontWeight.w500),
            ),
            const SizedBox(height: AppSpacing.xs),
            fit(
              profitLoss == null
                  ? '-'
                  : (hide ? maskedBalance : formatSignedNumber(profitLoss)),
              caption?.copyWith(color: color),
            ),
          ],
        ),
      ),
    );
  }
}

class _TableRow extends StatelessWidget {
  const _TableRow({
    required this.asset,
    required this.value,
    required this.profitLoss,
  });

  final Widget asset;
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
          Expanded(flex: 5, child: asset),
          const SizedBox(width: AppSpacing.sm),
          Expanded(flex: 5, child: value),
          const SizedBox(width: AppSpacing.sm),
          Expanded(flex: 4, child: profitLoss),
        ],
      ),
    );
  }
}
