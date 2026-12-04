import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sararia_portfolio/core/database/app_database.dart';
import 'package:sararia_portfolio/core/dev/demo_seeder.dart';
import 'package:sararia_portfolio/features/portfolio/data/models/asset.dart';
import 'package:sararia_portfolio/features/portfolio/data/repository/drift_asset_repository.dart';
import 'package:sararia_portfolio/features/portfolio/data/repository/drift_portfolio_repository.dart';

void main() {
  late AppDatabase database;
  late DriftAssetRepository assets;
  late DriftPortfolioRepository portfolio;

  setUp(() {
    database = AppDatabase.forTesting(NativeDatabase.memory());
    assets = DriftAssetRepository(database);
    portfolio = DriftPortfolioRepository(database);
  });

  tearDown(() => database.close());

  test('fills an empty database with holdings, history and targets', () async {
    final seeded = await seedDemoPortfolio(
      assets: assets,
      portfolio: portfolio,
      now: DateTime(2026, 11, 15),
    );

    expect(seeded, isTrue);
    final positions = await portfolio.getPositions();
    expect(positions.where((p) => p.currentValue > 0), hasLength(8));
    // Aset berharga pasar tidak dicatat bulan ini (menunggu pencatatan
    // otomatis); aset tanpa harga pasar tercatat sampai bulan ini.
    expect(await portfolio.getAssetHistory('demo-btc'), hasLength(5));
    expect(await portfolio.getAssetHistory('demo-emas'), hasLength(6));
    expect(await portfolio.getAllocationTargets(), hasLength(6));

    // BTC dibeli di exchange rupiah: harga beli IDR, harga pasar USD.
    final btc = (await portfolio.getPositionByAssetId('demo-btc'))!;
    expect(btc.asset.marketSymbol, 'BTC-USD');
    expect(btc.priceCurrency, 'IDR');
    expect(btc.avgBuyPrice, closeTo(900000000, 1));
    expect(btc.totalCost, 13500000);
    expect(btc.quantity, closeTo(0.015, 1e-12));
    expect(btc.lastUpdatedAt.month, 10);

    // DCA: modal BTC naik tiap bulan, dari 1/5 modal di bulan pertama.
    final btcHistory = await portfolio.getAssetHistory('demo-btc');
    final costs = btcHistory.reversed.map((s) => s.totalCost!).toList();
    for (var i = 1; i < costs.length; i++) {
      expect(costs[i], greaterThan(costs[i - 1]));
    }

    // Pembelian pertama: nilai = modal.
    final history = await portfolio.getPortfolioHistory();
    final first = history.last;
    expect(first.totalValue, first.totalCost);

    final cash = (await portfolio.getPositionByAssetId('demo-kas'))!;
    expect(cash.asset.category, AssetCategory.cash);
    expect(cash.profitLoss, 0);
  });

  test('leaves a database that already has assets untouched', () async {
    await assets.createAsset(
      const Asset(
        id: 'mine',
        name: 'Punya saya',
        code: 'X',
        category: AssetCategory.other,
      ),
    );

    final seeded = await seedDemoPortfolio(
      assets: assets,
      portfolio: portfolio,
    );

    expect(seeded, isFalse);
    expect(await assets.getAssets(), hasLength(1));
  });
}
