import 'package:sararia_portfolio/features/portfolio/data/market_valuation.dart';
import 'package:sararia_portfolio/features/portfolio/data/models/allocation_target.dart';
import 'package:sararia_portfolio/features/portfolio/data/models/asset.dart';
import 'package:sararia_portfolio/features/portfolio/data/repository/asset_repository.dart';
import 'package:sararia_portfolio/features/portfolio/data/repository/portfolio_repository.dart';

/// Isi database dengan data contoh untuk pengujian manual di emulator
/// (`flutter run --dart-define=SEED_DEMO=true`). Hanya berjalan di debug.
const seedDemoData = bool.fromEnvironment('SEED_DEMO');

/// Kurs USD contoh, dekat kurs pasar Desember 2026; nilai aset USD
/// dikonversi dengan kurs ini.
const _usdRate = 18400.0;

/// Harga relatif tiap bulan (dari 5 bulan lalu sampai bulan ini) untuk
/// simulasi DCA: tiap bulan aset dibeli dengan nominal sama di harga bulan
/// itu, jadi modal naik bertahap dan harga rata-rata terbentuk dari semua
/// pembelian. Harga sempat turun lalu naik, supaya terlihat beda return
/// Histori (pertumbuhan harga, arus modal dikeluarkan) dengan return
/// Beranda (untung terhadap seluruh modal yang disetor).
///
/// Aset berharga pasar dibeli sampai bulan lalu dan tidak dicatat bulan
/// ini: nilainya diisi pencatatan otomatis dengan harga asli saat app
/// dibuka, jadi titik terakhir Histori sama dengan nilai di Beranda.
const _priceFactors = [0.90, 0.96, 0.92, 1.00, 1.04, 1.06];

typedef _DemoHolding = ({
  Asset asset,
  double? quantity,
  double? avgBuyPrice,
  String priceCurrency,

  /// Modal dalam IDR.
  double totalCost,
});

/// Aset contoh yang mewakili tiap kasus di app: BTC dibeli di exchange
/// rupiah (harga beli IDR, harga pasar USD), ETH dan SPY ber-USD, saham IDX
/// dalam lot, emas tanpa harga pasar, reksa dana tanpa unit, serta kas IDR
/// dan USD.
List<_DemoHolding> _demoHoldings() {
  _DemoHolding priced({
    required Asset asset,
    required double quantity,
    required double avgBuyPrice,
    String priceCurrency = 'IDR',
  }) {
    final rate = priceCurrency == 'USD' ? _usdRate : 1.0;
    return (
      asset: asset,
      quantity: quantity,
      avgBuyPrice: avgBuyPrice,
      priceCurrency: priceCurrency,
      totalCost:
          quantity * lotToShareFactor(asset.marketSymbol) * avgBuyPrice * rate,
    );
  }

  return [
    priced(
      asset: const Asset(
        id: 'demo-btc',
        name: 'Bitcoin',
        code: 'BTC',
        category: AssetCategory.crypto,
        marketSymbol: 'BTC-USD',
      ),
      quantity: 0.015,
      avgBuyPrice: 900000000,
    ),
    priced(
      asset: const Asset(
        id: 'demo-eth',
        name: 'Ethereum',
        code: 'ETH',
        category: AssetCategory.crypto,
        marketSymbol: 'ETH-USD',
      ),
      quantity: 0.5,
      avgBuyPrice: 1700,
      priceCurrency: 'USD',
    ),
    priced(
      asset: const Asset(
        id: 'demo-bbca',
        name: 'Bank Central Asia',
        code: 'BBCA',
        category: AssetCategory.stock,
        marketSymbol: 'BBCA.JK',
      ),
      quantity: 20,
      avgBuyPrice: 6500,
    ),
    priced(
      asset: const Asset(
        id: 'demo-spy',
        name: 'SPDR S&P 500 ETF',
        code: 'SPY',
        category: AssetCategory.indexEtf,
        marketSymbol: 'SPY',
      ),
      quantity: 3,
      avgBuyPrice: 650,
      priceCurrency: 'USD',
    ),
    priced(
      asset: const Asset(
        id: 'demo-emas',
        name: 'Emas Antam',
        code: 'EMAS',
        category: AssetCategory.preciousMetal,
      ),
      quantity: 10,
      avgBuyPrice: 1300000,
    ),
    (
      asset: const Asset(
        id: 'demo-rdpu',
        name: 'Reksa Dana Pasar Uang',
        code: 'RDPU',
        category: AssetCategory.mutualFund,
      ),
      quantity: null,
      avgBuyPrice: null,
      priceCurrency: 'IDR',
      totalCost: 15000000,
    ),
    (
      asset: const Asset(
        id: 'demo-kas',
        name: 'Tabungan',
        code: 'KAS',
        category: AssetCategory.cash,
      ),
      quantity: null,
      avgBuyPrice: null,
      priceCurrency: 'IDR',
      totalCost: 10000000,
    ),
    (
      asset: const Asset(
        id: 'demo-kas-usd',
        name: 'Saldo Gotrade',
        code: 'USD',
        category: AssetCategory.cash,
      ),
      quantity: null,
      avgBuyPrice: null,
      priceCurrency: 'USD',
      totalCost: 500 * _usdRate,
    ),
  ];
}

const Map<AssetCategory, double> _demoTargets = {
  AssetCategory.crypto: 25.0,
  AssetCategory.stock: 20.0,
  AssetCategory.indexEtf: 20.0,
  AssetCategory.preciousMetal: 10.0,
  AssetCategory.mutualFund: 15.0,
  AssetCategory.cash: 10.0,
};

/// Mengisi data contoh bila database masih kosong; database yang sudah
/// berisi aset tidak disentuh. `true` bila data contoh ditulis.
Future<bool> seedDemoPortfolio({
  required AssetRepository assets,
  required PortfolioRepository portfolio,
  DateTime? now,
}) async {
  if ((await assets.getAssets()).isNotEmpty) {
    return false;
  }

  final today = now ?? DateTime.now();
  final holdings = _demoHoldings();
  for (final holding in holdings) {
    await assets.createAsset(holding.asset);
  }

  final months = _priceFactors.length;
  DateTime recordedAtOf(int i) {
    final monthsAgo = months - 1 - i;
    return monthsAgo == 0
        ? DateTime(today.year, today.month, today.day)
        : DateTime(today.year, today.month - monthsAgo, 15);
  }

  for (final holding in holdings) {
    final isUsd = holding.priceCurrency == 'USD';
    final fxRate = isUsd ? _usdRate : 1.0;

    // Kas tidak di-DCA: saldonya tetap sama dengan modal tiap bulan.
    if (holding.asset.category == AssetCategory.cash) {
      for (var i = 0; i < months; i++) {
        await portfolio.updateAssetValue(
          assetId: holding.asset.id,
          totalValue: holding.totalCost,
          recordedAt: recordedAtOf(i),
          totalCost: holding.totalCost,
          priceCurrency: holding.priceCurrency,
          fxCurrency: isUsd ? 'USD' : null,
          fxRate: isUsd ? _usdRate : null,
        );
      }
      continue;
    }

    // Aset berharga pasar dibeli sampai bulan lalu (lihat [_priceFactors]).
    final buyMonths = holding.asset.marketSymbol != null ? months - 1 : months;
    final meanFactor =
        _priceFactors.take(buyMonths).reduce((a, b) => a + b) / buyMonths;
    // Satuan unit dalam IDR; reksa dana tanpa unit dianggap 1 unit NAB.
    final totalUnits =
        (holding.quantity ?? 1) * lotToShareFactor(holding.asset.marketSymbol);
    final averageUnitPrice = holding.totalCost / totalUnits;
    final unitsPerBuy = totalUnits / buyMonths;

    var units = 0.0;
    var cost = 0.0;
    for (var i = 0; i < buyMonths; i++) {
      final unitPrice = averageUnitPrice * _priceFactors[i] / meanFactor;
      units += unitsPerBuy;
      cost += unitsPerBuy * unitPrice;
      final lots = units / lotToShareFactor(holding.asset.marketSymbol);
      await portfolio.updateAssetValue(
        assetId: holding.asset.id,
        totalValue: (units * unitPrice).roundToDouble(),
        recordedAt: recordedAtOf(i),
        totalCost: cost.roundToDouble(),
        quantity: holding.quantity == null ? null : lots,
        avgBuyPrice: holding.quantity == null ? null : cost / units / fxRate,
        priceCurrency: holding.priceCurrency,
        fxCurrency: isUsd ? 'USD' : null,
        fxRate: isUsd ? _usdRate : null,
      );
    }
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
