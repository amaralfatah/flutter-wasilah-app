import 'package:flutter_wasilah_app/features/portfolio/data/market_valuation.dart';
import 'package:flutter_wasilah_app/features/portfolio/data/models/allocation_target.dart';
import 'package:flutter_wasilah_app/features/portfolio/data/models/asset.dart';
import 'package:flutter_wasilah_app/features/portfolio/data/repository/asset_repository.dart';
import 'package:flutter_wasilah_app/features/portfolio/data/repository/portfolio_repository.dart';

/// Isi database dengan data contoh untuk pengujian manual di emulator
/// (`flutter run --dart-define=SEED_DEMO=true`). Hanya berjalan di debug.
const seedDemoData = bool.fromEnvironment('SEED_DEMO');

/// Kurs USD contoh; nilai aset USD dikonversi dengan kurs ini.
const _usdRate = 16000.0;

/// Kenaikan nilai per bulan, dari 5 bulan lalu sampai bulan ini, supaya
/// grafik histori dan untung/rugi punya bentuk.
const _monthlyFactors = [0.88, 0.94, 0.91, 0.99, 1.04, 1.08];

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
      avgBuyPrice: 1450000000,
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
      avgBuyPrice: 2800,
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
      avgBuyPrice: 9200,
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
      avgBuyPrice: 520,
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

  // Histori bulanan dari yang terlama; bulan ini dicatat per hari ini.
  for (var i = 0; i < _monthlyFactors.length; i++) {
    final monthsAgo = _monthlyFactors.length - 1 - i;
    final recordedAt = monthsAgo == 0
        ? DateTime(today.year, today.month, today.day)
        : DateTime(today.year, today.month - monthsAgo, 15);
    for (final holding in holdings) {
      final isCash = holding.asset.category == AssetCategory.cash;
      final isUsd = holding.priceCurrency == 'USD';
      await portfolio.updateAssetValue(
        assetId: holding.asset.id,
        // Kas tak untung/rugi: nilainya tetap sama dengan modal.
        totalValue: isCash
            ? holding.totalCost
            : (holding.totalCost * _monthlyFactors[i]).roundToDouble(),
        recordedAt: recordedAt,
        totalCost: holding.totalCost,
        quantity: holding.quantity,
        avgBuyPrice: holding.avgBuyPrice,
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
