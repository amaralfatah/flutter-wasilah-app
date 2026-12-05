import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sararia_portfolio/core/theme/app_spacing.dart';
import 'package:sararia_portfolio/core/utils/currency_formatter.dart';
import 'package:sararia_portfolio/core/utils/date_formatter.dart';
import 'package:sararia_portfolio/core/utils/percentage_formatter.dart';
import 'package:sararia_portfolio/core/utils/profit_loss_formatter.dart';
import 'package:sararia_portfolio/features/market/providers/market_providers.dart';
import 'package:sararia_portfolio/features/portfolio/data/market_valuation.dart';
import 'package:sararia_portfolio/features/portfolio/data/models/asset.dart';
import 'package:sararia_portfolio/features/portfolio/data/models/portfolio_position.dart';
import 'package:sararia_portfolio/features/portfolio/presentation/widgets/currency_picker.dart';
import 'package:sararia_portfolio/features/portfolio/providers/display_currency_provider.dart';
import 'package:sararia_portfolio/features/portfolio/providers/hide_balance_provider.dart';
import 'package:sararia_portfolio/l10n/l10n_extensions.dart';
import 'package:sararia_portfolio/shared/widgets/app_card.dart';
import 'package:sararia_portfolio/shared/widgets/balance_visibility_tap.dart';

/// Kartu metrik holding ala "Portfolio Detail" Stockbit: baris label di
/// kiri dan angka di kanan tanpa garis pemisah — unit, harga rata-rata,
/// harga kini, modal, nilai pasar, potensi untung/rugi, dan persentasenya.
///
/// Aset yang bersinggungan dengan USD (mis. BTC yang dibeli di exchange
/// rupiah) bisa ditampilkan dalam IDR atau USD; pilihannya diingat per aset
/// dan konversinya memakai kurs hari ini.
class HoldingMetricsList extends ConsumerWidget {
  const HoldingMetricsList({required this.position, super.key});

  final PortfolioPosition position;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final position = this.position;
    final isCash = position.asset.category == AssetCategory.cash;
    // Sudah terjual habis: hanya untung terealisasi dan dividen yang berarti.
    final isSold = (position.quantity ?? 1) <= 0;
    final realized = position.holding.realizedPnl;
    final dividends = position.holding.dividends;
    final quote = switch (position.asset.marketSymbol) {
      final symbol? when !isSold =>
        ref.watch(marketQuoteProvider(symbol)).valueOrNull,
      _ => null,
    }?.quote;
    final totalCost = position.totalCost;
    final profitLoss = position.profitLoss;
    final hide = ref.watch(hideBalanceProvider);

    final storedCurrency = position.effectivePriceCurrency;
    final quoteCurrency = quote?.currency.toUpperCase();
    final offersUsd =
        !isCash && (storedCurrency == 'USD' || quoteCurrency == 'USD');
    final usdRate = offersUsd
        ? ref.watch(fxRateToIdrProvider('USD')).valueOrNull
        : null;
    // `null`: tanpa pilihan mata uang, angka tampil seperti tersimpan.
    final display = usdRate == null
        ? null
        : ref.watch(displayCurrencyProvider(position.id)) ??
              (storedCurrency == 'USD' ? 'USD' : 'IDR');
    double? rateOf(String? currency) => switch (currency) {
      'IDR' => 1,
      'USD' => usdRate,
      _ => null,
    };

    // Harga per unit ke mata uang tampilan; `null` bila
    // tidak bisa dikonversi.
    double? convertPrice(double price, String? currency) {
      final from = rateOf(currency);
      final to = rateOf(display);
      return from == null || to == null ? null : price * from / to;
    }

    // Aset berharga USD: modal USD sesuai yang dibayar (harga rata-rata x
    // jumlah), bukan modal rupiah dibagi kurs hari ini, supaya untung/rugi
    // USD tidak tercampur naik-turun rupiah.
    final usdCost =
        display == 'USD' && storedCurrency == 'USD' && usdRate != null
        ? switch ((position.avgBuyPrice, position.quantity)) {
            (final avg?, final qty?) when !isCash =>
              avg * qty * lotToShareFactor(position.asset.marketSymbol),
            _ => null,
          }
        : null;
    final usdPnl = usdCost == null
        ? null
        : position.currentValue / usdRate! - usdCost;
    final shownPnl = usdPnl ?? profitLoss;
    final shownColor = shownPnl == null
        ? null
        : profitLossColorOf(context, shownPnl);
    final shownPercent = usdCost != null && usdCost > 0
        ? usdPnl! / usdCost * 100
        : position.profitLossPercentage;

    // Modal, nilai, dan untung/rugi tersimpan dalam IDR.
    String money(double idr, {bool signed = false}) {
      if (hide) {
        return maskedBalance;
      }
      if (display == 'USD' && usdRate != null) {
        return signed
            ? formatSignedPrice(idr / usdRate, 'USD')
            : formatPrice(idr / usdRate, 'USD');
      }
      return signed ? formatSignedNumber(idr) : formatNumber(idr);
    }

    return AppCard(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.sm,
      ),
      child: Column(
        children: [
          if (display != null)
            _CurrencyToggle(
              value: display,
              onChanged: (currency) => ref
                  .read(displayCurrencyProvider(position.id).notifier)
                  .select(currency),
            ),
          if (position.quantity case final quantity? when !isSold)
            _MetricRow(
              label: l10n.quantityLabel,
              value: hide ? maskedBalance : formatQuantity(quantity),
              toggleBalanceOnTap: true,
            ),
          if (position.avgBuyPrice case final avgBuyPrice? when !isSold)
            _MetricRow(
              label: l10n.avgBuyPriceLabel,
              value: switch (convertPrice(avgBuyPrice, storedCurrency)) {
                final converted? => formatAvgPrice(converted, display!),
                null => formatAvgPrice(avgBuyPrice, storedCurrency),
              },
            ),
          if (quote != null)
            _MetricRow(
              label: l10n.assetTableCurrentPriceHeader,
              value: switch (convertPrice(quote.price, quoteCurrency)) {
                final converted? => formatPrice(converted, display!),
                null => formatPrice(quote.price, quote.currency),
              },
              valueColor: switch (quote.change) {
                final change? when change != 0 => profitLossColorOf(
                  context,
                  change,
                ),
                _ => null,
              },
            ),
          // Kas tak untung/rugi (modal = nilai), jadi modal & untung/rugi
          // hanya mengulang nilai.
          if (totalCost != null && !isCash && !isSold)
            _MetricRow(
              label: l10n.totalCostLabel,
              value: usdCost == null
                  ? money(totalCost)
                  : hide
                  ? maskedBalance
                  : formatPrice(usdCost, 'USD'),
              toggleBalanceOnTap: true,
            ),
          if (!isSold)
            _MetricRow(
              label: l10n.commonCurrentValueLabel,
              value: money(position.currentValue),
              toggleBalanceOnTap: true,
            ),
          if (profitLoss != null &&
              totalCost != null &&
              !isCash &&
              !isSold) ...[
            _MetricRow(
              label: profitLossLabel(context, shownPnl!),
              value: usdPnl == null
                  ? money(profitLoss, signed: true)
                  : hide
                  ? maskedBalance
                  : formatSignedPrice(usdPnl, 'USD'),
              valueColor: shownColor,
              toggleBalanceOnTap: true,
            ),
            if (shownPercent case final percentage?)
              _MetricRow(
                label: l10n.commonReturnLabel,
                value: formatSignedPercentage(percentage),
                valueColor: shownColor,
              ),
          ],
          if (realized != 0)
            _MetricRow(
              label: l10n.realizedPnlLabel,
              value: money(realized, signed: true),
              valueColor: profitLossColorOf(context, realized),
              toggleBalanceOnTap: true,
            ),
          if (dividends != 0)
            _MetricRow(
              label: l10n.dividendsReceivedLabel,
              value: money(dividends, signed: true),
              valueColor: profitLossColorOf(context, dividends),
              toggleBalanceOnTap: true,
            ),
          _MetricRow(
            label: l10n.lastUpdatedLabel,
            value: formatShortDate(
              position.marketPriceAt ?? position.lastUpdatedAt,
              Localizations.localeOf(context),
            ),
          ),
          if (usdRate != null)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
              child: Text(
                l10n.convertedAtTodayRateNote('USD', formatCurrency(usdRate)),
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Baris "Tampilkan dalam" dengan chip IDR dan USD di puncak kartu metrik.
class _CurrencyToggle extends StatelessWidget {
  const _CurrencyToggle({required this.value, required this.onChanged});

  final String value;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      child: Row(
        children: [
          Expanded(
            child: Text(
              context.l10n.displayCurrencyLabel,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          for (final currency in updateValueCurrencies) ...[
            const SizedBox(width: AppSpacing.sm),
            ChoiceChip(
              visualDensity: VisualDensity.standard,
              label: Text(currency),
              selected: currency == value,
              onSelected: (_) => onChanged(currency),
            ),
          ],
        ],
      ),
    );
  }
}

class _MetricRow extends StatelessWidget {
  const _MetricRow({
    required this.label,
    required this.value,
    this.valueColor,
    this.toggleBalanceOnTap = false,
  });

  final String label;
  final String value;
  final Color? valueColor;
  final bool toggleBalanceOnTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final valueWidget = Text(
      value,
      textAlign: TextAlign.end,
      style: textTheme.bodyMedium?.copyWith(color: valueColor),
    );

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      child: Row(
        children: [
          Expanded(child: Text(label, style: textTheme.bodyMedium)),
          const SizedBox(width: AppSpacing.md),
          if (toggleBalanceOnTap)
            BalanceVisibilityTap(child: valueWidget)
          else
            valueWidget,
        ],
      ),
    );
  }
}
