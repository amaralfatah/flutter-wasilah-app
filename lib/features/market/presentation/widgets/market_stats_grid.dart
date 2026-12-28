import 'package:flutter/material.dart';
import 'package:sararia_portfolio/core/theme/app_spacing.dart';
import 'package:sararia_portfolio/core/utils/currency_formatter.dart';
import 'package:sararia_portfolio/features/market/data/models/market_quote.dart';
import 'package:sararia_portfolio/l10n/l10n_extensions.dart';
import 'package:sararia_portfolio/shared/widgets/app_card.dart';
import 'package:sararia_portfolio/shared/widgets/metric_row.dart';

/// Section "Data Perdagangan" ala Stockbit: kotak bergaris berisi statistik
/// perdagangan dari `meta` Yahoo (tertinggi/terendah hari, 52 minggu, volume,
/// penutupan sebelumnya). Hanya statistik yang ada nilainya yang tampil;
/// bila quote datang dari cache (semua null), section tidak dirender.
class MarketStatsGrid extends StatelessWidget {
  const MarketStatsGrid({required this.quote, super.key});

  final MarketQuote quote;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final currency = quote.currency;

    final entries = <(String, String)>[
      if (quote.previousClose case final value?)
        (l10n.statPrevClose, formatPrice(value, currency)),
      if (quote.dayHigh case final value?)
        (l10n.statDayHigh, formatPrice(value, currency)),
      if (quote.dayLow case final value?)
        (l10n.statDayLow, formatPrice(value, currency)),
      if (quote.fiftyTwoWeekHigh case final value?)
        (l10n.statFiftyTwoWeekHigh, formatPrice(value, currency)),
      if (quote.fiftyTwoWeekLow case final value?)
        (l10n.statFiftyTwoWeekLow, formatPrice(value, currency)),
      if (quote.volume case final value?)
        (l10n.statVolume, formatQuantity(value)),
    ];

    if (entries.isEmpty) {
      return const SizedBox.shrink();
    }

    // Kotak bergaris ala "Intraday" Stockbit: judul kecil tebal, lalu baris
    // label di kiri dan angka di kanan.
    return AppCard(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.sm,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l10n.marketStatsTitle,
            style: Theme.of(context).textTheme.titleSmall,
          ),
          const SizedBox(height: AppSpacing.xs),
          for (final (label, value) in entries)
            MetricRow(label: label, value: value),
        ],
      ),
    );
  }
}
