import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sararia_portfolio/core/storage/preferences_service.dart';
import 'package:sararia_portfolio/features/portfolio/data/models/asset.dart';
import 'package:sararia_portfolio/features/portfolio/domain/domain.dart';
import 'package:sararia_portfolio/features/portfolio/presentation/widgets/transaction_tile.dart';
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

Tx _tx(
  String id,
  TxType type,
  DateTime at, {
  double quantity = 1,
  double price = 100000,
  String? note,
}) => Tx(
  id: id,
  assetId: 'btc',
  type: type,
  quantity: quantity,
  pricePerUnit: price,
  amount: quantity * price,
  occurredAt: at,
  createdAt: at,
  note: note,
);

class _Host extends ConsumerWidget {
  const _Host({required this.onTap});

  final void Function(Tx tx) onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final txs = ref.watch(assetTransactionsProvider('btc')).valueOrNull ?? [];
    return ListView(
      children: [
        for (final tx in txs)
          TransactionTile(tx: tx, asset: _btc, onTap: () => onTap(tx)),
      ],
    );
  }
}

Future<MemoryTransactionRepository> _pump(
  WidgetTester tester,
  List<Tx> txs, {
  void Function(Tx tx)? onTap,
}) async {
  SharedPreferences.setMockInitialValues({});
  final preferences = await SharedPreferences.getInstance();
  final repository = MemoryTransactionRepository(
    assets: [_btc],
    transactions: txs,
  );
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(preferences),
        transactionRepositoryProvider.overrideWithValue(repository),
      ],
      child: MaterialApp(
        locale: const Locale('id'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(body: _Host(onTap: onTap ?? (_) {})),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return repository;
}

void main() {
  testWidgets('shows type, date, quantity x price, total and note', (
    tester,
  ) async {
    await _pump(tester, [
      _tx(
        'a',
        TxType.buy,
        DateTime(2026, 5, 3, 9, 30),
        quantity: 2,
        price: 150000,
        note: 'DCA Mei',
      ),
    ]);

    expect(find.text('Beli'), findsOneWidget);
    expect(find.text('3 Mei 2026, 09.30'), findsOneWidget);
    expect(find.text('2 × 150.000'), findsOneWidget);
    expect(find.text('Rp300.000'), findsOneWidget);
    expect(find.text('DCA Mei'), findsOneWidget);
  });

  testWidgets('tapping a tile reports the transaction', (tester) async {
    Tx? tapped;
    await _pump(tester, [
      _tx('a', TxType.buy, DateTime(2026, 5)),
    ], onTap: (tx) => tapped = tx);

    await tester.tap(find.text('Beli'));

    expect(tapped?.id, 'a');
  });

  testWidgets('swipe deletes at once and Urungkan brings it back', (
    tester,
  ) async {
    final repository = await _pump(tester, [
      _tx('a', TxType.buy, DateTime(2026, 5)),
    ]);

    await tester.drag(find.text('Beli'), const Offset(-600, 0));
    await tester.pumpAndSettle();

    expect(repository.txs, isEmpty);
    expect(find.text('Beli'), findsNothing);
    expect(find.text('Transaksi dihapus'), findsOneWidget);

    await tester.tap(find.text('Urungkan'));
    await tester.pumpAndSettle();

    expect(repository.txs.map((t) => t.id), ['a']);
    expect(find.text('Beli'), findsOneWidget);
  });

  testWidgets('a delete that would oversell is refused with a message', (
    tester,
  ) async {
    final repository = await _pump(tester, [
      _tx('a', TxType.buy, DateTime(2026, 5)),
      _tx('b', TxType.sell, DateTime(2026, 6)),
    ]);

    // Daftar terbaru dulu: baris kedua adalah pembelian.
    await tester.drag(find.text('Beli'), const Offset(-600, 0));
    await tester.pumpAndSettle();

    expect(repository.txs, hasLength(2));
    expect(find.textContaining('belum bisa dihapus'), findsOneWidget);
    expect(find.text('Beli'), findsOneWidget);
  });
}
