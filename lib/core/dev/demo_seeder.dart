import 'package:sararia_portfolio/features/portfolio/data/market_valuation.dart';
import 'package:sararia_portfolio/features/portfolio/data/models/allocation_target.dart';
import 'package:sararia_portfolio/features/portfolio/data/models/asset.dart';
import 'package:sararia_portfolio/features/portfolio/data/repository/asset_repository.dart';
import 'package:sararia_portfolio/features/portfolio/data/repository/portfolio_repository.dart';
import 'package:sararia_portfolio/features/portfolio/data/repository/transaction_repository.dart';
import 'package:sararia_portfolio/features/portfolio/domain/domain.dart';

/// Isi database dengan data contoh untuk pengujian manual di emulator
/// (`flutter run --dart-define=SEED_DEMO=true`). Hanya berjalan di debug.
const seedDemoData = bool.fromEnvironment('SEED_DEMO');

const _btc = Asset(
  id: 'demo-btc',
  name: 'Bitcoin',
  code: 'BTC',
  category: AssetCategory.crypto,
  marketSymbol: 'BTC-USD',
);
const _eth = Asset(
  id: 'demo-eth',
  name: 'Ethereum',
  code: 'ETH',
  category: AssetCategory.crypto,
  marketSymbol: 'ETH-USD',
);
const _bbca = Asset(
  id: 'demo-bbca',
  name: 'Bank Central Asia',
  code: 'BBCA',
  category: AssetCategory.stock,
  marketSymbol: 'BBCA.JK',
);
const _spy = Asset(
  id: 'demo-spy',
  name: 'SPDR S&P 500 ETF',
  code: 'SPY',
  category: AssetCategory.indexEtf,
  marketSymbol: 'SPY',
);
const _emas = Asset(
  id: 'demo-emas',
  name: 'Emas Antam',
  code: 'EMAS',
  category: AssetCategory.preciousMetal,
);
const _rdpu = Asset(
  id: 'demo-rdpu',
  name: 'Reksa Dana Pasar Uang',
  code: 'RDPU',
  category: AssetCategory.mutualFund,
);
const _kas = Asset(
  id: 'demo-kas',
  name: 'Tabungan',
  code: 'KAS',
  category: AssetCategory.cash,
);

const List<Asset> _demoAssets = [_btc, _eth, _bbca, _spy, _emas, _rdpu, _kas];

const Map<AssetCategory, double> _demoTargets = {
  AssetCategory.crypto: 25.0,
  AssetCategory.stock: 20.0,
  AssetCategory.indexEtf: 20.0,
  AssetCategory.preciousMetal: 10.0,
  AssetCategory.mutualFund: 15.0,
  AssetCategory.cash: 10.0,
};

/// Perubahan harga relatif titik histori portofolio (5 bulan lalu sampai
/// bulan lalu): harga sempat turun lalu naik.
const _snapshotFactors = [0.95, 0.99, 0.97, 1.02, 1.05];

/// Mengisi data contoh bila database masih kosong; database yang sudah
/// berisi aset tidak disentuh. `true` bila data contoh ditulis.
///
/// Mencakup tiap kasus di app: beli dicicil beberapa bulan, jual sebagian,
/// dividen, setor dan tarik kas, aset USD dengan kurs, saham IDX dalam lot,
/// serta emas dan reksa dana yang harganya dicatat sendiri.
Future<bool> seedDemoPortfolio({
  required AssetRepository assets,
  required TransactionRepository transactions,
  required PortfolioRepository portfolio,
  DateTime? now,
}) async {
  if ((await assets.getAssets()).isNotEmpty) {
    return false;
  }

  final today = now ?? DateTime.now();
  for (final asset in _demoAssets) {
    await assets.createAsset(asset);
  }

  DateTime monthsAgo(int months, [int day = 15]) =>
      DateTime(today.year, today.month - months, day);
  var counter = 0;
  Tx tx(
    Asset asset,
    TxType type,
    DateTime at, {
    double quantity = 0,
    double price = 0,
    double? amount,
    double fee = 0,
    String currency = 'IDR',
    double fx = 1,
    String? note,
  }) {
    counter++;
    return Tx(
      id: 'demo-tx-${counter.toString().padLeft(3, '0')}',
      assetId: asset.id,
      type: type,
      quantity: quantity,
      pricePerUnit: price,
      priceCurrency: currency,
      fxRateToIdr: fx,
      fee: fee,
      amount: amount ?? quantity * lotToShareFactor(asset.marketSymbol) * price,
      occurredAt: at,
      createdAt: at,
      note: note,
    );
  }

  final seeded = [
    // Bitcoin dibeli di exchange rupiah: harga beli IDR, harga pasar USD.
    tx(_btc, TxType.buy, monthsAgo(5), quantity: 0.005, price: 880000000),
    tx(_btc, TxType.buy, monthsAgo(3), quantity: 0.005, price: 920000000),
    tx(_btc, TxType.buy, monthsAgo(1), quantity: 0.005, price: 950000000),
    tx(_btc, TxType.sell, monthsAgo(1, 25), quantity: 0.003, price: 1000000000),
    // Ethereum dan SPY dibeli dalam dolar, dengan kurs saat beli.
    tx(
      _eth,
      TxType.buy,
      monthsAgo(4),
      quantity: 0.3,
      price: 1700,
      currency: 'USD',
      fx: 16300,
    ),
    tx(
      _eth,
      TxType.buy,
      monthsAgo(1, 5),
      quantity: 0.2,
      price: 1900,
      currency: 'USD',
      fx: 16500,
      fee: 2,
    ),
    tx(
      _spy,
      TxType.buy,
      monthsAgo(2),
      quantity: 3,
      price: 650,
      currency: 'USD',
      fx: 16400,
    ),
    // Saham IDX dalam lot, harga per lembar, plus dividen.
    tx(_bbca, TxType.buy, monthsAgo(5, 10), quantity: 10, price: 6500),
    tx(_bbca, TxType.buy, monthsAgo(2, 10), quantity: 10, price: 6800),
    tx(
      _bbca,
      TxType.dividend,
      monthsAgo(1, 20),
      amount: 200000,
      fee: 20000,
      note: 'Dividen tunai',
    ),
    // Emas dan reksa dana: harga dicatat sendiri.
    tx(_emas, TxType.buy, monthsAgo(6), quantity: 5, price: 1300000),
    tx(_emas, TxType.buy, monthsAgo(3, 20), quantity: 5, price: 1350000),
    tx(_rdpu, TxType.buy, monthsAgo(4, 5), quantity: 15000, price: 1000),
    // Kas: setor dan tarik.
    tx(_kas, TxType.buy, monthsAgo(6, 1), quantity: 10000000, price: 1),
    tx(_kas, TxType.buy, monthsAgo(2, 1), quantity: 5000000, price: 1),
    tx(_kas, TxType.sell, monthsAgo(1, 12), quantity: 2000000, price: 1),
  ]..sort(compareTx);

  for (final item in seeded) {
    await transactions.addTransaction(item);
  }

  await transactions.addManualPrice(
    assetId: _emas.id,
    price: 1380000,
    recordedAt: monthsAgo(2),
  );
  await transactions.addManualPrice(
    assetId: _emas.id,
    price: 1420000,
    recordedAt: DateTime(today.year, today.month, today.day),
  );
  await transactions.addManualPrice(
    assetId: _rdpu.id,
    price: 1005,
    recordedAt: monthsAgo(3),
  );
  await transactions.addManualPrice(
    assetId: _rdpu.id,
    price: 1012,
    recordedAt: DateTime(today.year, today.month, today.day),
  );

  // Titik histori bulanan lama supaya grafik Histori ada isinya. Bulan ini
  // ditulis aplikasi sendiri saat dibuka.
  for (var i = 0; i < _snapshotFactors.length; i++) {
    final at = monthsAgo(_snapshotFactors.length - i);
    var value = 0.0;
    var cost = 0.0;
    for (final asset in _demoAssets) {
      final upToThen = seeded
          .where((t) => t.assetId == asset.id && !t.occurredAt.isAfter(at))
          .toList();
      if (upToThen.isEmpty) {
        continue;
      }
      final position = replay(
        upToThen,
        lotFactor: lotToShareFactor(asset.marketSymbol),
        isCash: asset.category == AssetCategory.cash,
      );
      if (asset.category == AssetCategory.cash) {
        value += position.quantity;
        cost += position.quantity;
      } else {
        value += position.costBasisIdr * _snapshotFactors[i];
        cost += position.costBasisIdr;
      }
    }
    await portfolio.recordMonthlySnapshot(
      totalValue: value,
      totalCost: cost,
      now: at,
    );
  }

  for (final MapEntry(key: category, value: percentage)
      in _demoTargets.entries) {
    await portfolio.saveAllocationTarget(
      AllocationTarget(
        id: allocationTargetIdOf(category),
        category: category,
        targetPercentage: percentage,
      ),
    );
  }
  return true;
}
