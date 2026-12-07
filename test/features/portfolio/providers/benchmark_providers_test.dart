import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sararia_portfolio/features/market/data/market_repository.dart';
import 'package:sararia_portfolio/features/market/data/models/chart_range.dart';
import 'package:sararia_portfolio/features/market/data/models/market_quote.dart';
import 'package:sararia_portfolio/features/market/data/models/price_series.dart';
import 'package:sararia_portfolio/features/market/providers/market_providers.dart';
import 'package:sararia_portfolio/features/portfolio/data/models/asset.dart';
import 'package:sararia_portfolio/features/portfolio/data/models/holding.dart';
import 'package:sararia_portfolio/features/portfolio/data/models/portfolio_position.dart';
import 'package:sararia_portfolio/features/portfolio/data/models/portfolio_snapshot.dart';
import 'package:sararia_portfolio/features/portfolio/data/portfolio_overview.dart';
import 'package:sararia_portfolio/features/portfolio/domain/domain.dart';
import 'package:sararia_portfolio/features/portfolio/providers/benchmark_providers.dart';
import 'package:sararia_portfolio/features/portfolio/providers/overview_providers.dart';
import 'package:sararia_portfolio/features/portfolio/providers/portfolio_providers.dart';
import 'package:sararia_portfolio/features/portfolio/providers/transaction_controller.dart';

import '../../../helpers/fake_transaction_repository.dart';

final _now = DateTime(2026, 11, 5, 12);

const _bbca = Asset(
  id: 'bbca',
  name: 'BCA',
  code: 'BBCA',
  category: AssetCategory.stock,
  marketSymbol: 'BBCA.JK',
);
const _cash = Asset(
  id: 'cash',
  name: 'Kas',
  code: 'KAS',
  category: AssetCategory.cash,
);

Tx _buy(String id, String asset, DateTime at, double qty, double price) => Tx(
  id: id,
  assetId: asset,
  type: TxType.buy,
  quantity: qty,
  pricePerUnit: price,
  amount: qty * (asset == 'bbca' ? 100 : 1) * price,
  occurredAt: at,
  createdAt: at,
);

PortfolioPosition _position(Asset asset, double value, {double? quantity}) =>
    PortfolioPosition(
      asset: asset,
      holding: Holding(
        assetId: asset.id,
        currentValue: value,
        lastUpdatedAt: _now,
        quantity: quantity,
      ),
      allocationPercentage: 0,
    );

ProviderContainer _container({
  required List<Asset> assets,
  required List<Tx> txs,
  required List<PortfolioPosition> positions,
  Map<String, List<ManualPrice>> manual = const {},
  Map<String, List<DayPrice>> closes = const {},
  List<PortfolioSnapshot> snapshots = const [],
  Map<String, MarketQuote> quotes = const {},
}) {
  final container = ProviderContainer(
    overrides: [
      nowProvider.overrideWithValue(_now),
      portfolioChangesProvider.overrideWith((ref) => Stream.value(0)),
      assetListProvider.overrideWith((ref) async => assets),
      transactionRepositoryProvider.overrideWithValue(
        FakeTransactionRepository(transactions: txs, manualPrices: manual),
      ),
      marketRepositoryProvider.overrideWithValue(_FakeMarket(closes)),
      positionListProvider.overrideWith((ref) async => positions),
      portfolioHistoryProvider.overrideWith((ref) async => snapshots),
      holdingQuotesProvider.overrideWith(
        (ref) => Stream.value((
          quotes: quotes,
          freshSymbols: <String>{},
          isFetching: false,
        )),
      ),
    ],
  );
  addTearDown(container.dispose);
  return container;
}

void main() {
  final closes = {
    'BBCA.JK': [
      for (var d = 1; d <= 4; d++) DayPrice(20261100 + d, 9000.0 + d * 50),
    ],
    '^JKSE': [
      for (var d = 1; d <= 4; d++) DayPrice(20261100 + d, 7000.0 + d * 10),
    ],
    '^GSPC': [
      for (var d = 1; d <= 4; d++) DayPrice(20261100 + d, 5000.0 + d * 10),
    ],
    'USDIDR=X': [
      for (var d = 1; d <= 4; d++) DayPrice(20261100 + d, 16000),
    ],
  };

  ProviderContainer build({List<Tx>? txs}) => _container(
    assets: [_bbca],
    txs: txs ?? [_buy('t1', 'bbca', DateTime(2026, 11), 10, 9000)],
    positions: [_position(_bbca, 10 * 100 * 9300, quantity: 10)],
    closes: closes,
  );

  test('comparison is null before any non-cash buy', () async {
    final container = _container(
      assets: [_bbca, _cash],
      txs: const [],
      positions: const [],
    );
    expect(
      await container.read(benchmarkChartProvider(CompareRange.all).future),
      isNull,
    );
    expect(
      await container.read(
        benchmarkChartProvider(CompareRange.all).future,
      ),
      isNull,
    );
  });

  test('portfolio row is the time-weighted return of the ALL chart', () async {
    final container = build();
    final rows = (await container.read(
      benchmarkChartProvider(CompareRange.all).future,
    ))!.rows;
    final chart = (await container.read(
      benchmarkChartProvider(CompareRange.all).future,
    ))!;
    expect(rows.length, 4);
    expect(rows.first.benchmark, isNull);
    expect(rows.first.percent, chart.portfolio.last);
    expect(rows.map((r) => r.benchmark), [null, ...Benchmark.values]);
  });

  test('benchmarks follow closes; USD one is converted with fx', () async {
    final container = build();
    final rows = (await container.read(
      benchmarkChartProvider(CompareRange.all).future,
    ))!.rows;
    // IHSG: beli di 7010 (11/01), hari ini memakai penutupan 11/04 (7040).
    expect(rows[1].percent, closeTo((7040 / 7010 - 1) * 100, 1e-6));
    // S&P: kurs tetap, jadi hanya harga yang berubah.
    expect(rows[2].percent, closeTo((5040 / 5010 - 1) * 100, 1e-6));
    // Bitcoin tanpa data: tampil kosong.
    expect(rows[3].percent, isNull);
  });

  test('chart ALL ends at the since-start numbers', () async {
    final container = build();
    final rows = (await container.read(
      benchmarkChartProvider(CompareRange.all).future,
    ))!.rows;
    final chart = (await container.read(
      benchmarkChartProvider(CompareRange.all).future,
    ))!;
    expect(chart.days.length, 5);
    expect(chart.portfolio.last, closeTo(rows.first.percent!, 1e-9));
    expect(
      chart.benchmarks[Benchmark.ihsg]!.last,
      closeTo(rows[1].percent!, 1e-9),
    );
    expect(
      chart.benchmarks[Benchmark.bitcoin]!.every((v) => v == null),
      isTrue,
    );
    expect(chart.rows.first.percent, rows.first.percent);
  });

  test(
    '30D window older than the first buy starts at the first-day value',
    () async {
      final container = build();
      final chart = (await container.read(
        benchmarkChartProvider(CompareRange.month).future,
      ))!;
      final all = (await container.read(
        benchmarkChartProvider(CompareRange.all).future,
      ))!;
      expect(chart.days, all.days);
      expect(chart.portfolio.first, 0);
      expect(chart.rows.length, 4);
    },
  );

  test('1D compares the last 24 hours with the Home chart', () async {
    PricePoint p(int hour, double close) =>
        PricePoint(time: DateTime(2026, 11, 5, hour), close: close);
    final times = [p(0, 0), p(6, 0), p(12, 0)].map((e) => e.time);
    final seriesBySymbol = {
      '^JKSE': [p(0, 7000), p(12, 7070)],
      '^GSPC': [p(0, 5000), p(6, 5050)],
      'USDIDR=X': [p(0, 16000), p(12, 16160)],
      'BTC-USD': <PricePoint>[],
    };
    final container = ProviderContainer(
      overrides: [
        allTransactionsProvider.overrideWith(
          (ref) async => [_buy('t1', 'bbca', DateTime(2026, 11), 10, 9000)],
        ),
        assetListProvider.overrideWith((ref) async => [_bbca]),
        intradayChartProvider.overrideWith(
          (ref) async => PortfolioChartData(
            points: [
              for (final (i, time) in times.indexed)
                PricePoint(time: time, close: 1000.0 + i * 10),
            ],
            incomplete: false,
          ),
        ),
        priceChartProvider.overrideWith(
          (ref, args) async => PriceSeries(
            symbol: args.symbol,
            currency: 'IDR',
            range: args.range,
            points: seriesBySymbol[args.symbol]!,
          ),
        ),
      ],
    );
    addTearDown(container.dispose);

    final chart = (await container.read(
      benchmarkChartProvider(CompareRange.day).future,
    ))!;

    expect(chart.days, times.toList());
    // Portofolio: 1000 -> 1020, sama dengan perubahan 24 jam di Beranda.
    expect(chart.rows.first.percent, closeTo(2, 1e-9));
    expect(chart.benchmarks[Benchmark.ihsg]!.last, closeTo(1, 1e-9));
    // S&P 500: harga +1% lalu datar, kurs +1%.
    expect(
      chart.benchmarks[Benchmark.sp500]!.last,
      closeTo((1.01 * 1.01 - 1) * 100, 1e-9),
    );
    expect(chart.rows.last.percent, isNull);
  });

  group('portfolioRangeReturnProvider', () {
    test('time-weighted series equals the comparison page', () async {
      final container = build();
      // 1D keduanya memakai seri 24 jam; lihat tes last24hComparison.
      for (final range in PortfolioChartRange.values.skip(1)) {
        final chart = (await container.read(
          benchmarkChartProvider(range.compareRange).future,
        ))!;
        final result = (await container.read(
          portfolioRangeReturnProvider(range).future,
        ))!;
        expect(
          result.series.last.percent,
          chart.rows.first.percent,
          reason: '$range',
        );
      }
    });

    test('percent follows the capital-based points', () async {
      final container = build();
      for (final range in PortfolioChartRange.values.skip(1).take(5)) {
        final result = (await container.read(
          portfolioRangeReturnProvider(range).future,
        ))!;
        expect(result.percent, result.points.last.percent, reason: '$range');
        expect(result.amount, result.points.last.amount, reason: '$range');
      }
    });

    test('a short window is flow-adjusted and matches percent', () async {
      final container = build();
      final result = (await container.read(
        portfolioRangeReturnProvider(PortfolioChartRange.day).future,
      ))!;
      // 11/04 -> 11/05: tanpa transaksi baru, untung = selisih nilai.
      expect(result.series.first.percent, 0);
      expect(result.series.first.amount, closeTo(0, 1e-6));
      expect(result.amount, isNotNull);
      expect(result.at(DateTime(2026, 11, 4))!.amount, closeTo(0, 1e-6));
      expect(result.at(DateTime(2026, 10, 2)), isNull);
    });

    test(
      'month (older than first buy) amount excludes the first-day gain',
      () async {
        final container = build();
        final result = (await container.read(
          portfolioRangeReturnProvider(PortfolioChartRange.month).future,
        ))!;
        final pnl = (await container.read(totalPnlProvider.future))!;
        final first = (await container.read(
          portfolioBenchPointsProvider.future,
        ))!.first;
        expect(
          result.amount,
          closeTo(pnl.total - (first.value - first.cost), 1e-6),
        );
      },
    );

    test('all uses the total P/L amount', () async {
      final container = build();
      final result = (await container.read(
        portfolioRangeReturnProvider(PortfolioChartRange.all).future,
      ))!;
      final pnl = (await container.read(totalPnlProvider.future))!;
      expect(result.amount, pnl.total);
      final bench = (await container.read(
        portfolioBenchPointsProvider.future,
      ))!;
      // Persen terhadap uang bersih yang masuk, sejalan dengan rupiahnya.
      expect(result.percent, closeTo(pnl.total / bench.last.cost * 100, 1e-9));
    });

    test('is null before any transaction', () async {
      final container = _container(
        assets: [_bbca],
        txs: const [],
        positions: const [],
        closes: closes,
      );
      expect(
        await container.read(
          portfolioRangeReturnProvider(PortfolioChartRange.month).future,
        ),
        isNull,
      );
    });
  });

  test('startOf: ytd begins on Dec 31 of previous year, all is null', () {
    final now = DateTime(2026, 5, 20);
    expect(CompareRange.ytd.startOf(now), DateTime(2025, 12, 31));
    expect(CompareRange.day.startOf(now), DateTime(2026, 5, 19));
    expect(CompareRange.week.startOf(now), DateTime(2026, 5, 13));
    expect(CompareRange.all.startOf(now), isNull);
  });

  test(
    'offline without data for any benchmark gives nulls, not errors',
    () async {
      final container = _container(
        assets: [_bbca],
        txs: [_buy('t1', 'bbca', DateTime(2026, 11), 10, 9000)],
        positions: [_position(_bbca, 10 * 100 * 9300, quantity: 10)],
      );
      final rows = (await container.read(
        benchmarkChartProvider(CompareRange.all).future,
      ))!.rows;
      expect(rows.skip(1).every((r) => r.percent == null), isTrue);
    },
  );
}

class _FakeMarket implements MarketRepository {
  _FakeMarket(this.closes);

  final Map<String, List<DayPrice>> closes;

  @override
  Future<List<DayPrice>> getDailyCloses(
    String symbol, {
    required DateTime from,
  }) async => closes[symbol] ?? const [];

  @override
  Future<MarketQuote?> getCachedQuote(String symbol) async => null;

  @override
  Future<QuoteResult> getQuote(String symbol) => throw UnimplementedError();

  @override
  Future<PriceSeries> getChart(String symbol, ChartRange range) =>
      throw UnimplementedError();
}
