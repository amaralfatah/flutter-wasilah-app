import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sararia_portfolio/core/storage/preferences_service.dart';
import 'package:sararia_portfolio/features/market/providers/market_providers.dart';
import 'package:sararia_portfolio/features/portfolio/data/models/asset.dart';
import 'package:sararia_portfolio/features/portfolio/data/models/portfolio_position.dart';
import 'package:sararia_portfolio/features/portfolio/data/sold_position.dart';
import 'package:sararia_portfolio/features/portfolio/domain/domain.dart';
import 'package:sararia_portfolio/features/portfolio/presentation/pages/portfolio_page.dart';
import 'package:sararia_portfolio/features/portfolio/presentation/widgets/asset_list_item.dart';
import 'package:sararia_portfolio/features/portfolio/providers/portfolio_providers.dart';
import 'package:sararia_portfolio/features/portfolio/providers/sold_position_providers.dart';
import 'package:sararia_portfolio/l10n/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../helpers/mock_portfolio_repository.dart';

Future<void> _pumpPage(
  WidgetTester tester, {
  bool hideSmallHoldings = false,
  double usdRate = 16000,
  List<PortfolioPosition> sold = const [],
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
        fxRateToIdrProvider.overrideWith(
          (ref, currency) => Stream.value(usdRate),
        ),
        portfolioRepositoryProvider.overrideWithValue(repository),
        assetRepositoryProvider.overrideWithValue(repository),
        soldPositionListProvider.overrideWith((ref) async => sold),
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
  testWidgets('has an add-transaction button and no record-value button', (
    tester,
  ) async {
    await _pumpPage(tester);
    await tester.pumpAndSettle();

    expect(find.byTooltip('Catat nilai pasar'), findsNothing);
    expect(
      find.widgetWithText(FloatingActionButton, 'Tambah transaksi'),
      findsOneWidget,
    );
    expect(find.textContaining('belum dicatat bulan ini'), findsNothing);
    expect(find.text('Sudah dijual'), findsNothing);
  });

  testWidgets('lists fully sold assets in a collapsed section', (tester) async {
    const btc = Asset(
      id: 'old',
      name: 'Litecoin',
      code: 'LTC',
      category: AssetCategory.crypto,
    );
    Tx tx(String id, TxType type, int day, double price) => Tx(
      id: id,
      assetId: 'old',
      type: type,
      quantity: 1,
      pricePerUnit: price,
      amount: price,
      occurredAt: DateTime(2026, 5, day),
      createdAt: DateTime(2026, 5, day),
    );
    final sold = soldPositionOf(btc, [
      tx('b', TxType.buy, 1, 100000),
      tx('s', TxType.sell, 2, 130000),
    ])!;
    await _pumpPage(tester, sold: [sold]);
    await tester.pumpAndSettle();

    expect(find.text('Sudah dijual'), findsOneWidget);
    expect(find.text('LTC'), findsNothing);

    await tester.tap(find.text('Sudah dijual'));
    await tester.pumpAndSettle();

    expect(find.text('LTC'), findsOneWidget);
    expect(find.text('Untung terealisasi +Rp30.000'), findsOneWidget);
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
