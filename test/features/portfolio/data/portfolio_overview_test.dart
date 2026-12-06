import 'package:flutter_test/flutter_test.dart';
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
        expect(pnl.total, 8700);
      },
    );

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

  group('last24hPortfolioSeries', () {
    // Sekarang Minggu 6 Des 00.30; jendela mulai Sabtu 5 Des 00.30.
    final now = DateTime(2026, 12, 6, 0, 30);
    PricePoint p(int day, int hour, double close) =>
        PricePoint(time: DateTime(2026, 12, day, hour), close: close);

    test('starts at the value 24 hours ago and ends at the latest', () {
      final series = last24hPortfolioSeries(
        holdings: [
          // Saham: sesi terakhir Jumat, datar selama bursa tutup.
          (points: [p(4, 9, 100), p(4, 15, 110)], units: 10, fx: null),
          // Kripto: tetap bergerak di akhir pekan.
          (
            points: [p(4, 23, 50), p(5, 6, 55), p(5, 12, 60)],
            units: 2,
            fx: null,
          ),
        ],
        flatValue: 1000,
        now: now,
      );

      expect(series.first.time, now.subtract(const Duration(hours: 24)));
      expect(series.last.time, now);
      expect(series.map((e) => e.close), [
        1000 + 110 * 10 + 50 * 2,
        1000 + 110 * 10 + 55 * 2,
        1000 + 110 * 10 + 60 * 2,
        1000 + 110 * 10 + 60 * 2,
      ]);
    });

    test('follows the exchange rate for foreign prices', () {
      final series = last24hPortfolioSeries(
        holdings: [
          (
            points: [p(5, 1, 100)],
            units: 16000,
            fx: [p(5, 1, 15000), p(5, 12, 16000)],
          ),
        ],
        flatValue: 0,
        now: now,
      );

      expect(series.first.close, closeTo(100 * 16000 * 15000 / 16000, 1e-6));
      expect(series.last.close, closeTo(100 * 16000, 1e-6));
    });

    test('is empty without data and downsamples long series', () {
      expect(
        last24hPortfolioSeries(holdings: const [], flatValue: 5, now: now),
        isEmpty,
      );
      final long = [
        for (var i = 0; i < 1000; i++)
          PricePoint(
            time: now.subtract(Duration(minutes: 1000 - i)),
            close: 1,
          ),
      ];
      final series = last24hPortfolioSeries(
        holdings: [(points: long, units: 1, fx: null)],
        flatValue: 0,
        now: now,
        maxPoints: 100,
      );
      expect(series, hasLength(100));
      expect(series.first.time, now.subtract(const Duration(hours: 24)));
      expect(series.last.time, now);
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

  group('period value changes', () {
    test('daily, monthly, and yearly rows use the value difference', () {
      final points = [
        DailyPoint(DateTime(2026, 1, 10), 1000, false),
        DailyPoint(DateTime(2026, 1, 31), 1100, false),
        // Setoran 500 ikut terhitung sebagai perubahan.
        DailyPoint(DateTime(2026, 2, 27), 1650, false),
        DailyPoint(DateTime(2026, 2, 28), 1610, false),
      ];

      final daily = periodReturnRows(points, by: ReturnPeriod.daily);
      expect(daily.map((r) => r.value), [1610, 1650, 1100, 1000]);
      expect(daily.map((r) => r.change), [-40, 550, 100, null]);
      expect(daily.first.percent, closeTo(-40 / 1650 * 100, 1e-9));

      final monthly = periodReturnRows(points, by: ReturnPeriod.monthly);
      expect(monthly.map((r) => r.period), [DateTime(2026, 2), DateTime(2026)]);
      expect(monthly.map((r) => r.value), [1610, 1100]);
      // Bulan pertama adalah awal catatan: belum ada perubahan.
      expect(monthly.map((r) => r.change), [510, null]);
      expect(monthly[0].percent, closeTo(510 / 1100 * 100, 1e-9));
      expect(monthly[1].percent, isNull);

      final yearly = periodReturnRows(points, by: ReturnPeriod.yearly);
      expect(yearly.single.value, 1610);
      expect(yearly.single.change, isNull);
    });

    test('a zero starting value gives no percent', () {
      final rows = periodReturnRows([
        DailyPoint(DateTime(2026, 7, 3), 0, false),
        DailyPoint(DateTime(2026, 7, 4), 500, false),
      ], by: ReturnPeriod.daily);

      expect(rows.first.change, 500);
      expect(rows.first.percent, isNull);
    });
  });
}
