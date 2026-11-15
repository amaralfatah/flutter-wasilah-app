import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_wasilah_app/core/storage/preferences_service.dart';
import 'package:flutter_wasilah_app/features/market/providers/market_providers.dart';
import 'package:flutter_wasilah_app/features/portfolio/data/repository/portfolio_repository.dart';
import 'package:flutter_wasilah_app/features/portfolio/presentation/pages/portfolio_page.dart';
import 'package:flutter_wasilah_app/features/portfolio/presentation/widgets/asset_list_item.dart';
import 'package:flutter_wasilah_app/features/portfolio/providers/portfolio_providers.dart';
import 'package:flutter_wasilah_app/l10n/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../helpers/mock_portfolio_repository.dart';

Future<void> _pumpPage(
  WidgetTester tester,
  MarketValueRecords records, {
  bool hideSmallHoldings = false,
  double usdRate = 16000,
}) async {
  SharedPreferences.setMockInitialValues({
    'hide_small_holdings': hideSmallHoldings,
  });
  final preferences = await SharedPreferences.getInstance();
  final repository = MockPortfolioRepository(simulatedDelay: Duration.zero);
  return tester.pumpWidget(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(preferences),
        fxRateToIdrProvider.overrideWith((ref, currency) async => usdRate),
        portfolioRepositoryProvider.overrideWithValue(repository),
        assetRepositoryProvider.overrideWithValue(repository),
        marketValueRecordsProvider.overrideWithValue(records),
      ],
      child: const MaterialApp(
        locale: Locale('id'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: PortfolioPage(),
      ),
    ),
  );
}

void main() {
  testWidgets('record dialog says how many stale holdings are excluded', (
    tester,
  ) async {
    await _pumpPage(tester, (
      records: const [
        (assetId: 'btc', totalValue: 1000, fxCurrency: null, fxRate: null),
      ],
      staleCount: 2,
    ));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Catat nilai pasar'));
    await tester.pumpAndSettle();

    expect(
      find.textContaining(
        '2 aset belum punya harga terkini (offline atau gagal dimuat)',
      ),
      findsOneWidget,
    );
  });

  testWidgets('record action is hidden when every price is stale', (
    tester,
  ) async {
    await _pumpPage(tester, (records: const [], staleCount: 3));
    await tester.pumpAndSettle();

    expect(find.byTooltip('Catat nilai pasar'), findsNothing);
  });

  group('hide holdings under 1 USD', () {
    // Kurs dibuat besar supaya holding mock termurah (Kas, Rp6,6 jt) jatuh
    // di bawah 1 USD.
    const usdRate = 7000000.0;
    // "Kas" juga label chip kategori, jadi cari di baris aset saja.
    Finder holdingRow(String name) => find.descendant(
      of: find.byType(AssetListItem),
      matching: find.text(name),
    );
    const noRecords = (records: <AssetValueRecord>[], staleCount: 0);

    testWidgets('hides small holdings when the setting is on', (tester) async {
      await _pumpPage(
        tester,
        noRecords,
        hideSmallHoldings: true,
        usdRate: usdRate,
      );
      await tester.pumpAndSettle();

      expect(holdingRow('Kas'), findsNothing);
      expect(holdingRow('Bitcoin'), findsOneWidget);
    });

    testWidgets('shows every holding when the setting is off', (tester) async {
      await _pumpPage(tester, noRecords, usdRate: usdRate);
      await tester.pumpAndSettle();

      expect(holdingRow('Kas'), findsOneWidget);
    });
  });
}
