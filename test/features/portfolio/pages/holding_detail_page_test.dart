import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sararia_portfolio/core/storage/preferences_service.dart';
import 'package:sararia_portfolio/features/portfolio/data/models/asset.dart';
import 'package:sararia_portfolio/features/portfolio/data/sold_position.dart';
import 'package:sararia_portfolio/features/portfolio/domain/domain.dart';
import 'package:sararia_portfolio/features/portfolio/presentation/pages/holding_detail_page.dart';
import 'package:sararia_portfolio/features/portfolio/providers/sold_position_providers.dart';
import 'package:sararia_portfolio/features/portfolio/providers/transaction_controller.dart';
import 'package:sararia_portfolio/l10n/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../helpers/memory_transaction_repository.dart';

const _btc = Asset(
  id: 'btc',
  name: 'Bitcoin',
  code: 'BTC',
  category: AssetCategory.crypto,
);

Tx _tx(String id, TxType type, DateTime at, double qty, double price) => Tx(
  id: id,
  assetId: 'btc',
  type: type,
  quantity: qty,
  pricePerUnit: price,
  amount: qty * price,
  occurredAt: at,
  createdAt: at,
);

void main() {
  testWidgets('a fully sold asset still opens with P/L and transactions', (
    tester,
  ) async {
    tester.view
      ..physicalSize = const Size(800, 2400)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({});
    final preferences = await SharedPreferences.getInstance();

    final txs = [
      _tx('b', TxType.buy, DateTime(2026, 5), 2, 100000),
      _tx('s', TxType.sell, DateTime(2026, 6), 2, 150000),
      Tx(
        id: 'd',
        assetId: 'btc',
        type: TxType.dividend,
        quantity: 0,
        pricePerUnit: 0,
        amount: 5000,
        occurredAt: DateTime(2026, 6, 2),
        createdAt: DateTime(2026, 6, 2),
      ),
    ];
    final sold = soldPositionOf(_btc, txs)!;
    final repository = MemoryTransactionRepository(
      assets: [_btc],
      transactions: txs,
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(preferences),
          transactionRepositoryProvider.overrideWithValue(repository),
          holdingDetailProvider.overrideWith((ref, id) async => sold),
        ],
        child: const MaterialApp(
          locale: Locale('id'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: HoldingDetailPage(assetId: 'btc'),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Aset tidak ditemukan'), findsNothing);
    expect(find.text('Bitcoin'), findsOneWidget);
    expect(find.text('Untung terealisasi'), findsOneWidget);
    expect(find.text('+100.000'), findsOneWidget);
    expect(find.text('Dividen diterima'), findsOneWidget);
    expect(find.text('+5.000'), findsOneWidget);
    // Tiga transaksi di daftar; Jual mati karena tidak ada yang bisa dijual.
    expect(find.text('Transaksi'), findsOneWidget);
    expect(find.text('DIVIDEN BTC'), findsOneWidget);
    expect(find.text('Jual'), findsWidgets);
    expect(
      tester
          .widget<OutlinedButton>(find.widgetWithText(OutlinedButton, 'Jual'))
          .onPressed,
      isNull,
    );
    // Aset ini sudah habis: tanpa baris alokasi.
    expect(find.text('Alokasi portofolio'), findsNothing);
  });
}
