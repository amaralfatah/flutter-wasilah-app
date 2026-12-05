import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sararia_portfolio/core/theme/app_spacing.dart';
import 'package:sararia_portfolio/core/utils/currency_formatter.dart';
import 'package:sararia_portfolio/core/utils/profit_loss_formatter.dart';
import 'package:sararia_portfolio/features/portfolio/data/portfolio_overview.dart';
import 'package:sararia_portfolio/features/portfolio/providers/hide_balance_provider.dart';
import 'package:sararia_portfolio/l10n/l10n_extensions.dart';
import 'package:sararia_portfolio/shared/widgets/balance_visibility_tap.dart';
import 'package:sararia_portfolio/shared/widgets/see_all_link.dart';

/// Bagian "Rincian" di tengah Beranda: judul dengan tautan ke halaman
/// return, lalu dua kotak berbingkai tipis yang masing-masing berakhir di
/// totalnya:
/// - nilai portofolio: Kas (bila ada) + Nilai aset (aset yang masih
///   dipegang, dengan modalnya sebagai keterangan) = Total, sama dengan
///   angka di header;
/// - untung/rugi: Belum terealisasi + Terealisasi + Dividen = Total
///   untung/rugi, sama dengan All time.
/// Hanya tampil bila [pnl] ada dan sudah ada pembelian.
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
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: kMinInteractiveDimension,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    l10n.dashboardProfitLossLabel,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                if (onOpenReturns != null)
                  SeeAllLink(
                    label: l10n.returnsLinkLabel,
                    onTap: onOpenReturns,
                  ),
              ],
            ),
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
    String signed(double v) => hide ? maskedBalance : formatSignedCurrency(v);

    // Nol tetap netral; hijau/merah hanya untuk untung atau rugi.
    Color? colorOf(double v) => v == 0 ? null : profitLossColorOf(context, v);
    // Tanpa persen: satu-satunya persen return di Beranda ada di bawah
    // Nilai portofolio.
    final unrealizedText = signed(p.unrealized);
    final total = p.cash + p.costHeld + p.unrealized;

    final value = _frame(theme, [
      if (p.cash != 0)
        _PnlRow(
          label: l10n.pnlCashLabel,
          value: hide ? maskedBalance : formatCurrency(p.cash),
        ),
      // Modal hanya keterangan: yang dijumlah ke Total adalah nilai sekarang.
      _PnlRow(
        label: l10n.pnlHoldingsValueLabel,
        value: hide ? maskedBalance : formatCurrency(p.costHeld + p.unrealized),
        caption: l10n.pnlCostCaption(
          hide ? maskedBalance : formatCurrency(p.costHeld),
        ),
      ),
      _PnlRow(
        label: l10n.pnlTotalLabel,
        value: hide ? maskedBalance : formatCurrency(total),
        emphasized: true,
      ),
    ]);
    // Untung/rugi punya totalnya sendiri; Terealisasi dan Dividen sudah ada
    // di dalam Kas, jadi tidak ikut menjumlah nilai portofolio.
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        value,
        const SizedBox(height: AppSpacing.md),
        _frame(theme, [
          _PnlRow(
            label: l10n.pnlUnrealizedLabel,
            value: unrealizedText,
            valueColor: colorOf(p.unrealized),
          ),
          if (p.realized != 0)
            _PnlRow(
              label: l10n.pnlRealizedLabel,
              value: signed(p.realized),
              valueColor: colorOf(p.realized),
            ),
          if (p.dividends != 0)
            _PnlRow(
              label: l10n.pnlDividendsLabel,
              value: signed(p.dividends),
              valueColor: colorOf(p.dividends),
            ),
          _PnlRow(
            label: l10n.pnlGainLossTotalLabel,
            value: signed(p.total),
            valueColor: colorOf(p.total),
            emphasized: true,
          ),
        ]),
      ],
    );
  }

  /// Kotak berbingkai tipis; satu angka per baris, dipisah garis.
  Widget _frame(ThemeData theme, List<Widget> rows) => Container(
    margin: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
    clipBehavior: Clip.antiAlias,
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(8),
      border: Border.all(color: theme.colorScheme.outlineVariant),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (i, row) in rows.indexed) ...[
          if (i > 0) const Divider(height: 1),
          row,
        ],
      ],
    ),
  );
}

/// Satu baris kotak: label di kiri, nilai tebal di kanan. Nilai uang bisa
/// disembunyikan lewat ketukan ([BalanceVisibilityTap]).
class _PnlRow extends StatelessWidget {
  const _PnlRow({
    required this.label,
    required this.value,
    this.valueColor,
    this.emphasized = false,
    this.caption,
  });

  final String label;

  /// Keterangan kecil di bawah label, tidak ikut dijumlah.
  final String? caption;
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
          if (caption == null)
            Text(label, style: labelStyle)
          else
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: labelStyle),
                Text(
                  caption!,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Align(alignment: Alignment.centerRight, child: valueText),
          ),
        ],
      ),
    );
  }
}
