import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sararia_portfolio/features/market/data/models/chart_range.dart';
import 'package:sararia_portfolio/features/market/data/models/price_series.dart';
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

/// Rentang grafik Return kumulatif: 1D 1W 1M 3M YTD 1Y All.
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
  /// 1D di grafik Return kumulatif memakai 24 jam terakhir
  /// ([last24hComparisonProvider]); tanggal ini untuk return harian lain.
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

  /// Data pembanding baru dimulai setelah hari pertama grafik.
  final bool incomplete;
}

/// Penutupan harian tiap pembanding (dan kurs USD) dari hari transaksi
/// pertama sampai hari ini; `null` bila belum ada Beli non-kas. Nilai peta
/// `null` bila data pembanding tidak bisa diambil.
final benchmarkClosesProvider =
    FutureProvider<
      ({Map<Benchmark, List<DayPrice>?> closes, List<DayPrice>? usd})?
    >((ref) async {
      final txs = await ref.watch(allTransactionsProvider.future);
      final assets = await ref.watch(assetListProvider.future);
      final now = ref.watch(nowProvider);
      final market = ref.read(marketRepositoryProvider);

      final cashIds = {
        for (final asset in assets)
          if (asset.category == AssetCategory.cash) asset.id,
      };
      if (!txs.any(
        (tx) => tx.type == TxType.buy && !cashIds.contains(tx.assetId),
      )) {
        return null;
      }
      final first = txs
          .map((tx) => tx.occurredAt)
          .reduce((a, b) => a.isBefore(b) ? a : b);
      // Beberapa hari lebih awal supaya hari pertama punya penutupan.
      final from = DateTime(first.year, first.month, first.day - 7);

      // Riwayat close hanya sampai kemarin; harga terkini ditambahkan sebagai
      // titik hari ini supaya pembanding sejajar dengan nilai portofolio yang
      // sudah memakai harga hari ini.
      Future<List<DayPrice>?> closes(String symbol) async {
        List<DayPrice> history;
        try {
          history = await market.getDailyCloses(symbol, from: from);
        } on Object {
          return null;
        }
        try {
          final quote = (await market.getQuote(symbol)).quote;
          final today = dayKeyOf(now);
          if (history.isEmpty || history.last.day < today) {
            return [...history, DayPrice(today, quote.price)];
          }
        } on Object {
          // Tanpa harga terkini: pakai close terakhir.
        }
        return history;
      }

      final usd = await closes(fxSymbolOf('USD'));
      final lists = await Future.wait([
        for (final benchmark in Benchmark.values) closes(benchmark.symbol),
      ]);
      return (
        closes: {
          for (final (i, benchmark) in Benchmark.values.indexed)
            benchmark: lists[i],
        },
        usd: usd,
      );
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
    required this.points,
  });

  /// Untung/rugi IDR rentang itu; `null` bila belum bisa dihitung.
  final double? amount;

  /// [amount] dalam persen terhadap modal rentang itu (lihat
  /// [capitalPercent]).
  final double? percent;

  /// Return time-weighted per hari (kartu share kinerja, sama dengan
  /// Perbandingan).
  final List<ReturnPoint> series;

  /// Untung/rugi per hari dari awal rentang dengan persen terhadap modal
  /// (untuk geser grafik Beranda).
  final List<ReturnPoint> points;

  /// Titik [points] pada [day]; `null` bila hari itu di luar seri.
  ReturnPoint? at(DateTime day) {
    final key = dayKeyOf(day);
    for (final point in points) {
      if (dayKeyOf(point.day) == key) {
        return point;
      }
    }
    return null;
  }
}

/// Pasangan rentang Beranda di bagian Return kumulatif (aturan tanggal awal
/// yang sama).
extension PortfolioChartRangeCompare on PortfolioChartRange {
  CompareRange get compareRange => CompareRange.values.byName(name);
}

/// Return portofolio untuk satu rentang Beranda. Untung/rugi disesuaikan arus
/// modal (beli, jual, setoran kas tidak dianggap untung); All memakai jumlah
/// [totalPnlProvider] seperti Total untung/rugi. Persennya terhadap modal
/// rentang itu, jadi sejalan dengan angka rupiahnya; Perbandingan tetap
/// memakai return time-weighted. `null` bila belum ada transaksi.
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
      final startDay = range.compareRange.startOf(now);
      final points = capitalReturnSeries(bench, startDay: startDay);
      final last = points.isEmpty ? null : points.last;
      final pnl = range == PortfolioChartRange.all
          ? await ref.watch(totalPnlProvider.future)
          : null;
      // All: jumlah dari Total untung/rugi, persen terhadap uang bersih
      // yang masuk sejak awal.
      final percent = pnl == null || bench.isEmpty
          ? last?.percent
          : capitalPercent(
              pnl.total,
              BenchPoint(day: bench.first.day, value: 0, cost: 0, bought: 0),
              bench.last,
            );
      return RangeReturn(
        amount: pnl == null ? last?.amount : pnl.total,
        percent: percent,
        series: twrSeries(bench, startDay: startDay),
        points: points,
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

/// Seri return untuk portofolio (time-weighted) dan pembanding (harga
/// indeks), dari awal rentang; All dari hari transaksi pertama. `null` bila
/// belum ada Beli non-kas.
final FutureProviderFamily<BenchmarkChartData?, CompareRange>
benchmarkChartProvider =
    FutureProvider.family<BenchmarkChartData?, CompareRange>((
      ref,
      range,
    ) async {
      if (range == CompareRange.day) {
        return ref.watch(last24hComparisonProvider.future);
      }
      final market = await ref.watch(benchmarkClosesProvider.future);
      if (market == null) {
        return null;
      }
      final bench = await ref.watch(portfolioBenchPointsProvider.future);
      if (bench == null) {
        return null;
      }
      final startDay = range.startOf(ref.watch(nowProvider));
      final portfolio = twrSeries(bench, startDay: startDay);
      final days = [for (final point in portfolio) point.day];

      final lines = <Benchmark, List<double?>>{};
      final incomplete = <Benchmark, bool>{};
      for (final benchmark in Benchmark.values) {
        final closes = market.closes[benchmark];
        final result = indexReturns(
          days,
          closes ?? const [],
          fxCloses: benchmark.usd ? (market.usd ?? const []) : null,
        );
        lines[benchmark] = result.percents;
        incomplete[benchmark] = closes != null && result.incomplete;
      }
      final portfolioLine = [for (final point in portfolio) point.percent];

      double? lastOf(List<double?> values) =>
          values.lastWhere((v) => v != null, orElse: () => null);

      final rows = [
        ComparisonRow(benchmark: null, percent: lastOf(portfolioLine)),
        for (final benchmark in Benchmark.values)
          ComparisonRow(
            benchmark: benchmark,
            percent: lastOf(lines[benchmark]!),
            incomplete: incomplete[benchmark]!,
          ),
      ];
      return BenchmarkChartData(
        days: days,
        portfolio: portfolioLine,
        benchmarks: lines,
        rows: rows,
      );
    });

/// Return kumulatif 1D: 24 jam terakhir, sejajar dengan grafik 1D Beranda.
/// Portofolio memakai [intradayChartProvider] (jumlah aset sekarang, jadi
/// beli/jual tidak mengubah persen), pembanding memakai seri 15 menit
/// lima hari, dikali kurs untuk yang berharga dolar. `null` bila belum ada
/// Beli non-kas, sama dengan rentang lain.
final last24hComparisonProvider = FutureProvider<BenchmarkChartData?>((
  ref,
) async {
  final txs = await ref.watch(allTransactionsProvider.future);
  final assets = await ref.watch(assetListProvider.future);
  final cashIds = {
    for (final asset in assets)
      if (asset.category == AssetCategory.cash) asset.id,
  };
  if (!txs.any(
    (tx) => tx.type == TxType.buy && !cashIds.contains(tx.assetId),
  )) {
    return null;
  }

  final chart = await ref.watch(intradayChartProvider.future);
  final points = chart.points;
  final times = [for (final point in points) point.time];
  final base = points.isEmpty ? 0.0 : points.first.close;
  final portfolio = [
    for (final point in points) _percentFrom(base, point.close),
  ];

  Future<List<PricePoint>?> seriesOf(String symbol) async {
    try {
      final series = await ref.watch(
        priceChartProvider((symbol: symbol, range: ChartRange.oneWeek)).future,
      );
      return series.points.isEmpty ? null : series.points;
    } on Object {
      return null;
    }
  }

  final usd = await seriesOf(fxSymbolOf('USD'));
  final lines = <Benchmark, List<double?>>{};
  for (final benchmark in Benchmark.values) {
    final prices = await seriesOf(benchmark.symbol);
    final fx = benchmark.usd ? usd : const <PricePoint>[];
    if (prices == null || fx == null || times.isEmpty) {
      lines[benchmark] = List.filled(times.length, null);
      continue;
    }
    double valueAt(DateTime time) =>
        closeAt(prices, time) * (fx.isEmpty ? 1 : closeAt(fx, time));
    final start = valueAt(times.first);
    lines[benchmark] = [
      for (final time in times) _percentFrom(start, valueAt(time)),
    ];
  }

  double? lastOf(List<double?> values) =>
      values.lastWhere((v) => v != null, orElse: () => null);
  return BenchmarkChartData(
    days: times,
    portfolio: portfolio,
    benchmarks: lines,
    rows: [
      ComparisonRow(benchmark: null, percent: lastOf(portfolio)),
      for (final benchmark in Benchmark.values)
        ComparisonRow(
          benchmark: benchmark,
          percent: lastOf(lines[benchmark]!),
        ),
    ],
  );
});

/// Persen perubahan dari [start] ke [value]; `null` bila [start] nol.
double? _percentFrom(double start, double value) =>
    start == 0 ? null : (value / start - 1) * 100;

/// Garis modal + kas untuk grafik Beranda, searah dengan titik
/// [portfolioChartProvider] pada rentang itu: uang bersih yang masuk (saldo kas
/// ditambah beli dikurangi hasil jual aset non-kas), jadi jarak garis nilai
/// ke garis ini adalah untung/rugi. 1D datar di modal terakhir. `null` pada
/// hari sebelum transaksi pertama; `null` seluruhnya bila belum ada
/// transaksi.
final FutureProviderFamily<List<double?>?, PortfolioChartRange>
portfolioCostLineProvider =
    FutureProvider.family<List<double?>?, PortfolioChartRange>((
      ref,
      range,
    ) async {
      final chart = await ref.watch(portfolioChartProvider(range).future);
      final bench = await ref.watch(portfolioBenchPointsProvider.future);
      if (bench == null || bench.isEmpty || chart.points.isEmpty) {
        return null;
      }
      if (range == PortfolioChartRange.day) {
        return List<double?>.filled(chart.points.length, bench.last.cost);
      }
      final costByDay = {for (final p in bench) dayKeyOf(p.day): p.cost};
      return [for (final p in chart.points) costByDay[dayKeyOf(p.time)]];
    });
