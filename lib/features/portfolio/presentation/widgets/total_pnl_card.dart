import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sararia_portfolio/core/theme/app_spacing.dart';
import 'package:sararia_portfolio/core/utils/currency_formatter.dart';
import 'package:sararia_portfolio/core/utils/percentage_formatter.dart';
import 'package:sararia_portfolio/core/utils/profit_loss_formatter.dart';
import 'package:sararia_portfolio/features/portfolio/data/portfolio_overview.dart';
import 'package:sararia_portfolio/features/portfolio/providers/hide_balance_provider.dart';
import 'package:sararia_portfolio/l10n/app_localizations.dart';
import 'package:sararia_portfolio/l10n/l10n_extensions.dart';
import 'package:sararia_portfolio/shared/widgets/app_card.dart';

/// Kartu "Total untung/rugi" di Beranda. Rincian (Belum terealisasi,
/// Terealisasi, Dividen) tertutup secara bawaan; baris bernilai 0
/// disembunyikan, dan tanda panah hanya muncul bila ada dua baris atau
/// lebih.
class TotalPnlCard extends ConsumerStatefulWidget {
  const TotalPnlCard({required this.pnl, super.key});

  final TotalPnl pnl;

  @override
  ConsumerState<TotalPnlCard> createState() => _TotalPnlCardState();
}

class _TotalPnlCardState extends ConsumerState<TotalPnlCard> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final hide = ref.watch(hideBalanceProvider);
    final pnl = widget.pnl;
    final parts = pnl.parts;
    final expandable = parts.length >= 2;
    final percent = pnl.percent;
    final color = profitLossColorOf(context, pnl.total);

    String money(double value) =>
        hide ? maskedBalance : formatSignedCurrency(value);

    final header = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                l10n.totalPnlTitle,
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            Text(
              money(pnl.total),
              style: theme.textTheme.titleMedium?.copyWith(
                color: color,
                fontWeight: FontWeight.w600,
              ),
            ),
            if (expandable)
              Padding(
                padding: const EdgeInsets.only(left: AppSpacing.xs),
                child: Icon(
                  _expanded ? Icons.expand_less : Icons.expand_more,
                  semanticLabel: _expanded
                      ? l10n.totalPnlCollapseTooltip
                      : l10n.totalPnlExpandTooltip,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.xs),
        Row(
          children: [
            Expanded(
              child: Text(
                l10n.totalPnlCapital(
                  hide ? maskedBalance : formatCurrency(pnl.totalBought),
                ),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
            if (percent != null)
              Text(
                formatSignedPercentage(percent),
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: color,
                  fontWeight: FontWeight.w500,
                ),
              ),
          ],
        ),
      ],
    );

    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (expandable)
            InkWell(
              onTap: () => setState(() => _expanded = !_expanded),
              child: header,
            )
          else
            header,
          if (expandable && _expanded) ...[
            const Divider(height: AppSpacing.xl),
            for (final part in parts)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        _partLabel(l10n, part.part),
                        style: theme.textTheme.bodyMedium,
                      ),
                    ),
                    Text(
                      money(part.amount),
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: profitLossColorOf(context, part.amount),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ],
      ),
    );
  }

  String _partLabel(AppLocalizations l10n, PnlPart part) => switch (part) {
    PnlPart.unrealized => l10n.pnlUnrealizedLabel,
    PnlPart.realized => l10n.pnlRealizedLabel,
    PnlPart.dividends => l10n.pnlDividendsLabel,
  };
}
