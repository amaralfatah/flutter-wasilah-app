import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sararia_portfolio/features/market/data/models/chart_range.dart';
import 'package:sararia_portfolio/features/market/data/models/price_series.dart';
import 'package:sararia_portfolio/features/market/providers/market_providers.dart';
import 'package:sararia_portfolio/features/portfolio/data/market_valuation.dart';
import 'package:sararia_portfolio/features/portfolio/data/models/asset.dart';
import 'package:sararia_portfolio/features/portfolio/data/portfolio_overview.dart';
import 'package:sararia_portfolio/features/portfolio/domain/domain.dart';
import 'package:sararia_portfolio/features/portfolio/providers/portfolio_providers.dart';
import 'package:sararia_portfolio/features/portfolio/providers/transaction_controller.dart';

// Provider untuk Beranda: perubahan 24 jam, rincian untung/rugi, grafik
// nilai harian, dan tabel return.

/// Waktu sekarang; dipisah supaya tes bisa menetapkannya.
final nowProvider = Provider<DateTime>((ref) => DateTime.now());

/// Semua transaksi semua aset, terbaru dulu. Ikut segar setiap ada tulis.
final allTransactionsProvider = FutureProvider<List<Tx>>((ref) async {
  ref.watch(portfolioChangesProvider);
  return ref.watch(transactionRepositoryProvider).listTransactions();
});

Map<String, List<Tx>> _byAsset(List<Tx> txs) {
  final result = <String, List<Tx>>{};
  for (final tx in txs) {
    (result[tx.assetId] ??= []).add(tx);
  }
  return result;
}

/// Total untung/rugi (terealisasi + belum terealisasi + dividen) seluruh
/// aset non-kas, termasuk yang sudah terjual habis. `null` bila belum ada
/// transaksi non-kas.
final totalPnlProvider = FutureProvider<TotalPnl?>((ref) async {
  final txs = await ref.watch(allTransactionsProvider.future);
  final assets = await ref.watch(assetListProvider.future);
  final positions = await ref.watch(positionListProvider.future);
  return totalPnlOf(
    txByAsset: _byAsset(txs),
    assets: assets,
    positions: positions,
  );
});

/// Nilai portofolio per hari dari transaksi pertama sampai hari ini, tanpa
/// nilai langsung: harga penutupan harian, harga manual, lalu harga
/// transaksi. Titik hari ini memakai penutupan terakhir; lihat
/// [portfolioValueHistoryProvider] untuk versi yang memakai nilai terkini.
final dailySeriesProvider = FutureProvider<DailySeries>((ref) async {
  final txs = await ref.watch(allTransactionsProvider.future);
  final assets = await ref.watch(assetListProvider.future);
  final now = ref.watch(nowProvider);
  final repository = ref.read(transactionRepositoryProvider);
  final market = ref.read(marketRepositoryProvider);

  final txByAsset = _byAsset(txs);
  if (txs.isEmpty) {
    return const DailySeries(points: [], firstDay: null);
  }
  final firstDay = txs
      .map((tx) => tx.occurredAt)
      .reduce((a, b) => a.isBefore(b) ? a : b);
  final from = DateTime(firstDay.year, firstDay.month, firstDay.day);

  final lotFactors = <String, double>{};
  final symbols = <String, String?>{};
  final fxSymbols = <String, String?>{};
  final cashIds = <String>{};
  final marketSymbols = <String>{};
  final fxSymbolSet = <String>{};
  final manual = <String, List<ManualPrice>>{};
  for (final asset in assets) {
    final assetTxs = txByAsset[asset.id];
    if (assetTxs == null || assetTxs.isEmpty) {
      continue;
    }
    if (asset.category == AssetCategory.cash) {
      cashIds.add(asset.id);
      continue;
    }
    lotFactors[asset.id] = lotToShareFactor(asset.marketSymbol);
    final symbol =
        tracksMarketPrice(asset.category) &&
            (asset.marketSymbol?.isNotEmpty ?? false)
        ? asset.marketSymbol
        : null;
    symbols[asset.id] = symbol;
    if (symbol != null) {
      marketSymbols.add(symbol);
    }
    final trades = assetTxs.where((tx) => tx.type != TxType.dividend).toList()
      ..sort(compareTx);
    // Close pasar berada dalam mata uang quote (BTC-USD = USD), sama dengan
    // yang dipakai nilai langsung; mata uang transaksi hanya cadangan dan
    // untuk harga dari transaksi/manual.
    var quoteCurrency = symbol == null
        ? null
        : (await market.getCachedQuote(symbol))?.currency.trim().toUpperCase();
    if (symbol != null && quoteCurrency == null) {
      // Belum ada quote tersimpan (pasang baru, restore): ambil sekali,
      // supaya close BTC-USD tidak dikira rupiah.
      try {
        quoteCurrency = (await market.getQuote(
          symbol,
        )).quote.currency.trim().toUpperCase();
      } on Object {
        // Offline: pakai mata uang transaksi seperti sebelumnya.
      }
    }
    final currency = (quoteCurrency?.isNotEmpty ?? false)
        ? quoteCurrency
        : trades.lastOrNull?.priceCurrency.trim().toUpperCase();
    final fxSymbol = currency == null || currency.isEmpty || currency == 'IDR'
        ? null
        : fxSymbolOf(currency);
    fxSymbols[asset.id] = fxSymbol;
    if (fxSymbol != null) {
      fxSymbolSet.add(fxSymbol);
    }
    manual[asset.id] = await repository.manualPrices(asset.id);
  }

  final closes = <String, List<DayPrice>>{};
  await Future.wait([
    for (final symbol in {...marketSymbols, ...fxSymbolSet})
      market.getDailyCloses(symbol, from: from).then((list) {
        closes[symbol] = list;
      }),
  ]);

  final points = dailyValueSeries(
    txByAsset: txByAsset,
    lotFactors: lotFactors,
    symbolByAsset: symbols,
    marketCloses: {for (final s in marketSymbols) s: closes[s] ?? const []},
    manualPrices: manual,
    fxSymbolByAsset: fxSymbols,
    fxCloses: {for (final s in fxSymbolSet) s: closes[s] ?? const []},
    cashAssetIds: cashIds,
    from: from,
    to: now,
  );
  return DailySeries(points: points, firstDay: from);
});

class DailySeries {
  const DailySeries({required this.points, required this.firstDay});

  final List<DailyPoint> points;

  /// Hari transaksi pertama; `null` bila belum ada transaksi.
  final DateTime? firstDay;
}

/// Riwayat nilai portofolio: titik bulanan lama sebelum transaksi pertama,
/// lalu titik harian, dengan hari ini memakai nilai pasar terkini (sama
/// dengan angka di Beranda).
class PortfolioValueHistory {
  const PortfolioValueHistory({required this.points});

  final List<DailyPoint> points;
}

final portfolioValueHistoryProvider = FutureProvider<PortfolioValueHistory>((
  ref,
) async {
  final series = await ref.watch(dailySeriesProvider.future);
  final positions = await ref.watch(positionListProvider.future);
  final snapshots = await ref.watch(portfolioHistoryProvider.future);
  final now = ref.watch(nowProvider);

  final live = positions.fold<double>(0, (sum, p) => sum + p.currentValue);
  final points = composeValueHistory(
    daily: series.points,
    snapshots: snapshots,
    firstDay: series.firstDay,
    today: now,
    liveTotal: positions.isEmpty ? null : live,
  );

  return PortfolioValueHistory(points: points);
});

/// Data grafik untuk satu rentang. [incomplete] bila ada titik yang dinilai
/// dengan harga cadangan.
class PortfolioChartData {
  const PortfolioChartData({required this.points, required this.incomplete});

  final List<PricePoint> points;
  final bool incomplete;
}

/// Seri 1D Beranda: 24 jam terakhir. Aset berharga pasar memakai seri
/// 15 menit lima hari dari Yahoo (supaya harga 24 jam lalu ada walau bursa
/// tutup) x jumlah sekarang, ikut kurs bila harganya bukan rupiah; aset
/// lain datar di nilai sekarang. Jendelanya memakai jam saat dihitung, bukan
/// [nowProvider] yang baru diperbarui saat ganti hari; tarik untuk
/// memperbarui ([priceChartProvider] di-invalidate) menggeser jendelanya.
final intradayChartProvider = FutureProvider<PortfolioChartData>((ref) async {
  final positions = await ref.watch(positionListProvider.future);
  final now = DateTime.now();
  Future<PriceSeries> seriesOf(String symbol) => ref.watch(
    priceChartProvider((symbol: symbol, range: ChartRange.oneWeek)).future,
  );

  final holdings = <IntradayHolding>[];
  var flat = 0.0;
  var incomplete = false;
  for (final position in positions) {
    final symbol = marketValuationSymbolOf(position);
    if (symbol == null || !position.isMarketValued) {
      flat += position.currentValue;
      continue;
    }
    final PriceSeries series;
    try {
      series = await seriesOf(symbol);
    } on Object {
      flat += position.currentValue;
      incomplete = true;
      continue;
    }
    final last = series.points.isEmpty ? 0.0 : series.points.last.close;
    if (last <= 0) {
      flat += position.currentValue;
      incomplete = true;
      continue;
    }
    final currency = series.currency.trim().toUpperCase();
    List<PricePoint>? fx;
    if (currency.isNotEmpty && currency != 'IDR') {
      try {
        fx = (await seriesOf(fxSymbolOf(currency))).points;
      } on Object {
        incomplete = true;
      }
    }
    holdings.add((
      points: series.points,
      units: position.currentValue / last,
      fx: fx,
    ));
  }
  return PortfolioChartData(
    points: last24hPortfolioSeries(
      holdings: holdings,
      flatValue: flat,
      now: now,
    ),
    incomplete: incomplete,
  );
});

/// Rentang yang dipilih di Beranda; dipakai bersama oleh grafik nilai dan
/// Return kumulatif, jadi memilih di satu grafik mengubah keduanya.
final homeChartRangeProvider = StateProvider<PortfolioChartRange>(
  (ref) => PortfolioChartRange.day,
);

/// Data grafik Beranda per rentang.
final FutureProviderFamily<PortfolioChartData, PortfolioChartRange>
portfolioChartProvider =
    FutureProvider.family<PortfolioChartData, PortfolioChartRange>((
      ref,
      range,
    ) async {
      if (range == PortfolioChartRange.day) {
        return ref.watch(intradayChartProvider.future);
      }
      final history = await ref.watch(portfolioValueHistoryProvider.future);
      final now = ref.watch(nowProvider);
      final points = pointsInRange(history.points, range, now);
      return PortfolioChartData(
        points: [
          for (final point in points)
            PricePoint(time: point.day, close: point.valueIdr),
        ],
        incomplete: points.any((point) => point.incomplete),
      );
    });

/// Baris tabel perubahan nilai per hari, bulan, atau tahun (terbaru dulu).
final FutureProviderFamily<List<PeriodReturnRow>, ReturnPeriod>
returnsProvider = FutureProvider.family<List<PeriodReturnRow>, ReturnPeriod>((
  ref,
  by,
) async {
  final history = await ref.watch(portfolioValueHistoryProvider.future);
  return periodReturnRows(history.points, by: by);
});
