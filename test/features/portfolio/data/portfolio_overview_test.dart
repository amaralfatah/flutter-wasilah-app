import 'package:flutter_test/flutter_test.dart';
import 'package:sararia_portfolio/features/market/data/models/market_quote.dart';
import 'package:sararia_portfolio/features/market/data/models/price_series.dart';
import 'package:sararia_portfolio/features/portfolio/data/models/asset.dart';
import 'package:sararia_portfolio/features/portfolio/data/models/holding.dart';
import 'package:sararia_portfolio/features/portfolio/data/models/portfolio_position.dart';
import 'package:sararia_portfolio/features/portfolio/data/models/portfolio_snapshot.dart';
import 'package:sararia_portfolio/features/portfolio/data/portfolio_overview.dart';
import 'package:sararia_portfolio/features/portfolio/domain/domain.dart';

Tx _tx(
  String id,
  String asset,
  TxType type,
  DateTime at, {
  double qty = 0,
  double price = 0,
  double amount = 0,
  double lot = 1,
}) => Tx(
  id: id,
  assetId: asset,
  type: type,
  quantity: qty,
  pricePerUnit: price,
  amount: type == TxType.dividend ? amount : qty * lot * price,
  occurredAt: at,
  createdAt: at,
);

PortfolioPosition _position(
  String id,
  AssetCategory category,
  double value, {
  String? symbol,
  double? quantity,
  double? cost,
  DateTime? marketPriceAt,
}) => PortfolioPosition(
  asset: Asset(
    id: id,
    name: id,
    code: id.toUpperCase(),
    category: category,
    marketSymbol: symbol,
  ),
  holding: Holding(
    assetId: id,
    currentValue: value,
    lastUpdatedAt: DateTime(2026, 12),
    quantity: quantity,
    totalCost: cost,
  ),
  allocationPercentage: 0,
  marketPriceAt: marketPriceAt,
);

MarketQuote _quote(
  String symbol,
  double price,
  double? previous, {
  String currency = 'IDR',
}) => MarketQuote(
  symbol: symbol,
  currency: currency,
  price: price,
  marketTime: DateTime(2026, 12, 4, 15),
  fetchedAt: DateTime(2026, 12, 4, 15),
  previousClose: previous,
);

void main() {
  group('totalPnlOf', () {
    final assets = [
      const Asset(
        id: 'a',
        name: 'A',
        code: 'A',
        category: AssetCategory.mutualFund,
      ),
      const Asset(
        id: 'b',
        name: 'B',
        code: 'B',
        category: AssetCategory.mutualFund,
      ),
      const Asset(
        id: 'cash',
        name: 'Kas',
        code: 'KAS',
        category: AssetCategory.cash,
      ),
    ];

    test(
      'sums unrealized, realized and dividends incl. a fully sold asset',
      () {
        final txs = {
          'a': [
            _tx(
              'a1',
              'a',
              TxType.buy,
              DateTime(2026, 1, 5),
              qty: 10,
              price: 1000,
            ),
            _tx(
              'a2',
              'a',
              TxType.sell,
              DateTime(2026, 2, 5),
              qty: 4,
              price: 1500,
            ),
            _tx('a3', 'a', TxType.dividend, DateTime(2026, 3, 5), amount: 500),
          ],
          'b': [
            _tx(
              'b1',
              'b',
              TxType.buy,
              DateTime(2026, 1, 6),
              qty: 5,
              price: 2000,
            ),
            _tx(
              'b2',
              'b',
              TxType.sell,
              DateTime(2026, 2, 6),
              qty: 5,
              price: 3000,
            ),
          ],
          'cash': [
            _tx(
              'c1',
              'cash',
              TxType.buy,
              DateTime(2026),
              qty: 9000000,
              price: 1,
            ),
          ],
        };
        // Sisa 6 unit A bernilai 6 x 1.200; B sudah habis, tidak ada posisinya.
        final pnl = totalPnlOf(
          txByAsset: txs,
          assets: assets,
          positions: [
            _position(
              'a',
              AssetCategory.mutualFund,
              7200,
              quantity: 6,
              cost: 6000,
            ),
            _position('cash', AssetCategory.cash, 9000000),
          ],
        )!;

        expect(pnl.unrealized, 1200); // 7.200 - modal 6.000
        expect(
          pnl.realized,
          2000 + 5000,
        ); // A: 6.000 - 4.000, B: 15.000 - 10.000
        expect(pnl.dividends, 500);
        expect(pnl.totalBought, 20000); // kas tidak dihitung
        expect(pnl.cash, 9000000);
        expect(pnl.costHeld, 6000); // hanya sisa 6 unit A; B sudah habis
        // Kas + modal dipegang + belum terealisasi = nilai portofolio.
        expect(pnl.cash + pnl.costHeld + pnl.unrealized, 7200 + 9000000);
        expect(pnl.total, 8700);
        expect(pnl.percent, closeTo(43.5, 1e-9));
        expect(pnl.parts.map((p) => p.part), [
          PnlPart.unrealized,
          PnlPart.realized,
          PnlPart.dividends,
        ]);
      },
    );

    test('rows with a zero amount are left out', () {
      final pnl = totalPnlOf(
        txByAsset: {
          'a': [
            _tx(
              'a1',
              'a',
              TxType.buy,
              DateTime(2026, 1, 5),
              qty: 10,
              price: 1000,
            ),
          ],
        },
        assets: assets,
        positions: [
          _position(
            'a',
            AssetCategory.mutualFund,
            11000,
            quantity: 10,
            cost: 10000,
          ),
        ],
      )!;

      expect(pnl.parts.map((p) => p.part), [PnlPart.unrealized]);
      expect(pnl.percent, closeTo(10, 1e-9));
    });

    test('is null without non-cash transactions', () {
      expect(
        totalPnlOf(
          txByAsset: {
            'cash': [
              _tx('c1', 'cash', TxType.buy, DateTime(2026), qty: 1, price: 1),
            ],
          },
          assets: assets,
          positions: const [],
        ),
        isNull,
      );
    });
  });

  group('dayChangeOf', () {
    test('uses today price vs previous close, cash excluded from percent', () {
      final positions = [
        _position(
          'bbca',
          AssetCategory.stock,
          9500000, // 10 lot x 100 x 9.500
          symbol: 'BBCA.JK',
          quantity: 10,
          marketPriceAt: DateTime(2026, 12, 4),
        ),
        _position('rd', AssetCategory.mutualFund, 1000000, quantity: 1),
        _position('cash', AssetCategory.cash, 5000000, quantity: 5000000),
      ];
      final change = dayChangeOf(positions, {
        'BBCA.JK': _quote('BBCA.JK', 9500, 9400),
      })!;

      expect(change.amount, closeTo(100000, 1e-6));
      // Dasar = nilai kemarin BBCA (9,4 jt) + reksa dana datar (1 jt).
      expect(change.percent, closeTo(100000 / 10400000 * 100, 1e-9));
    });

    test('converts foreign prices with the fx previous close', () {
      final positions = [
        _position(
          'spy',
          AssetCategory.indexEtf,
          2 * 110 * 16000, // 2 unit x $110 x kurs 16.000
          symbol: 'SPY',
          quantity: 2,
          marketPriceAt: DateTime(2026, 12, 4),
        ),
      ];
      final change = dayChangeOf(positions, {
        'SPY': _quote('SPY', 110, 100, currency: 'USD'),
        'USDIDR=X': _quote('USDIDR=X', 16000, 15000),
      })!;

      expect(change.amount, 2 * 110 * 16000 - 2 * 100 * 15000);
    });

    test('is null when no asset has a previous close', () {
      final positions = [
        _position(
          'bbca',
          AssetCategory.stock,
          9500000,
          symbol: 'BBCA.JK',
          quantity: 10,
          marketPriceAt: DateTime(2026, 12, 4),
        ),
      ];
      expect(
        dayChangeOf(positions, {'BBCA.JK': _quote('BBCA.JK', 9500, null)}),
        isNull,
      );
      expect(dayChangeOf(positions, const {}), isNull);
    });
  });

  group('intradayPortfolioSeries', () {
    PricePoint p(int hour, double close) =>
        PricePoint(time: DateTime(2026, 12, 4, hour), close: close);

    test('sums holdings at each time with carry-forward, plus flat value', () {
      final series = intradayPortfolioSeries(
        holdings: [
          (points: [p(9, 100), p(10, 110), p(11, 120)], units: 10),
          (points: [p(10, 50), p(11, 60)], units: 2),
        ],
        flatValue: 1000,
      );

      expect(series.map((e) => e.close), [
        // 09: B belum ada, pakai titik pertamanya (50).
        1000 + 100 * 10 + 50 * 2,
        1000 + 110 * 10 + 50 * 2,
        1000 + 120 * 10 + 60 * 2,
      ]);
    });

    test('is empty without intraday data and downsamples long series', () {
      expect(
        intradayPortfolioSeries(holdings: const [], flatValue: 5),
        isEmpty,
      );
      final long = [
        for (var i = 0; i < 1000; i++)
          PricePoint(
            time: DateTime(2026, 12, 4).add(Duration(minutes: i)),
            close: 1,
          ),
      ];
      final series = intradayPortfolioSeries(
        holdings: [(points: long, units: 1)],
        flatValue: 0,
        maxPoints: 100,
      );
      expect(series, hasLength(100));
      expect(series.first.time, long.first.time);
      expect(series.last.time, long.last.time);
    });
  });

  group('composeValueHistory', () {
    PortfolioSnapshot snap(DateTime at, double value) => PortfolioSnapshot(
      id: 's${at.month}',
      totalValue: value,
      recordedAt: at,
      totalCost: value,
    );

    test(
      'old monthly snapshots only fill days before the first transaction',
      () {
        final daily = [
          DailyPoint(DateTime(2026, 11, 20), 1000, false),
          DailyPoint(DateTime(2026, 11, 21), 1100, true),
        ];
        final points = composeValueHistory(
          daily: daily,
          snapshots: [
            snap(DateTime(2026, 9, 30), 700),
            snap(DateTime(2026, 10, 31), 900),
            snap(DateTime(2026, 11, 30), 5000), // sesudah transaksi pertama
          ],
          firstDay: DateTime(2026, 11, 20),
          today: DateTime(2026, 11, 21),
          liveTotal: 1234,
        );

        expect(points.map((p) => p.valueIdr), [700, 900, 1000, 1234]);
        expect(points[3].incomplete, isTrue);
      },
    );

    test('today without a daily point is not invented', () {
      final points = composeValueHistory(
        daily: [DailyPoint(DateTime(2026, 11, 20), 1000, false)],
        snapshots: const [],
        firstDay: DateTime(2026, 11, 20),
        today: DateTime(2026, 11, 25),
        liveTotal: 2000,
      );
      expect(points.map((p) => p.valueIdr), [1000]);
    });

    test('pointsInRange keeps the requested window', () {
      final points = [
        for (var d = 1; d <= 30; d++)
          DailyPoint(DateTime(2026, 11, d), d.toDouble(), false),
      ];
      final now = DateTime(2026, 11, 30);
      expect(
        pointsInRange(points, PortfolioChartRange.week, now),
        hasLength(8),
      );
      expect(
        pointsInRange(points, PortfolioChartRange.all, now),
        hasLength(30),
      );
    });
  });

  group('pointsInRange ytd', () {
    test('starts from Dec 31 of the previous year', () {
      final points = [
        DailyPoint(DateTime(2025, 12, 30), 1, false),
        DailyPoint(DateTime(2025, 12, 31), 2, false),
        DailyPoint(DateTime(2026), 3, false),
        DailyPoint(DateTime(2026, 5, 20), 4, false),
      ];
      final result = pointsInRange(
        points,
        PortfolioChartRange.ytd,
        DateTime(2026, 5, 20),
      );
      expect(result.map((p) => p.valueIdr), [2, 3, 4]);
    });
  });

  group('period returns', () {
    test('monthly and yearly rows ignore cash deposits and use month ends', () {
      final txs = {
        'cash': [
          _tx(
            'c1',
            'cash',
            TxType.buy,
            DateTime(2026, 1, 5),
            qty: 5000,
            price: 1,
          ),
        ],
        'a': [
          _tx(
            'a1',
            'a',
            TxType.buy,
            DateTime(2026, 1, 10),
            qty: 10,
            price: 100,
          ),
        ],
      };
      // Total = kas 5.000 + nilai aset A.
      final daily = [
        DailyPoint(DateTime(2026, 1, 10), 6000, false),
        DailyPoint(DateTime(2026, 1, 31), 6100, false),
        DailyPoint(DateTime(2026, 2, 28), 6210, false),
      ];
      final points = performancePoints(
        daily: daily,
        txByAsset: txs,
        lotFactors: const {},
        cashAssetIds: {'cash'},
      );

      final monthly = periodReturnRows(points, yearly: false);
      expect(monthly.map((r) => r.period), [DateTime(2026, 2), DateTime(2026)]);
      expect(monthly.map((r) => r.value), [6210, 6100]);
      expect(monthly[0].amount, closeTo(110, 1e-9));
      expect(monthly[0].percent, closeTo(10, 1e-9)); // 1.100 -> 1.210
      expect(monthly[1].percent, closeTo(10, 1e-9)); // 1.000 -> 1.100

      final yearly = periodReturnRows(points, yearly: true);
      expect(yearly, hasLength(1));
      expect(yearly.single.period, DateTime(2026));
      expect(yearly.single.percent, closeTo(21, 1e-9));
    });

    test('a sale at a profit and dividends count as return, not outflow', () {
      final txs = {
        'a': [
          _tx(
            'a1',
            'a',
            TxType.buy,
            DateTime(2026, 1, 10),
            qty: 10,
            price: 100,
          ),
          _tx(
            'a2',
            'a',
            TxType.sell,
            DateTime(2026, 2, 10),
            qty: 5,
            price: 120,
          ),
          _tx('a3', 'a', TxType.dividend, DateTime(2026, 2, 12), amount: 50),
        ],
      };
      // Jan: 10 x 100. Feb: sisa 5 x 120 = 600 (hasil jual 600 keluar).
      final daily = [
        DailyPoint(DateTime(2026, 1, 31), 1000, false),
        DailyPoint(DateTime(2026, 2, 28), 600, false),
      ];
      final points = performancePoints(
        daily: daily,
        txByAsset: txs,
        lotFactors: const {},
        cashAssetIds: const {},
      );
      final feb = periodReturnRows(points, yearly: false).first;

      // Untung = (600 + dividen 50) - 1.000 + hasil jual 600 = 250, dibagi
      // dasar 1.000 + 0,5 x (-600 arus keluar) = 700.
      expect(feb.percent, closeTo(250 / 700 * 100, 1e-9));
    });

    test('snapshot points cover months before the first transaction', () {
      final snapshots = [
        PortfolioSnapshot(
          id: 'a',
          totalValue: 1000,
          totalCost: 1000,
          recordedAt: DateTime(2026, 7, 31),
        ),
        PortfolioSnapshot(
          id: 'b',
          totalValue: 1100,
          totalCost: 1000,
          recordedAt: DateTime(2026, 8, 31),
        ),
        PortfolioSnapshot(
          id: 'c',
          totalValue: 9999,
          totalCost: 1000,
          recordedAt: DateTime(2026, 11, 30),
        ),
      ];
      final points = snapshotPerformancePoints(
        snapshots,
        before: DateTime(2026, 9, 15),
      );
      final rows = periodReturnRows(points, yearly: false);

      expect(rows.map((r) => r.period), [DateTime(2026, 8), DateTime(2026, 7)]);
      expect(rows.first.percent, closeTo(10, 1e-9));
      // Bulan pertama hanya satu titik: belum ada return.
      expect(rows.last.percent, isNull);
    });
  });
}
