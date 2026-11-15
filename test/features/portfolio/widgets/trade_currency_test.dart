import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_wasilah_app/features/market/providers/market_providers.dart';
import 'package:flutter_wasilah_app/features/portfolio/data/models/portfolio_position.dart';
import 'package:flutter_wasilah_app/features/portfolio/presentation/widgets/record_purchase_sheet.dart';
import 'package:flutter_wasilah_app/features/portfolio/presentation/widgets/record_sale_sheet.dart';
import 'package:flutter_wasilah_app/features/portfolio/providers/portfolio_providers.dart';
import 'package:flutter_wasilah_app/l10n/app_localizations.dart';
import 'package:flutter_wasilah_app/shared/widgets/app_primary_button.dart';
import 'package:flutter_wasilah_app/shared/widgets/labeled_field.dart';

import '../../../helpers/mock_portfolio_repository.dart';

const _usdRate = 16000.0;

Finder _field(String label) => find.descendant(
  of: find.widgetWithText(LabeledField, label),
  matching: find.byType(TextFormField),
);

/// Sheet dibuka lewat tombol supaya `Navigator.pop` setelah simpan menutup
/// sheet, bukan rute akar.
Future<void> _openSheet(
  WidgetTester tester,
  MockPortfolioRepository repository,
  void Function(BuildContext) open,
) async {
  tester.view.physicalSize = const Size(1400, 3000);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        portfolioRepositoryProvider.overrideWithValue(repository),
        assetRepositoryProvider.overrideWithValue(repository),
        fxRateToIdrProvider.overrideWith((ref, currency) async => _usdRate),
      ],
      child: MaterialApp(
        locale: const Locale('id'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => open(context),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
}

Future<void> _pickCurrency(WidgetTester tester, String from, String to) async {
  await tester.tap(find.text(from).first);
  await tester.pumpAndSettle();
  await tester.tap(find.text(to).last);
  await tester.pumpAndSettle();
}

Future<PortfolioPosition> _position(
  WidgetTester tester,
  MockPortfolioRepository repository,
) async =>
    (await tester.runAsync(() => repository.getPositionByAssetId('btc')))!;

void main() {
  testWidgets('purchase of a USD asset can be paid in IDR', (tester) async {
    final repository = MockPortfolioRepository(simulatedDelay: Duration.zero);
    final stored = await _position(tester, repository);
    final position = stored.copyWith(
      holding: stored.holding.copyWith(
        currentValue: 1600000,
        quantity: 1,
        avgBuyPrice: 100,
        totalCost: 1600000,
        priceCurrency: 'USD',
      ),
    );

    await _openSheet(
      tester,
      repository,
      (context) => showRecordPurchaseSheet(context, position),
    );
    await _pickCurrency(tester, 'USD', 'IDR');
    await tester.enterText(_field('Total dibayar'), '1600000');
    await tester.enterText(_field('Jumlah didapat'), '1');
    await tester.pumpAndSettle();
    // Konversi ke mata uang aset ditampilkan di bawah field.
    expect(find.textContaining(r'≈ $100.00'), findsOneWidget);

    await tester.tap(find.widgetWithText(AppPrimaryButton, 'Simpan'));
    await tester.pumpAndSettle();

    final saved = await _position(tester, repository);
    expect(saved.quantity, 2);
    expect(saved.avgBuyPrice, closeTo(100, 1e-9));
    expect(saved.totalCost, 3200000);
    expect(saved.priceCurrency, 'USD');
  });

  testWidgets('sale of an IDR asset can be received in USD', (tester) async {
    final repository = MockPortfolioRepository(simulatedDelay: Duration.zero);
    final stored = await _position(tester, repository);
    final position = stored.copyWith(
      holding: stored.holding.copyWith(
        currentValue: 1200000,
        quantity: 4,
        avgBuyPrice: 250000,
        totalCost: 1000000,
        priceCurrency: 'IDR',
      ),
    );

    await _openSheet(
      tester,
      repository,
      (context) => showRecordSaleSheet(context, position),
    );
    await _pickCurrency(tester, 'IDR', 'USD');
    await tester.enterText(_field('Total diterima'), '68.75');
    await tester.tap(find.text('Jual semua'));
    await tester.pumpAndSettle();
    // $68,75 × 16.000 = Rp1.100.000, modal Rp1.000.000.
    expect(find.text('+100.000'), findsOneWidget);

    await tester.tap(find.widgetWithText(AppPrimaryButton, 'Simpan'));
    await tester.pumpAndSettle();

    final saved = await _position(tester, repository);
    expect(saved.quantity, 0);
    expect(saved.currentValue, 0);
  });

  testWidgets('switching currency converts the typed amount', (tester) async {
    final repository = MockPortfolioRepository(simulatedDelay: Duration.zero);
    final stored = await _position(tester, repository);
    final position = stored.copyWith(
      holding: stored.holding.copyWith(quantity: 4, priceCurrency: 'IDR'),
    );

    await _openSheet(
      tester,
      repository,
      (context) => showRecordSaleSheet(context, position),
    );
    await _pickCurrency(tester, 'IDR', 'USD');
    await tester.enterText(_field('Total diterima'), '10');
    await tester.pumpAndSettle();
    await _pickCurrency(tester, 'USD', 'IDR');

    expect(find.text('160.000'), findsOneWidget);
  });
}
