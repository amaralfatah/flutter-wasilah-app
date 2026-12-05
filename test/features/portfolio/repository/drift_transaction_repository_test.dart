// Test helper defaults are spelled out for readability.
// ignore_for_file: avoid_redundant_argument_values

import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sararia_portfolio/core/database/app_database.dart';
import 'package:sararia_portfolio/core/errors/app_exceptions.dart';
import 'package:sararia_portfolio/features/portfolio/data/repository/drift_transaction_repository.dart';
import 'package:sararia_portfolio/features/portfolio/domain/domain.dart';
import 'package:sararia_portfolio/features/portfolio/providers/transaction_controller.dart';

Tx tx(
  String id, {
  String assetId = 'bbca',
  TxType type = TxType.buy,
  double quantity = 1,
  double price = 1000,
  double fee = 0,
  double fx = 1,
  double amount = 0,
  int day = 1,
}) => Tx(
  id: id,
  assetId: assetId,
  type: type,
  quantity: quantity,
  pricePerUnit: price,
  amount: amount,
  fee: fee,
  fxRateToIdr: fx,
  occurredAt: DateTime.utc(2025, 1, day),
  createdAt: DateTime.utc(2025, 2, 1, 0, 0, day),
);

void main() {
  late AppDatabase db;
  late DriftTransactionRepository repo;

  Future<int> count() async =>
      (await db.customSelect('SELECT COUNT(*) c FROM transactions').getSingle())
          .read<int>('c');

  setUp(() async {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    repo = DriftTransactionRepository(db);
    await db.customStatement(
      'INSERT INTO assets (id, name, code, category, market_symbol) VALUES '
      "('bbca','BCA','BBCA','stock','BBCA.JK'),"
      "('btc','Bitcoin','BTC','crypto',NULL),"
      "('kas','Kas','KAS','cash',NULL)",
    );
  });
  tearDown(() => db.close());

  test('add lists newest first and recomputes amount with lot 100', () async {
    await repo.addTransaction(tx('a', quantity: 2, price: 9000, amount: 1));
    await repo.addTransaction(tx('b', day: 5, quantity: 1, price: 9000));
    final list = await repo.listTransactions();
    expect(list.map((t) => t.id), ['b', 'a']);
    expect(list.last.amount, 2 * 100 * 9000);
    expect(await repo.listTransactions(assetId: 'btc'), isEmpty);
  });

  test('oversell rejected on add and DB unchanged', () async {
    await expectLater(
      repo.addTransaction(tx('s', type: TxType.sell)),
      throwsA(isA<OversoldTransactionException>()),
    );
    expect(await count(), 0);
  });

  test('backdated buy then sell between is fine', () async {
    await repo.addTransaction(tx('b1', day: 10, quantity: 5));
    await repo.addTransaction(tx('s', type: TxType.sell, day: 12, quantity: 3));
    await repo.addTransaction(tx('b0', day: 1, quantity: 1));
    expect(await count(), 3);
  });

  test('update reducing an earlier buy is rejected', () async {
    await repo.addTransaction(tx('b', quantity: 5));
    await repo.addTransaction(tx('s', type: TxType.sell, day: 3, quantity: 4));
    await expectLater(
      repo.updateTransaction(tx('b', quantity: 2)),
      throwsA(isA<OversoldTransactionException>()),
    );
    final b = (await repo.listTransactions()).firstWhere((t) => t.id == 'b');
    expect(b.quantity, 5);
    await repo.updateTransaction(tx('b', quantity: 4));
    expect(
      (await repo.listTransactions()).firstWhere((t) => t.id == 'b').quantity,
      4,
    );
  });

  test(
    'delete of a needed buy is rejected; delete + restore round trip',
    () async {
      await repo.addTransaction(tx('b', quantity: 5));
      await repo.addTransaction(
        tx('s', type: TxType.sell, day: 3, quantity: 4),
      );
      await expectLater(
        repo.deleteTransaction('b'),
        throwsA(isA<OversoldTransactionException>()),
      );
      expect(await count(), 2);

      final before = await repo.listTransactions();
      final sale = before.firstWhere((t) => t.id == 's');
      await repo.deleteTransaction('s');
      expect(await count(), 1);
      await repo.restoreTransaction(sale);
      expect(await repo.listTransactions(), before);
    },
  );

  test('moving a tx to another asset validates both timelines', () async {
    await repo.addTransaction(tx('b', quantity: 5));
    await repo.addTransaction(tx('s', type: TxType.sell, day: 3));
    await repo.addTransaction(tx('c', assetId: 'btc', day: 2, quantity: 1));
    // Moving the buy away leaves the sell oversold on the old asset.
    await expectLater(
      repo.updateTransaction(tx('b', assetId: 'btc', quantity: 5)),
      throwsA(isA<OversoldTransactionException>()),
    );
    // Moving the sell onto an asset with nothing to sell fails on the new one.
    await expectLater(
      repo.updateTransaction(
        tx('s', assetId: 'btc', type: TxType.sell, day: 3, quantity: 9),
      ),
      throwsA(isA<OversoldTransactionException>()),
    );
    expect(await count(), 3);
    await repo.updateTransaction(
      tx('s', assetId: 'btc', type: TxType.sell, day: 3, quantity: 1),
    );
    expect((await repo.listTransactions(assetId: 'btc')).length, 2);
  });

  test('cash: deposit/withdraw, overdraw and dividend rejected', () async {
    await repo.addTransaction(
      tx('d', assetId: 'kas', quantity: 1000, price: 5, fee: 9, fx: 3),
    );
    final d = (await repo.listTransactions()).single;
    expect([d.pricePerUnit, d.amount, d.fee, d.fxRateToIdr], [1, 1000, 0, 1]);
    await repo.addTransaction(
      tx('w', assetId: 'kas', type: TxType.sell, day: 2, quantity: 400),
    );
    await expectLater(
      repo.addTransaction(
        tx('w2', assetId: 'kas', type: TxType.sell, day: 3, quantity: 700),
      ),
      throwsA(isA<OversoldTransactionException>()),
    );
    await expectLater(
      repo.addTransaction(
        tx('dv', assetId: 'kas', type: TxType.dividend, amount: 10),
      ),
      throwsA(isA<InvalidTransactionException>()),
    );
    expect(await count(), 2);
  });

  test('input validation', () async {
    for (final bad in [
      tx('a', quantity: 0),
      tx('a', fee: -1),
      tx('a', fx: 0),
      tx('a', type: TxType.dividend, amount: 0),
    ]) {
      await expectLater(
        repo.addTransaction(bad),
        throwsA(isA<InvalidTransactionException>()),
      );
    }
    await repo.addTransaction(
      tx('dv', type: TxType.dividend, quantity: 7, price: 7, amount: 50),
    );
    final dv = (await repo.listTransactions()).single;
    expect([dv.quantity, dv.pricePerUnit, dv.amount], [0, 0, 50]);
  });

  test('FK: unknown asset fails', () async {
    await expectLater(
      repo.addTransaction(tx('x', assetId: 'nope')),
      throwsA(isA<InvalidTransactionException>()),
    );
    expect(await count(), 0);
  });

  test('stream emits after write', () async {
    final emitted = <List<String>>[];
    final sub = repo
        .watchTransactions(assetId: 'bbca')
        .listen((l) => emitted.add(l.map((t) => t.id).toList()));
    await pumpEventQueue();
    await repo.addTransaction(tx('a'));
    await pumpEventQueue();
    await sub.cancel();
    expect(emitted, [
      <String>[],
      ['a'],
    ]);
  });

  test('manual prices list newest first, delete, cascade-free reads', () async {
    await repo.addManualPrice(
      assetId: 'btc',
      price: 10,
      recordedAt: DateTime.utc(2025, 1, 1),
    );
    await repo.addManualPrice(
      assetId: 'btc',
      price: 20,
      recordedAt: DateTime.utc(2025, 3, 1),
    );
    var list = await repo.manualPrices('btc');
    expect(list.map((p) => p.price), [20, 10]);
    expect(list.first.id, isNotNull);
    await repo.deleteManualPrice(list.first.id!);
    list = await repo.manualPrices('btc');
    expect(list.map((p) => p.price), [10]);
  });

  test('controller delete returns tx for undo', () async {
    final container = ProviderContainer(
      overrides: [appDatabaseProvider.overrideWithValue(db)],
    );
    addTearDown(container.dispose);
    final c = container.read(transactionControllerProvider.notifier);
    await c.add(tx('a'));
    final deleted = await c.delete('a');
    expect(deleted!.single.id, 'a');
    expect(await repo.listTransactions(), isEmpty);
    await c.restore(deleted);
    expect(await repo.listTransactions(), hasLength(1));
    expect(await c.delete('zzz'), isNull);
  });

  group('pay from cash', () {
    Future<List<Tx>> cashTxs() => repo.listTransactions(assetId: 'kas');

    Future<void> deposit(double amount) => repo.addTransaction(
      tx('dep', assetId: 'kas', quantity: amount, price: 1),
    );

    test('buy withdraws its total plus fee from cash', () async {
      await deposit(1000000);
      await repo.addTransaction(
        tx('b', quantity: 1, price: 9000, fee: 1500, day: 2),
        cashAssetId: 'kas',
      );
      final leg = (await cashTxs()).firstWhere((t) => t.id == 'b_cash');
      expect(leg.type, TxType.sell);
      expect(leg.quantity, 901500);
      expect(leg.fundsTxId, 'b');
    });

    test('USD buy withdraws its rupiah value', () async {
      await deposit(2000000);
      await repo.addTransaction(
        tx('c', assetId: 'btc', quantity: 0.001, price: 60000, fx: 16000),
        cashAssetId: 'kas',
      );
      final leg = (await cashTxs()).firstWhere((t) => t.id == 'c_cash');
      expect(leg.quantity, 960000);
    });

    test('not enough cash rejects the buy and saves nothing', () async {
      await deposit(100000);
      await expectLater(
        repo.addTransaction(
          tx('b', quantity: 1, price: 9000),
          cashAssetId: 'kas',
        ),
        throwsA(
          isA<OversoldTransactionException>().having(
            (e) => e.issues.single.txId,
            'txId',
            'b_cash',
          ),
        ),
      );
      expect(await count(), 1);
    });

    test('cash withdrawal moves to another cash account', () async {
      await db.customStatement(
        'INSERT INTO assets (id, name, code, category, market_symbol) '
        "VALUES ('rdn','RDN','RDN','cash',NULL)",
      );
      await deposit(1000000);
      await repo.addTransaction(
        tx('w', assetId: 'kas', type: TxType.sell, quantity: 400000, day: 2),
        cashAssetId: 'rdn',
      );
      final leg = (await repo.listTransactions(assetId: 'rdn')).single;
      expect(leg.type, TxType.buy);
      expect(leg.quantity, 400000);
      expect(leg.fundsTxId, 'w');

      await repo.deleteTransaction('w');
      expect(await repo.listTransactions(assetId: 'rdn'), isEmpty);
    });

    test('sell deposits proceeds minus fee', () async {
      await repo.addTransaction(tx('b', quantity: 2, price: 9000));
      await repo.addTransaction(
        tx('s', type: TxType.sell, quantity: 1, price: 9500, fee: 500, day: 3),
        cashAssetId: 'kas',
      );
      final leg = (await cashTxs()).single;
      expect(leg.type, TxType.buy);
      expect(leg.quantity, 949500);
    });

    test('edit replaces the leg, and null cash removes it', () async {
      await deposit(5000000);
      await repo.addTransaction(
        tx('b', quantity: 1, price: 9000, day: 2),
        cashAssetId: 'kas',
      );
      await repo.updateTransaction(
        tx('b', quantity: 2, price: 9000, day: 2),
        cashAssetId: 'kas',
      );
      Tx? leg = (await cashTxs()).firstWhere((t) => t.id == 'b_cash');
      expect(leg.quantity, 1800000);

      await repo.updateTransaction(tx('b', quantity: 2, price: 9000, day: 2));
      leg = (await cashTxs()).where((t) => t.id == 'b_cash').firstOrNull;
      expect(leg, isNull);
    });

    test('delete removes the leg and undo brings both back', () async {
      await deposit(5000000);
      final container = ProviderContainer(
        overrides: [appDatabaseProvider.overrideWithValue(db)],
      );
      addTearDown(container.dispose);
      final c = container.read(transactionControllerProvider.notifier);
      await c.add(
        tx('b', quantity: 1, price: 9000, day: 2),
        cashAssetId: 'kas',
      );
      final deleted = await c.delete('b');
      expect(deleted!.map((t) => t.id), ['b', 'b_cash']);
      expect(await cashTxs(), hasLength(1));
      await c.restore(deleted);
      expect(await cashTxs(), hasLength(2));
    });

    test('cash asset must be a cash category', () async {
      await expectLater(
        repo.addTransaction(tx('b'), cashAssetId: 'btc'),
        throwsA(isA<InvalidTransactionException>()),
      );
      expect(await count(), 0);
    });
  });
}
