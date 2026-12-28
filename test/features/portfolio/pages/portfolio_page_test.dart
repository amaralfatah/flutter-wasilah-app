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
import 'package:sararia_portfolio/features/portfolio/presentation/pages/sold_assets_page.dart';
import 'package:sararia_portfolio/features/portfolio/presentation/widgets/asset_list_item.dart';
import 'package:sararia_portfolio/features/portfolio/providers/hide_balance_provider.dart';
import 'package:sararia_portfolio/features/portfolio/providers/portfolio_providers.dart';
import 'package:sararia_portfolio/features/portfolio/providers/sold_position_providers.dart';
import 'package:sararia_portfolio/l10n/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../helpers/mock_portfolio_repository.dart';

Future<void> _pumpPage(
  WidgetTester tester, {
  bool hideSmallHoldings = false,
  bool hideBalance = false,
  double usdRate = 16000,
  List<PortfolioPosition> sold = const [],
}) async {
  SharedPreferences.setMockInitialValues({
    'hide_small_holdings': hideSmallHoldings,
    'hide_balance': hideBalance,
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
      find.widgetWithIcon(FloatingActionButton, Icons.add),
      findsOneWidget,
    );
    expect(find.byTooltip('Tambah transaksi'), findsOneWidget);
    expect(find.textContaining('belum dicatat bulan ini'), findsNothing);
    expect(find.text('Sudah dijual'), findsNothing);
  });

  testWidgets('fully sold assets collapse into one row with their own page', (
    tester,
  ) async {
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
    expect(find.text('1 aset'), findsOneWidget);
    expect(find.text('Terealisasi +Rp30.000'), findsOneWidget);
    expect(find.text('LTC'), findsNothing);

    await tester.pumpWidget(const SizedBox());
    final preferences = await SharedPreferences.getInstance();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(preferences),
          soldPositionListProvider.overrideWith((ref) async => [sold]),
        ],
        child: const MaterialApp(
          locale: Locale('id'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: SoldAssetsPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('LTC'), findsOneWidget);
    expect(find.text('Terealisasi +Rp30.000'), findsOneWidget);
  });

  testWidgets('hide balance keeps the realized amount visible', (tester) async {
    final sold = soldPositionOf(
      const Asset(
        id: 'old',
        name: 'Litecoin',
        code: 'LTC',
        category: AssetCategory.crypto,
      ),
      [
        for (final (id, type, day, price) in [
          ('b', TxType.buy, 1, 100000.0),
          ('s', TxType.sell, 2, 130000.0),
        ])
          Tx(
            id: id,
            assetId: 'old',
            type: type,
            quantity: 1,
            pricePerUnit: price,
            amount: price,
            occurredAt: DateTime(2026, 5, day),
            createdAt: DateTime(2026, 5, day),
          ),
      ],
    )!;
    await _pumpPage(tester, sold: [sold], hideBalance: true);
    await tester.pumpAndSettle();

    expect(find.text('Terealisasi +Rp30.000'), findsOneWidget);
    expect(find.textContaining(maskedBalance), findsNothing);
  });

  group('hide holdings under 1 USD', () {
    // Kurs dibuat besar supaya holding mock termurah (Kas, Rp6,6 jt) jatuh
    // di bawah 1 USD.
    const usdRate = 7000000.0;
    // Cari di baris aset saja, bukan di chip kategori.
    Finder holdingRow(String name) => find.descendant(
      of: find.byType(AssetListItem),
      matching: find.text(name),
    );

    testWidgets('hides small holdings when the setting is on', (tester) async {
      await _pumpPage(tester, hideSmallHoldings: true, usdRate: usdRate);
      await tester.pumpAndSettle();

      expect(holdingRow('CASH'), findsNothing);
      expect(holdingRow('BTC'), findsOneWidget);
    });

    testWidgets('shows every holding when the setting is off', (tester) async {
      await _pumpPage(tester, usdRate: usdRate);
      await tester.pumpAndSettle();

      expect(holdingRow('CASH'), findsOneWidget);
    });
  });
}
