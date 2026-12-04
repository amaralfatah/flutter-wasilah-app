import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sararia_portfolio/core/database/app_database.dart';
import 'package:sararia_portfolio/core/dev/demo_seeder.dart';
import 'package:sararia_portfolio/core/errors/app_exceptions.dart';
import 'package:sararia_portfolio/features/portfolio/data/models/asset.dart';
import 'package:sararia_portfolio/features/portfolio/data/repository/drift_asset_repository.dart';
import 'package:sararia_portfolio/features/portfolio/data/repository/drift_portfolio_repository.dart';
import 'package:sararia_portfolio/features/portfolio/data/repository/drift_transaction_repository.dart';

void main() {
  late AppDatabase database;
  late DriftAssetRepository assets;
  late DriftTransactionRepository transactions;
  late DriftPortfolioRepository portfolio;

  setUp(() {
    database = AppDatabase.forTesting(NativeDatabase.memory());
    assets = DriftAssetRepository(database);
    transactions = DriftTransactionRepository(database);
    portfolio = DriftPortfolioRepository(database);
  });

  tearDown(() => database.close());

  Future<bool> seed() => seedDemoPortfolio(
    assets: assets,
    transactions: transactions,
    portfolio: portfolio,
    now: DateTime(2026, 11, 15),
  );

  test(
    'fills an empty database with transactions, history and targets',
    () async {
      expect(await seed(), isTrue);

      final positions = await portfolio.getPositions();
      expect(positions, hasLength(7));
      expect(await portfolio.getAllocationTargets(), hasLength(6));

      // Beli dicicil lalu jual sebagian: modal tersisa, untung terealisasi.
      final btc = (await portfolio.getPositionByAssetId('demo-btc'))!;
      expect(btc.quantity, closeTo(0.012, 1e-12));
      expect(btc.priceCurrency, 'IDR');
      expect(btc.holding.realizedPnl, greaterThan(0));
      expect(btc.asset.marketSymbol, 'BTC-USD');

      // Aset dolar memakai kurs saat beli.
      final eth = (await portfolio.getPositionByAssetId('demo-eth'))!;
      expect(eth.priceCurrency, 'USD');
      expect(
        eth.totalCost,
        closeTo((0.3 * 1700 * 16300) + (0.2 * 1900 + 2) * 16500, 1),
      );

      // Saham IDX dalam lot, plus dividen bersih pajak.
      final bbca = (await portfolio.getPositionByAssetId('demo-bbca'))!;
      expect(bbca.quantity, 20);
      expect(bbca.avgBuyPrice, closeTo(6650, 1e-6));
      expect(bbca.totalCost, 20 * 100 * 6650);
      expect(bbca.holding.dividends, 180000);

      // Emas dan reksa dana: harga manual terbaru.
      final gold = (await portfolio.getPositionByAssetId('demo-emas'))!;
      expect(gold.currentValue, 10 * 1420000);
      final fund = (await portfolio.getPositionByAssetId('demo-rdpu'))!;
      expect(fund.currentValue, 15000 * 1012);

      // Kas: setor dua kali dan tarik sekali.
      final cash = (await portfolio.getPositionByAssetId('demo-kas'))!;
      expect(cash.asset.category, AssetCategory.cash);
      expect(cash.currentValue, 13000000);
      expect(cash.profitLoss, 0);

      // Histori bulanan lama supaya grafik ada isinya.
      final history = await portfolio.getPortfolioHistory();
      expect(history.length, greaterThanOrEqualTo(5));
      expect(history.every((snapshot) => snapshot.totalCost != null), isTrue);
      expect(history.last.totalValue, greaterThan(0));

      // Tidak ada histori per-aset baru.
      expect(await portfolio.getAssetHistory('demo-btc'), isEmpty);
    },
  );

  test(
    'seeded assets cannot be deleted while they have transactions',
    () async {
      await seed();

      await expectLater(
        assets.deleteAsset('demo-btc'),
        throwsA(isA<AssetHasHoldingException>()),
      );
      expect(
        await transactions.listTransactions(assetId: 'demo-btc'),
        hasLength(4),
      );
    },
  );

  test('leaves a database that already has assets untouched', () async {
    await assets.createAsset(
      const Asset(
        id: 'mine',
        name: 'Punya saya',
        code: 'X',
        category: AssetCategory.other,
      ),
    );

    expect(await seed(), isFalse);
    expect(await assets.getAssets(), hasLength(1));
    expect(await transactions.listTransactions(), isEmpty);
  });
}
