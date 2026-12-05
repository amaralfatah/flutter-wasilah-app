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
const _fund = Asset(
  id: 'fund',
  name: 'Reksa Dana',
  code: 'RDPT',
  category: AssetCategory.mutualFund,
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
  Map<String, MarketQuote> cachedQuotes = const {},
}) {
  final container = ProviderContainer(
    overrides: [
      nowProvider.overrideWithValue(_now),
      portfolioChangesProvider.overrideWith((ref) => Stream.value(0)),
      assetListProvider.overrideWith((ref) async => assets),
      transactionRepositoryProvider.overrideWithValue(
        FakeTransactionRepository(transactions: txs, manualPrices: manual),
      ),
      marketRepositoryProvider.overrideWithValue(
        _FakeMarket(closes, cachedQuotes),
      ),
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
  group('portfolioChartProvider', () {
    test(
      'USD-quoted asset bought in IDR: history matches live value '
      '(no jump on the last point)',
      () async {
        const btc = Asset(
          id: 'btc',
          name: 'Bitcoin',
          code: 'BTC',
          category: AssetCategory.crypto,
          marketSymbol: 'BTC-USD',
        );
        // Dibeli dalam IDR, tapi pasar BTC-USD berkuotasi USD.
        final buy = _buy('t1', 'btc', DateTime(2026, 11), 0.015, 900000000);
        final quote = MarketQuote(
          symbol: 'BTC-USD',
          currency: 'USD',
          price: 50000,
          marketTime: _now,
          fetchedAt: _now,
        );
        const live = 0.015 * 50000 * 16000; // harga & kurs datar
        final container = _container(
          assets: [btc],
          txs: [buy],
          positions: [_position(btc, live, quantity: 0.015)],
          closes: {
            'BTC-USD': [
              const DayPrice(20261101, 50000),
              const DayPrice(20261102, 50000),
              const DayPrice(20261103, 50000),
              const DayPrice(20261104, 50000),
            ],
            'USDIDR=X': [
              const DayPrice(20261101, 16000),
              const DayPrice(20261102, 16000),
              const DayPrice(20261103, 16000),
              const DayPrice(20261104, 16000),
            ],
          },
          cachedQuotes: {'BTC-USD': quote},
        );

        final data = await container.read(
          portfolioChartProvider(PortfolioChartRange.all).future,
        );

        expect(data.points.map((p) => p.close), everyElement(live));
      },
    );

    test(
      'values days with market closes and is complete when none is missing',
      () async {
        final container = _container(
          assets: [_bbca],
          txs: [_buy('t1', 'bbca', DateTime(2026, 11), 10, 9000)],
          positions: [_position(_bbca, 10 * 100 * 9300, quantity: 10)],
          closes: {
            'BBCA.JK': [
              const DayPrice(20261101, 9000),
              const DayPrice(20261102, 9100),
              const DayPrice(20261103, 9200),
              const DayPrice(20261104, 9250),
            ],
          },
        );

        final data = await container.read(
          portfolioChartProvider(PortfolioChartRange.all).future,
        );

        expect(data.incomplete, isFalse);
        expect(data.points.map((p) => p.close), [
          10 * 100 * 9000,
          10 * 100 * 9100,
          10 * 100 * 9200,
          10 * 100 * 9250,
          // Hari ini memakai nilai pasar terkini, sama dengan angka di Beranda.
          10 * 100 * 9300,
        ]);
      },
    );

    test('flags incomplete when a held asset has no market close', () async {
      final container = _container(
        assets: [_bbca, _fund],
        txs: [
          _buy('t1', 'bbca', DateTime(2026, 11), 10, 9000),
          _buy('t2', 'fund', DateTime(2026, 11), 100, 1000),
        ],
        positions: [
          _position(_bbca, 9000000, quantity: 10),
          _position(_fund, 100000, quantity: 100),
        ],
        closes: {
          'BBCA.JK': [const DayPrice(20261101, 9000)],
        },
      );

      final data = await container.read(
        portfolioChartProvider(PortfolioChartRange.week).future,
      );

      // Reksa dana tanpa harga manual dinilai dengan harga transaksinya.
      expect(data.incomplete, isTrue);
      expect(data.points, isNotEmpty);
    });

    test(
      'falls back to old monthly snapshots before the first transaction',
      () async {
        final container = _container(
          assets: [_fund],
          txs: [_buy('t1', 'fund', DateTime(2026, 11), 10, 100)],
          positions: [_position(_fund, 1000, quantity: 10)],
          manual: {
            'fund': [ManualPrice(DateTime(2026, 11), 100, 'IDR')],
          },
          snapshots: [
            PortfolioSnapshot(
              id: 'portfolio-2026-10',
              totalValue: 800,
              recordedAt: DateTime(2026, 10, 31),
            ),
            PortfolioSnapshot(
              id: 'portfolio-2026-09',
              totalValue: 700,
              recordedAt: DateTime(2026, 9, 30),
            ),
            // Sesudah transaksi pertama: seri harian yang dipakai.
            PortfolioSnapshot(
              id: 'portfolio-2026-11',
              totalValue: 99999,
              recordedAt: DateTime(2026, 11, 3),
            ),
          ],
        );

        final all = await container.read(
          portfolioChartProvider(PortfolioChartRange.all).future,
        );
        expect(all.points.take(2).map((p) => p.close), [700, 800]);
        expect(all.points.map((p) => p.close), isNot(contains(99999)));
        // Titik bulanan lama tidak membuat grafik dianggap tidak lengkap.
        expect(all.incomplete, isFalse);
        expect(all.points, hasLength(2 + 5));

        final week = await container.read(
          portfolioChartProvider(PortfolioChartRange.week).future,
        );
        // 7D (sejak 29 Okt) memuat titik bulanan 31 Okt, lalu hari-hari Nov.
        expect(week.points.first.time, DateTime(2026, 10, 31));
        expect(week.points, hasLength(1 + 5));
      },
    );

    test('24H is empty when no held asset has intraday data', () async {
      final container = _container(
        assets: [_fund],
        txs: [_buy('t1', 'fund', DateTime(2026, 11), 10, 100)],
        positions: [_position(_fund, 1000, quantity: 10)],
      );

      final data = await container.read(
        portfolioChartProvider(PortfolioChartRange.day).future,
      );
      expect(data.points, isEmpty);
    });
  });

  group('return rows', () {
    test('monthly and yearly rows come from month-end values', () async {
      final container = _container(
        assets: [_fund, _cash],
        txs: [
          _buy('t1', 'fund', DateTime(2026, 10, 10), 10, 100),
          _buy('t2', 'cash', DateTime(2026, 10, 12), 5000, 1),
        ],
        positions: [
          _position(_fund, 1210, quantity: 10),
          _position(_cash, 5000, quantity: 5000),
        ],
        manual: {
          'fund': [
            ManualPrice(DateTime(2026, 10, 10), 100, 'IDR'),
            ManualPrice(DateTime(2026, 10, 31), 110, 'IDR'),
          ],
        },
      );

      final monthly = await container.read(
        returnsProvider(ReturnPeriod.monthly).future,
      );
      expect(monthly.map((r) => r.period), [
        DateTime(2026, 11),
        DateTime(2026, 10),
      ]);
      // Akhir Oktober: 1.100 + kas 5.000. Hari ini: 1.210 + kas 5.000.
      expect(monthly.map((r) => r.value), [6210, 6100]);
      // Setoran kas ikut terhitung sebagai perubahan nilai.
      expect(monthly.map((r) => r.change), [110, null]);
      expect(monthly[0].percent, closeTo(110 / 6100 * 100, 1e-9));

      final yearly = await container.read(
        returnsProvider(ReturnPeriod.yearly).future,
      );
      expect(yearly.single.period, DateTime(2026));
      expect(yearly.single.value, 6210);
      // Tahun pertama catatan: belum ada pembanding.
      expect(yearly.single.change, isNull);
    });

    test('is empty without transactions or snapshots', () async {
      final container = _container(
        assets: [_fund],
        txs: const [],
        positions: const [],
      );
      expect(
        await container.read(returnsProvider(ReturnPeriod.monthly).future),
        isEmpty,
      );
      expect(
        await container.read(returnsProvider(ReturnPeriod.yearly).future),
        isEmpty,
      );
    });
  });

  group('dayChangeProvider', () {
    test(
      'compares live quotes with the previous close and ignores chart range',
      () async {
        final container = _container(
          assets: [_bbca],
          txs: const [],
          positions: [
            _position(_bbca, 10 * 100 * 9500, quantity: 10).copyWith(
              marketPriceAt: DateTime(2026, 11, 5),
            ),
          ],
          quotes: {
            'BBCA.JK': MarketQuote(
              symbol: 'BBCA.JK',
              currency: 'IDR',
              price: 9500,
              marketTime: _now,
              fetchedAt: _now,
              previousClose: 9400,
            ),
          },
        );
        final subscription = container.listen(dayChangeProvider, (_, _) {});
        addTearDown(subscription.close);
        await Future.wait([
          container.read(positionListProvider.future),
          container.read(holdingQuotesProvider.future),
        ]);

        final change = container.read(dayChangeProvider)!;
        expect(change.amount, closeTo(100000, 1e-6));
        expect(change.percent, closeTo(100000 / 9400000 * 100, 1e-9));
      },
    );
  });
}

class _FakeMarket implements MarketRepository {
  _FakeMarket(this.closes, [this.cachedQuotes = const {}]);

  final Map<String, List<DayPrice>> closes;
  final Map<String, MarketQuote> cachedQuotes;

  @override
  Future<List<DayPrice>> getDailyCloses(
    String symbol, {
    required DateTime from,
  }) async => closes[symbol] ?? const [];

  @override
  Future<MarketQuote?> getCachedQuote(String symbol) async =>
      cachedQuotes[symbol];

  @override
  Future<QuoteResult> getQuote(String symbol) => throw UnimplementedError();

  @override
  Future<PriceSeries> getChart(String symbol, ChartRange range) =>
      throw UnimplementedError();
}
