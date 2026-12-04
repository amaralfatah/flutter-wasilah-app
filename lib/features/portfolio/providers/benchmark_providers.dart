import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sararia_portfolio/features/market/providers/market_providers.dart';
import 'package:sararia_portfolio/features/portfolio/data/market_valuation.dart';
import 'package:sararia_portfolio/features/portfolio/data/models/asset.dart';
import 'package:sararia_portfolio/features/portfolio/data/portfolio_overview.dart';
import 'package:sararia_portfolio/features/portfolio/domain/domain.dart';
import 'package:sararia_portfolio/features/portfolio/providers/overview_providers.dart';
import 'package:sararia_portfolio/features/portfolio/providers/portfolio_providers.dart';

// Perbandingan portofolio dengan IHSG, S&P 500, dan Bitcoin. Simulasinya ada
// di domain/benchmark.dart; di sini hanya mengambil data dan merangkainya.

/// Pembanding pasar.
enum Benchmark {
  ihsg('^JKSE', usd: false),
  sp500('^GSPC', usd: true),
  bitcoin('BTC-USD', usd: true);

  const Benchmark(this.symbol, {required this.usd});

  final String symbol;

  /// Harga dalam USD, jadi perlu kurs ke rupiah.
  final bool usd;

  String? get fxSymbol => usd ? fxSymbolOf('USD') : null;
}

/// Rentang grafik Perbandingan: 1D 1W 1M 3M YTD 1Y All.
enum CompareRange {
  day,
  week,
  month,
  quarter,
  ytd,
  year,
  all;

  /// Hari awal rentang (tanggal saja); `null` untuk All (sejak awal).
  /// YTD mulai dari 31 Desember tahun lalu.
  /// 1D membandingkan dengan penutupan hari sebelumnya.
  DateTime? startOf(DateTime now) => switch (this) {
    day => DateTime(now.year, now.month, now.day - 1),
    week => DateTime(now.year, now.month, now.day - 7),
    month => DateTime(now.year, now.month, now.day - 30),
    quarter => DateTime(now.year, now.month, now.day - 90),
    ytd => ytdStart(now),
    year => DateTime(now.year, now.month, now.day - 365),
    all => null,
  };
}

/// Satu baris perbandingan. [benchmark] `null` berarti portofolio sendiri;
/// [percent] `null` bila belum bisa dihitung (mis. offline tanpa data).
class ComparisonRow {
  const ComparisonRow({
    required this.benchmark,
    required this.percent,
    this.incomplete = false,
  });

  final Benchmark? benchmark;
  final double? percent;

  /// Data pembanding baru dimulai setelah pembelian pertama.
  final bool incomplete;
}

/// Simulasi tiap pembanding dari transaksi pertama sampai hari ini; `null`
/// bila belum ada Beli non-kas. Nilai peta `null` bila data pembanding
/// tidak ada.
final benchmarkSimsProvider = FutureProvider<Map<Benchmark, BenchmarkSim?>?>((
  ref,
) async {
  final txs = await ref.watch(allTransactionsProvider.future);
  final assets = await ref.watch(assetListProvider.future);
  final now = ref.watch(nowProvider);
  final market = ref.read(marketRepositoryProvider);

  final cashIds = {
    for (final asset in assets)
      if (asset.category == AssetCategory.cash) asset.id,
  };
  final trades = txs.where(
    (tx) => tx.type == TxType.buy && !cashIds.contains(tx.assetId),
  );
  if (trades.isEmpty) {
    return null;
  }
  final first = trades
      .map((tx) => tx.occurredAt)
      .reduce((a, b) => a.isBefore(b) ? a : b);
  final from = DateTime(first.year, first.month, first.day);

  Future<List<DayPrice>?> closes(String symbol) async {
    try {
      return await market.getDailyCloses(symbol, from: from);
    } on Object {
      return null;
    }
  }

  final fx = await closes(fxSymbolOf('USD'));
  final entries = await Future.wait([
    for (final benchmark in Benchmark.values)
      closes(benchmark.symbol).then(
        (list) => MapEntry(
          benchmark,
          simulateBenchmark(
            txs: txs,
            cashAssetIds: cashIds,
            closes: list,
            fxCloses: benchmark.usd ? (fx ?? const []) : null,
            to: now,
          ),
        ),
      ),
  ]);
  return Map.fromEntries(entries);
});

/// Return sejak awal: Portofolio saya, IHSG, S&P 500, Bitcoin. `null`
/// sampai ada Beli non-kas. Angka portofolio diambil dari [totalPnlProvider]
/// supaya sama dengan Total untung/rugi di Beranda.
final benchmarkComparisonProvider = FutureProvider<List<ComparisonRow>?>((
  ref,
) async {
  final sims = await ref.watch(benchmarkSimsProvider.future);
  if (sims == null) {
    return null;
  }
  final pnl = await ref.watch(totalPnlProvider.future);
  return [
    ComparisonRow(benchmark: null, percent: pnl?.percent),
    for (final benchmark in Benchmark.values)
      ComparisonRow(
        benchmark: benchmark,
        percent: sims[benchmark]?.sinceInceptionPercent,
        incomplete: sims[benchmark]?.incomplete ?? false,
      ),
  ];
});

/// Titik harian portofolio (nilai, modal bersih, modal beli) dari hari
/// transaksi pertama; `null` bila belum ada transaksi. Dipakai Perbandingan
/// dan Beranda supaya return per rentang sama.
final portfolioBenchPointsProvider = FutureProvider<List<BenchPoint>?>((
  ref,
) async {
  final history = await ref.watch(portfolioValueHistoryProvider.future);
  final series = await ref.watch(dailySeriesProvider.future);
  final txs = await ref.watch(allTransactionsProvider.future);
  final assets = await ref.watch(assetListProvider.future);
  final firstDay = series.firstDay;
  if (firstDay == null) {
    return null;
  }
  final txByAsset = <String, List<Tx>>{};
  for (final tx in txs) {
    (txByAsset[tx.assetId] ??= []).add(tx);
  }
  return portfolioBenchPoints(
    daily: history.points
        .where((p) => dayKeyOf(p.day) >= dayKeyOf(firstDay))
        .toList(),
    txByAsset: txByAsset,
    lotFactors: {
      for (final asset in assets)
        asset.id: lotToShareFactor(asset.marketSymbol),
    },
    cashAssetIds: {
      for (final asset in assets)
        if (asset.category == AssetCategory.cash) asset.id,
    },
  );
});

/// Return portofolio Beranda untuk satu rentang.
class RangeReturn {
  const RangeReturn({
    required this.amount,
    required this.percent,
    required this.series,
  });

  /// Untung/rugi IDR rentang itu; `null` bila belum bisa dihitung.
  final double? amount;
  final double? percent;

  /// Return per hari dari awal rentang (untuk geser grafik).
  final List<ReturnPoint> series;

  /// Titik pada [day]; `null` bila hari itu di luar seri.
  ReturnPoint? at(DateTime day) {
    final key = dayKeyOf(day);
    for (final point in series) {
      if (dayKeyOf(point.day) == key) {
        return point;
      }
    }
    return null;
  }
}

/// Pasangan rentang Beranda di halaman Perbandingan (aturan tanggal awal
/// yang sama).
extension PortfolioChartRangeCompare on PortfolioChartRange {
  CompareRange get compareRange => CompareRange.values.byName(name);
}

/// Return portofolio untuk satu rentang Beranda, dengan seri yang sama dengan
/// "Portofolio saya" di Perbandingan, jadi persennya identik. Untung/rugi
/// disesuaikan arus modal (beli, jual, setoran kas tidak dianggap untung).
/// All memakai [totalPnlProvider] seperti tabel Perbandingan. `null` bila
/// belum ada transaksi.
final FutureProviderFamily<RangeReturn?, PortfolioChartRange>
portfolioRangeReturnProvider =
    FutureProvider.family<RangeReturn?, PortfolioChartRange>((
      ref,
      range,
    ) async {
      final bench = await ref.watch(portfolioBenchPointsProvider.future);
      if (bench == null) {
        return null;
      }
      final now = ref.watch(nowProvider);
      final series = returnSeries(
        bench,
        startDay: range.compareRange.startOf(now),
      );
      if (range == PortfolioChartRange.all) {
        final pnl = await ref.watch(totalPnlProvider.future);
        return RangeReturn(
          amount: pnl?.total,
          percent: pnl?.percent,
          series: series,
        );
      }
      final last = series.isEmpty ? null : series.last;
      return RangeReturn(
        amount: last?.amount,
        percent: last?.percent,
        series: series,
      );
    });

/// Data grafik Perbandingan untuk satu rentang. Semua garis searah [days];
/// nilai `null` = tak ada data pada hari itu.
class BenchmarkChartData {
  const BenchmarkChartData({
    required this.days,
    required this.portfolio,
    required this.benchmarks,
    required this.rows,
  });

  final List<DateTime> days;
  final List<double?> portfolio;
  final Map<Benchmark, List<double?>> benchmarks;

  /// Return rentang itu untuk tabel: portofolio lalu tiga pembanding.
  final List<ComparisonRow> rows;
}

/// Seri return untuk portofolio dan pembanding. ALL = sejak awal; rentang
/// lain dihitung `periodReturn` dari awal rentang. `null` bila belum ada
/// Beli non-kas.
final FutureProviderFamily<BenchmarkChartData?, CompareRange>
benchmarkChartProvider =
    FutureProvider.family<BenchmarkChartData?, CompareRange>((
      ref,
      range,
    ) async {
      final sims = await ref.watch(benchmarkSimsProvider.future);
      if (sims == null) {
        return null;
      }
      final comparison = await ref.watch(benchmarkComparisonProvider.future);
      final now = ref.watch(nowProvider);
      if (await ref.watch(portfolioBenchPointsProvider.future) == null) {
        return null;
      }

      final startDay = range.startOf(now);

      final bench = await ref.watch(portfolioBenchPointsProvider.future);
      final portfolio = returnSeries(bench ?? const [], startDay: startDay);

      final lines = <Benchmark, List<double?>>{};
      for (final benchmark in Benchmark.values) {
        final sim = sims[benchmark];
        final byDay = {
          if (sim != null)
            for (final point in returnSeries(sim.points, startDay: startDay))
              dayKeyOf(point.day): point.percent,
        };
        lines[benchmark] = [
          for (final point in portfolio) byDay[dayKeyOf(point.day)],
        ];
      }
      final portfolioLine = [for (final point in portfolio) point.percent];

      double? lastOf(List<double?> values) =>
          values.lastWhere((v) => v != null, orElse: () => null);

      final rows = range == CompareRange.all
          ? comparison!
          : [
              ComparisonRow(benchmark: null, percent: lastOf(portfolioLine)),
              for (final benchmark in Benchmark.values)
                ComparisonRow(
                  benchmark: benchmark,
                  percent: lastOf(lines[benchmark]!),
                  incomplete: sims[benchmark]?.incomplete ?? false,
                ),
            ];
      return BenchmarkChartData(
        days: [for (final point in portfolio) point.day],
        portfolio: portfolioLine,
        benchmarks: lines,
        rows: rows,
      );
    });
