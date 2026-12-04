import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sararia_portfolio/core/theme/app_spacing.dart';
import 'package:sararia_portfolio/core/utils/currency_formatter.dart';
import 'package:sararia_portfolio/core/utils/percentage_formatter.dart';
import 'package:sararia_portfolio/core/utils/profit_loss_formatter.dart';
import 'package:sararia_portfolio/features/portfolio/data/portfolio_overview.dart';
import 'package:sararia_portfolio/features/portfolio/providers/hide_balance_provider.dart';
import 'package:sararia_portfolio/l10n/l10n_extensions.dart';
import 'package:sararia_portfolio/shared/widgets/balance_visibility_tap.dart';

/// Bagian "Untung/rugi" di tengah Beranda, ala blok "Foreign Flow" di aplikasi
/// saham: judul dengan tautan ke halaman return, lalu kotak berbingkai tipis
/// berisi baris Modal, Belum terealisasi, Terealisasi, Dividen, lalu total
/// Untung/rugi. Kotak hanya tampil bila [pnl] ada dan sudah ada pembelian.
class TotalPnlMetrics extends ConsumerWidget {
  const TotalPnlMetrics({required this.pnl, this.onOpenReturns, super.key});

  final TotalPnl? pnl;
  final VoidCallback? onOpenReturns;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final hide = ref.watch(hideBalanceProvider);
    final data = pnl;
    final showBox = data != null && data.totalBought > 0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.xl,
            AppSpacing.lg,
            AppSpacing.xl,
            AppSpacing.md,
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  l10n.dashboardProfitLossLabel,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              if (onOpenReturns != null)
                InkWell(
                  onTap: onOpenReturns,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        l10n.returnsLinkLabel,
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
        ),
        if (showBox) _box(context, data, hide),
        if (showBox) const SizedBox(height: AppSpacing.lg),
      ],
    );
  }

  Widget _box(BuildContext context, TotalPnl p, bool hide) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final percent = p.percent;

    String signed(double v) => hide ? maskedBalance : formatSignedCurrency(v);

    // Nol tetap netral; hijau/merah hanya untuk untung atau rugi.
    Color? colorOf(double v) => v == 0 ? null : profitLossColorOf(context, v);
    final totalText = percent == null
        ? signed(p.total)
        : '${signed(p.total)} (${formatSignedPercentage(percent)})';

    // Satu angka per baris, label netral, ukuran seragam; total di baris
    // terakhir sebagai hasil penjumlahan rincian di atasnya.
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: theme.colorScheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _PnlRow(
            label: l10n.pnlCapitalLabel,
            value: hide ? maskedBalance : formatCurrency(p.totalBought),
          ),
          const Divider(height: 1),
          // Rincian bernilai 0 disembunyikan. Bila hanya ada untung/rugi
          // belum terealisasi, angkanya sama dengan total, jadi cukup total.
          for (final (label, amount) in [
            if (p.unrealized != p.total)
              (l10n.pnlUnrealizedLabel, p.unrealized),
            (l10n.pnlRealizedLabel, p.realized),
            (l10n.pnlDividendsLabel, p.dividends),
          ])
            if (amount != 0) ...[
              _PnlRow(
                label: label,
                value: signed(amount),
                valueColor: colorOf(amount),
              ),
              const Divider(height: 1),
            ],
          // "Total", bukan "Untung/rugi": judul bagian sudah menyebutnya.
          _PnlRow(
            label: l10n.pnlTotalLabel,
            value: totalText,
            valueColor: colorOf(p.total),
            emphasized: true,
          ),
        ],
      ),
    );
  }
}

/// Satu baris kotak: label di kiri, nilai tebal di kanan. Nilai uang bisa
/// disembunyikan lewat ketukan ([BalanceVisibilityTap]).
class _PnlRow extends StatelessWidget {
  const _PnlRow({
    required this.label,
    required this.value,
    this.valueColor,
    this.emphasized = false,
  });

  final String label;
  final String value;
  final Color? valueColor;

  /// Baris total: label ikut tebal.
  final bool emphasized;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final labelStyle = theme.textTheme.bodyMedium?.copyWith(
      color: emphasized
          ? theme.colorScheme.onSurface
          : theme.colorScheme.onSurfaceVariant,
      fontWeight: emphasized ? FontWeight.w600 : FontWeight.w400,
    );
    final valueStyle = theme.textTheme.bodyMedium?.copyWith(
      color: valueColor,
      fontWeight: FontWeight.w600,
    );

    final valueText = BalanceVisibilityTap(
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerRight,
        child: Text(value, style: valueStyle, maxLines: 1),
      ),
    );

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.md,
      ),
      child: Row(
        children: [
          Text(label, style: labelStyle),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Align(alignment: Alignment.centerRight, child: valueText),
          ),
        ],
      ),
    );
  }
}
