import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sararia_portfolio/core/database/app_database.dart';
import 'package:sararia_portfolio/features/portfolio/data/models/allocation_target.dart';
import 'package:sararia_portfolio/features/portfolio/data/models/asset.dart';
import 'package:sararia_portfolio/features/portfolio/data/repository/drift_asset_repository.dart';
import 'package:sararia_portfolio/features/portfolio/data/repository/drift_portfolio_repository.dart';
import 'package:sararia_portfolio/features/portfolio/data/repository/drift_transaction_repository.dart';
import 'package:sararia_portfolio/features/portfolio/domain/domain.dart';

void main() {
  group('DriftPortfolioRepository', () {
    late Directory tempDirectory;
    late File databaseFile;

    setUp(() async {
      tempDirectory = await Directory.systemTemp.createTemp('wasilah_test_');
      databaseFile = File('${tempDirectory.path}/wasilah.sqlite');
    });

    tearDown(() async {
      await tempDirectory.delete(recursive: true);
    });

    AppDatabase openDatabase() =>
        AppDatabase.forTesting(NativeDatabase.createInBackground(databaseFile));

    Future<
      ({
        AppDatabase database,
        DriftPortfolioRepository portfolio,
        DriftTransactionRepository transactions,
      })
    >
    open(List<Asset> assets) async {
      final database = openDatabase();
      addTearDown(database.close);
      final assetRepository = DriftAssetRepository(database);
      for (final asset in assets) {
        await assetRepository.createAsset(asset);
      }
      return (
        database: database,
        portfolio: DriftPortfolioRepository(database),
        transactions: DriftTransactionRepository(database),
      );
    }

    test('starts with an empty portfolio on first launch', () async {
      final r = await open([]);

      final summary = await r.portfolio.getPortfolioSummary();

      expect(await r.portfolio.getPositions(), isEmpty);
      expect(await r.portfolio.getAllocationTargets(), isEmpty);
      expect(summary.totalValue, 0);
      expect(summary.monthlyChangePercentage, 0);
      expect(summary.targetProgressPercentage, 0);
      expect(summary.positions, isEmpty);
    });

    test('an asset without transactions is not in the portfolio', () async {
      final r = await open([_btc]);

      expect(await r.portfolio.getPositions(), isEmpty);
      expect(await r.portfolio.getPositionByAssetId('btc'), isNull);
      expect((await r.portfolio.getPortfolioSummary()).totalValue, 0);
    });

    test('derives quantity, cost and value from transactions', () async {
      final r = await open([_btc]);
      await r.transactions.addTransaction(
        _tx('b1', _btc, TxType.buy, DateTime(2026, 5), 2, 100000),
      );
      await r.transactions.addTransaction(
        _tx('b2', _btc, TxType.buy, DateTime(2026, 6), 2, 200000),
      );
      await r.transactions.addTransaction(
        _tx('s1', _btc, TxType.sell, DateTime(2026, 7), 1, 300000),
      );

      final position = (await r.portfolio.getPositionByAssetId('btc'))!;

      expect(position.quantity, 3);
      expect(position.avgBuyPrice, 150000);
      // Modal 600.000 dikurangi porsi yang terjual (1 dari 4 unit).
      expect(position.totalCost, 450000);
      // Tanpa harga manual: harga transaksi terakhir (jual di 300.000).
      expect(position.currentValue, 900000);
      expect(position.holding.realizedPnl, 150000);
      expect(position.holding.totalBought, 600000);
      expect(position.lastUpdatedAt, DateTime(2026, 7));
      expect(position.allocationPercentage, 100);
      expect(position.priceCurrency, 'IDR');
    });

    test('uses the latest manual price for assets without a quote', () async {
      final r = await open([_gold]);
      await r.transactions.addTransaction(
        _tx('b1', _gold, TxType.buy, DateTime(2026, 5), 10, 1000000),
      );
      await r.transactions.addManualPrice(
        assetId: 'gold',
        price: 1100000,
        recordedAt: DateTime(2026, 6),
      );
      await r.transactions.addManualPrice(
        assetId: 'gold',
        price: 1250000,
        recordedAt: DateTime(2026, 7),
      );

      final position = (await r.portfolio.getPositionByAssetId('gold'))!;

      expect(position.currentValue, 12500000);
      expect(position.totalCost, 10000000);
      expect(position.lastUpdatedAt, DateTime(2026, 7));
    });

    test('a trade after the manual price wins over it', () async {
      final r = await open([_gold]);
      await r.transactions.addTransaction(
        _tx('b1', _gold, TxType.buy, DateTime(2026, 5), 10, 1000000),
      );
      await r.transactions.addManualPrice(
        assetId: 'gold',
        price: 1100000,
        recordedAt: DateTime(2026, 6),
      );
      await r.transactions.addTransaction(
        _tx('b2', _gold, TxType.buy, DateTime(2026, 7), 10, 1300000),
      );

      final position = (await r.portfolio.getPositionByAssetId('gold'))!;

      // Beli terakhir (Juli) lebih baru daripada harga manual (Juni).
      expect(position.currentValue, 20 * 1300000);
    });

    test('a manual price after the last trade wins over it', () async {
      final r = await open([_gold]);
      await r.transactions.addTransaction(
        _tx('b1', _gold, TxType.buy, DateTime(2026, 5), 10, 1000000),
      );
      await r.transactions.addManualPrice(
        assetId: 'gold',
        price: 1100000,
        recordedAt: DateTime(2026, 6),
      );

      final position = (await r.portfolio.getPositionByAssetId('gold'))!;

      expect(position.currentValue, 11000000);
    });

    test('values IDX shares in lots of 100', () async {
      final r = await open([_bbca]);
      await r.transactions.addTransaction(
        _tx('b1', _bbca, TxType.buy, DateTime(2026, 5), 2, 6000),
      );

      final position = (await r.portfolio.getPositionByAssetId('bbca'))!;

      expect(position.quantity, 2);
      expect(position.totalCost, 1200000);
      expect(position.currentValue, 1200000);
    });

    test('keeps the purchase currency and converts with the fx rate', () async {
      final r = await open([_eth]);
      await r.transactions.addTransaction(
        _tx(
          'b1',
          _eth,
          TxType.buy,
          DateTime(2026, 5),
          2,
          1000,
          currency: 'USD',
          fx: 16000,
        ),
      );

      final position = (await r.portfolio.getPositionByAssetId('eth'))!;

      expect(position.priceCurrency, 'USD');
      expect(position.avgBuyPrice, 1000);
      expect(position.totalCost, 32000000);
      expect(position.currentValue, 32000000);
    });

    test(
      'cash value is its balance and cash dividends are not allowed',
      () async {
        final r = await open([_cash]);
        await r.transactions.addTransaction(
          _tx('d1', _cash, TxType.buy, DateTime(2026, 5), 5000000, 1),
        );
        await r.transactions.addTransaction(
          _tx('w1', _cash, TxType.sell, DateTime(2026, 6), 1500000, 1),
        );

        final position = (await r.portfolio.getPositionByAssetId('cash'))!;

        expect(position.currentValue, 3500000);
        expect(position.totalCost, 3500000);
        expect(position.profitLoss, 0);
        await expectLater(
          r.transactions.addTransaction(
            _tx(
              'x',
              _cash,
              TxType.dividend,
              DateTime(2026, 7),
              0,
              0,
              amount: 5,
            ),
          ),
          throwsA(isA<Exception>()),
        );
      },
    );

    test('collects dividends without changing quantity', () async {
      final r = await open([_bbca]);
      await r.transactions.addTransaction(
        _tx('b1', _bbca, TxType.buy, DateTime(2026, 5), 2, 6000),
      );
      await r.transactions.addTransaction(
        _tx(
          'd1',
          _bbca,
          TxType.dividend,
          DateTime(2026, 6),
          0,
          0,
          amount: 50000,
          fee: 5000,
        ),
      );

      final position = (await r.portfolio.getPositionByAssetId('bbca'))!;

      expect(position.quantity, 2);
      expect(position.holding.dividends, 45000);
    });

    test(
      'a fully sold asset leaves the lists but keeps its transactions',
      () async {
        final r = await open([_btc, _gold]);
        await r.transactions.addTransaction(
          _tx('b1', _btc, TxType.buy, DateTime(2026, 5), 1, 100000),
        );
        await r.transactions.addTransaction(
          _tx('s1', _btc, TxType.sell, DateTime(2026, 6), 1, 150000),
        );
        await r.transactions.addTransaction(
          _tx('b2', _gold, TxType.buy, DateTime(2026, 5), 1, 500000),
        );

        final positions = await r.portfolio.getPositions();

        expect(positions.map((p) => p.id), ['gold']);
        expect(await r.portfolio.getPositionByAssetId('btc'), isNull);
        expect(
          await r.transactions.listTransactions(assetId: 'btc'),
          hasLength(2),
        );
        final summary = await r.portfolio.getPortfolioSummary();
        expect(summary.totalValue, 500000);
      },
    );

    test('orders by value and computes allocation', () async {
      final r = await open([_btc, _gold]);
      await r.transactions.addTransaction(
        _tx('b1', _btc, TxType.buy, DateTime(2026, 5), 1, 300000),
      );
      await r.transactions.addTransaction(
        _tx('b2', _gold, TxType.buy, DateTime(2026, 5), 1, 700000),
      );

      final positions = await r.portfolio.getPositions();

      expect(positions.map((p) => p.id), ['gold', 'btc']);
      expect(positions.first.allocationPercentage, 70);
      expect(positions.last.allocationPercentage, 30);
    });

    test('announces every write on the changes stream', () async {
      final r = await open([_btc]);
      var count = 0;
      final subscription = r.portfolio.changes.listen((_) => count++);
      addTearDown(subscription.cancel);

      await r.transactions.addTransaction(
        _tx('b1', _btc, TxType.buy, DateTime(2026, 5), 1, 1000),
      );
      await r.portfolio.getPositions();
      await pumpEventQueue();

      expect(count, 1);
    });

    test('skips allocation targets with an unknown category', () async {
      final r = await open([]);
      await r.database.customStatement(
        'INSERT INTO allocation_targets (id, category, target_percentage) '
        "VALUES ('t-bond', 'bond', 20), ('t-cash', 'cash', 10)",
      );

      final targets = await r.portfolio.getAllocationTargets();

      expect(targets.map((target) => target.category), [AssetCategory.cash]);
    });

    group('monthly snapshot', () {
      test(
        'writes one row per month and replaces it on every change',
        () async {
          final r = await open([]);

          await r.portfolio.recordMonthlySnapshot(
            totalValue: 1000,
            totalCost: 800,
            now: DateTime(2026, 7, 3),
          );
          await r.portfolio.recordMonthlySnapshot(
            totalValue: 1200.4,
            totalCost: 900,
            now: DateTime(2026, 7, 20),
          );
          await r.portfolio.recordMonthlySnapshot(
            totalValue: 500,
            totalCost: 400,
            now: DateTime(2026, 6, 20),
          );

          final history = await r.portfolio.getPortfolioHistory();

          expect(history, hasLength(2));
          expect(history.first.totalValue, 1200);
          expect(history.first.totalCost, 900);
          expect(history.first.recordedAt, DateTime(2026, 7, 20));
          expect(history.last.totalValue, 500);
        },
      );

      test('keeps old rows and the note of the month', () async {
        final r = await open([]);
        await r.database.customStatement(
          'INSERT INTO portfolio_snapshots '
          '(id, total_value, total_cost, recorded_at, note) VALUES '
          "('portfolio-2026-07', 10, 5, ?, 'Catatan'), "
          "('portfolio-2026-05', 7, 5, ?, NULL)",
          [
            DateTime(2026, 7).millisecondsSinceEpoch ~/ 1000,
            DateTime(2026, 5).millisecondsSinceEpoch ~/ 1000,
          ],
        );

        await r.portfolio.recordMonthlySnapshot(
          totalValue: 99,
          totalCost: null,
          now: DateTime(2026, 7, 9),
        );

        final history = await r.portfolio.getPortfolioHistory();
        expect(history.map((s) => s.totalValue), [99, 7]);
        expect(history.first.note, 'Catatan');
        expect(history.first.totalCost, isNull);
      });

      test('does not write (or announce) when nothing changed', () async {
        final r = await open([]);
        await r.portfolio.recordMonthlySnapshot(
          totalValue: 1000,
          totalCost: 800,
          now: DateTime(2026, 7, 3),
        );
        var count = 0;
        final subscription = r.portfolio.changes.listen((_) => count++);
        addTearDown(subscription.cancel);

        await r.portfolio.recordMonthlySnapshot(
          totalValue: 1000.2,
          totalCost: 800,
          now: DateTime(2026, 7, 25),
        );
        await pumpEventQueue();

        expect(count, 0);
        expect(
          (await r.portfolio.getPortfolioHistory()).single.recordedAt,
          DateTime(2026, 7, 3),
        );
      });
    });

    test('saves and deletes allocation targets', () async {
      final r = await open([]);

      await r.portfolio.saveAllocationTarget(
        const AllocationTarget(
          id: 'target-cash',
          category: AssetCategory.cash,
          targetPercentage: 40,
        ),
      );
      var targets = await r.portfolio.getAllocationTargets();
      expect(targets, hasLength(1));
      expect(targets.first.targetPercentage, 40);

      await r.portfolio.saveAllocationTarget(
        const AllocationTarget(
          id: 'target-cash-updated',
          category: AssetCategory.cash,
          targetPercentage: 55,
        ),
      );
      targets = await r.portfolio.getAllocationTargets();
      expect(targets, hasLength(1));
      expect(targets.first.id, 'target-cash-updated');
      expect(targets.first.targetPercentage, 55);

      await r.portfolio.deleteAllocationTarget('target-cash-updated');
      expect(await r.portfolio.getAllocationTargets(), isEmpty);
    });

    test('target progress is computed from derived positions', () async {
      final r = await open([_bbca, _cash]);
      await r.transactions.addTransaction(
        _tx('b1', _bbca, TxType.buy, DateTime(2026, 5), 1, 1000),
      );
      await r.transactions.addTransaction(
        _tx('c1', _cash, TxType.buy, DateTime(2026, 5), 100000, 1),
      );
      for (final category in [AssetCategory.stock, AssetCategory.cash]) {
        await r.portfolio.saveAllocationTarget(
          AllocationTarget(
            id: 'target-${category.name}',
            category: category,
            targetPercentage: 50,
          ),
        );
      }

      final summary = await r.portfolio.getPortfolioSummary();

      // Saham 100.000 dan kas 100.000: persis 50/50.
      expect(summary.targetProgressPercentage, 100);
    });
  });
}

const _btc = Asset(
  id: 'btc',
  name: 'Bitcoin',
  code: 'BTC',
  category: AssetCategory.crypto,
);

const _eth = Asset(
  id: 'eth',
  name: 'Ethereum',
  code: 'ETH',
  category: AssetCategory.crypto,
);

const _cash = Asset(
  id: 'cash',
  name: 'Kas',
  code: 'CASH',
  category: AssetCategory.cash,
);

const _gold = Asset(
  id: 'gold',
  name: 'Emas',
  code: 'XAU',
  category: AssetCategory.preciousMetal,
);

const _bbca = Asset(
  id: 'bbca',
  name: 'Bank Central Asia',
  code: 'BBCA',
  category: AssetCategory.stock,
  marketSymbol: 'BBCA.JK',
);

Tx _tx(
  String id,
  Asset asset,
  TxType type,
  DateTime at,
  double quantity,
  double price, {
  double? amount,
  double fee = 0,
  String currency = 'IDR',
  double fx = 1,
}) {
  final lot = asset.marketSymbol?.endsWith('.JK') ?? false ? 100 : 1;
  return Tx(
    id: id,
    assetId: asset.id,
    type: type,
    quantity: quantity,
    pricePerUnit: price,
    priceCurrency: currency,
    fxRateToIdr: fx,
    fee: fee,
    amount: amount ?? quantity * lot * price,
    occurredAt: at,
    createdAt: at,
  );
}
