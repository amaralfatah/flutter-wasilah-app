import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sararia_portfolio/core/storage/preferences_service.dart';
import 'package:sararia_portfolio/features/market/data/models/market_quote.dart';
import 'package:sararia_portfolio/features/market/providers/market_providers.dart';
import 'package:sararia_portfolio/features/portfolio/data/models/portfolio_position.dart';
import 'package:sararia_portfolio/features/portfolio/presentation/widgets/holding_metrics_list.dart';
import 'package:sararia_portfolio/features/portfolio/providers/hide_balance_provider.dart';
import 'package:sararia_portfolio/l10n/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../helpers/mock_portfolio_repository.dart';

/// BTC dibeli di exchange rupiah: harga beli tersimpan IDR, harga pasar
/// BTC-USD. Kurs 16.000.
Future<PortfolioPosition> _btcBoughtInIdr(WidgetTester tester) async {
  final repository = MockPortfolioRepository(simulatedDelay: Duration.zero);
  final stored = (await tester.runAsync(
    () => repository.getPositionByAssetId('btc'),
  ))!;
  return stored.copyWith(
    asset: stored.asset.copyWith(marketSymbol: 'BTC-USD'),
    holding: stored.holding.copyWith(
      quantity: 0.01,
      avgBuyPrice: 1600000000,
      priceCurrency: 'IDR',
      totalCost: 16000000,
      currentValue: 17600000,
    ),
  );
}

Future<SharedPreferences> _pump(
  WidgetTester tester,
  PortfolioPosition position, {
  bool hideBalance = false,
}) async {
  SharedPreferences.setMockInitialValues({'hide_balance': hideBalance});
  final preferences = await SharedPreferences.getInstance();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(preferences),
        fxRateToIdrProvider.overrideWith(
          (ref, currency) => Stream.value(currency == 'IDR' ? 1 : 16000),
        ),
        marketQuoteProvider.overrideWith(
          (ref, symbol) => Stream.value((
            quote: MarketQuote(
              symbol: symbol,
              currency: 'USD',
              price: 110000,
              marketTime: DateTime.now(),
              fetchedAt: DateTime.now(),
            ),
            oneDaySeries: null,
            isStale: false,
          )),
        ),
      ],
      child: MaterialApp(
        locale: const Locale('id'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: SingleChildScrollView(
            child: HoldingMetricsList(position: position),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return preferences;
}

void main() {
  testWidgets('shows IDR by default when the avg was entered in IDR', (
    tester,
  ) async {
    await _pump(tester, await _btcBoughtInIdr(tester));

    expect(find.text('Tampilkan dalam'), findsOneWidget);
    expect(find.text('Rp1.600.000.000,00'), findsOneWidget);
    expect(find.text('1.760.000.000'), findsOneWidget);
    expect(find.text('16.000.000'), findsOneWidget);
    expect(find.text('+1.600.000'), findsOneWidget);
  });

  testWidgets('switching to USD converts every amount and is remembered', (
    tester,
  ) async {
    final preferences = await _pump(tester, await _btcBoughtInIdr(tester));

    await tester.tap(find.text('USD'));
    await tester.pumpAndSettle();

    expect(find.text(r'$100,000.00'), findsOneWidget);
    expect(find.text(r'$110,000.00'), findsOneWidget);
    expect(find.text(r'$1,000.00'), findsOneWidget);
    expect(find.text(r'$1,100.00'), findsOneWidget);
    expect(find.text(r'+$100.00'), findsOneWidget);
    expect(
      find.text('Dihitung dengan kurs hari ini, 1 USD = Rp16.000'),
      findsOneWidget,
    );
    expect(preferences.getString('display_currency_btc'), 'USD');
  });

  testWidgets('IDR-only assets show no currency choice', (tester) async {
    final position = await _btcBoughtInIdr(tester);
    await _pump(
      tester,
      position.copyWith(asset: position.asset.copyWith(marketSymbol: null)),
    );

    expect(find.text('Tampilkan dalam'), findsNothing);
  });

  testWidgets(
    'hide balance masks quantity and nominals while keeping prices and return',
    (tester) async {
      await _pump(tester, await _btcBoughtInIdr(tester), hideBalance: true);

      // Jumlah unit, modal, nilai saat ini, dan nominal untung/rugi disensor.
      expect(find.text('0,01'), findsNothing);
      expect(find.text('16.000.000'), findsNothing);
      expect(find.text('17.600.000'), findsNothing);
      expect(find.text('+1.600.000'), findsNothing);
      expect(find.text(maskedBalance), findsNWidgets(4));

      // Harga rata-rata, harga pasar per unit, dan persen return tetap tampil.
      expect(find.text('Rp1.600.000.000,00'), findsOneWidget);
      expect(find.text('1.760.000.000'), findsOneWidget);
      expect(find.text('+10,00%'), findsOneWidget);
    },
  );
}
