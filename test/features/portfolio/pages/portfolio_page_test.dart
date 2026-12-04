import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sararia_portfolio/core/storage/preferences_service.dart';
import 'package:sararia_portfolio/features/market/providers/market_providers.dart';
import 'package:sararia_portfolio/features/portfolio/presentation/pages/portfolio_page.dart';
import 'package:sararia_portfolio/features/portfolio/presentation/widgets/asset_list_item.dart';
import 'package:sararia_portfolio/features/portfolio/providers/portfolio_providers.dart';
import 'package:sararia_portfolio/l10n/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../helpers/mock_portfolio_repository.dart';

Future<void> _pumpPage(
  WidgetTester tester, {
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
  testWidgets('has no record-value button or add button', (tester) async {
    await _pumpPage(tester);
    await tester.pumpAndSettle();

    expect(find.byTooltip('Catat nilai pasar'), findsNothing);
    expect(find.byType(FloatingActionButton), findsNothing);
    expect(find.textContaining('belum dicatat bulan ini'), findsNothing);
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

    testWidgets('hides small holdings when the setting is on', (tester) async {
      await _pumpPage(tester, hideSmallHoldings: true, usdRate: usdRate);
      await tester.pumpAndSettle();

      expect(holdingRow('Kas'), findsNothing);
      expect(holdingRow('Bitcoin'), findsOneWidget);
    });

    testWidgets('shows every holding when the setting is off', (tester) async {
      await _pumpPage(tester, usdRate: usdRate);
      await tester.pumpAndSettle();

      expect(holdingRow('Kas'), findsOneWidget);
    });
  });
}
