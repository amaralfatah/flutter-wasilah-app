import 'package:flutter_test/flutter_test.dart';
import 'package:sararia_portfolio/features/portfolio/domain/domain.dart';

Tx _tx(
  String id,
  TxType type,
  DateTime at,
  double amount, {
  String asset = 'a',
  double fx = 1,
  double fee = 0,
  double qty = 1,
}) => Tx(
  id: id,
  assetId: asset,
  type: type,
  quantity: qty,
  pricePerUnit: amount / qty,
  amount: amount,
  fee: fee,
  fxRateToIdr: fx,
  occurredAt: at,
  createdAt: at,
);

List<DayPrice> _closes(Map<int, double> m) => [
  for (final e in m.entries) DayPrice(e.key, e.value),
];

void main() {
  final d1 = DateTime(2026, 11);

  group('twrSeries', () {
    BenchPoint p(int day, double value, double cost, double bought) =>
        BenchPoint(
          day: DateTime(2026, 11, day),
          value: value,
          cost: cost,
          bought: bought,
        );

    test('starts at the first record, flat until the first purchase', () {
      final s = twrSeries([
        p(1, 0, 0, 0),
        p(2, 1000, 1000, 1000),
        p(3, 1100, 1000, 1000),
      ]);
      expect(s.map((e) => e.percent), [0, 0, closeTo(10, 1e-9)]);
      expect(s.first.day, DateTime(2026, 11));
    });

    test('nothing before any purchase', () {
      expect(twrSeries([p(1, 0, 0, 0)]), isEmpty);
    });

    test('the first purchase day counts buy price versus close', () {
      final s = twrSeries([
        p(1, 0, 0, 0),
        p(2, 1050, 1000, 1000),
      ]);
      expect(s.last.percent, closeTo(5, 1e-9));
      expect(s.last.amount, closeTo(50, 1e-9));
    });

    test('a large new purchase does not dilute the return', () {
      final s = twrSeries([
        p(1, 1000, 1000, 1000),
        p(2, 1200, 1000, 1000),
        // sold everything: +20% locked in, nothing held
        p(3, 0, -200, 1000),
        p(4, 0, -200, 1000),
        // new money ten times larger, flat price
        p(5, 10000, 9800, 11000),
      ]);
      expect(s.map((e) => e.percent).toList(), [
        0,
        closeTo(20, 1e-9),
        closeTo(20, 1e-9),
        closeTo(20, 1e-9),
        closeTo(20, 1e-9),
      ]);
    });

    test('window before the first record starts at first-day value', () {
      // Posisi pembuka bermodal 1000 bernilai 1100 di hari pertama: untung
      // sebelum dicatat tidak masuk return periode.
      final s = twrSeries([
        p(1, 1100, 1000, 1000),
        p(2, 990, 1000, 1000),
      ], startDay: DateTime(2026));
      expect(s.map((e) => e.percent), [0, closeTo(-10, 1e-9)]);
      expect(s.last.amount, closeTo(-110, 1e-9));
    });

    test('window starts at zero from the window day', () {
      final s = twrSeries([
        p(1, 1000, 1000, 1000),
        p(2, 1100, 1000, 1000),
        p(3, 1210, 1000, 1000),
      ], startDay: DateTime(2026, 11, 2));
      expect(s.map((e) => e.percent), [0, closeTo(10, 1e-9)]);
    });
  });

  group('capitalReturnSeries', () {
    BenchPoint p(int day, double value, double cost, double bought) =>
        BenchPoint(
          day: DateTime(2026, 11, day),
          value: value,
          cost: cost,
          bought: bought,
        );

    test('percent is profit over net money in, not time-weighted', () {
      // Modal 1000 naik 20%, lalu setor 9000 lagi dan harga datar.
      final points = [
        p(1, 1000, 1000, 1000),
        p(2, 1200, 1000, 1000),
        p(3, 10200, 10000, 10000),
      ];
      final s = capitalReturnSeries(points);
      expect(s.last.amount, closeTo(200, 1e-9));
      expect(s.last.percent, closeTo(2, 1e-9));
      // Time-weighted tetap 20%.
      expect(twrSeries(points).last.percent, closeTo(20, 1e-9));
    });

    test('window capital is the start value plus later inflow', () {
      final s = capitalReturnSeries([
        p(1, 1000, 1000, 1000),
        p(2, 1100, 1000, 1000),
        p(3, 2200, 2000, 2000),
      ], startDay: DateTime(2026, 11, 2));
      expect(s.first.percent, 0);
      // Untung 100 dari modal 1100 + 1000.
      expect(s.last.amount, closeTo(100, 1e-9));
      expect(s.last.percent, closeTo(100 / 2100 * 100, 1e-9));
    });

    test('withdrawals do not shrink the capital', () {
      final s = capitalReturnSeries([
        p(1, 1000, 1000, 1000),
        p(2, 600, 500, 1000),
      ], startDay: DateTime(2026, 11));
      expect(s.last.amount, closeTo(100, 1e-9));
      expect(s.last.percent, closeTo(10, 1e-9));
    });
  });

  group('indexReturns', () {
    final days = [
      for (var i = 1; i <= 4; i++) DateTime(2026, 11, i),
    ];

    test('follows the close from the first day, weekend uses last close', () {
      final r = indexReturns(
        days,
        _closes({20261101: 100, 20261102: 110, 20261104: 90}),
      );
      expect(r.percents, [
        0,
        closeTo(10, 1e-9),
        closeTo(10, 1e-9),
        closeTo(-10, 1e-9),
      ]);
      expect(r.incomplete, isFalse);
    });

    test('USD benchmark multiplies by fx of each day', () {
      final r = indexReturns(
        days,
        _closes({20261101: 100, 20261104: 100}),
        fxCloses: _closes({20261101: 16000, 20261104: 17600}),
      );
      expect(r.percents.last, closeTo(10, 1e-9));
    });

    test('data starting later is null before and flagged incomplete', () {
      final r = indexReturns(days, _closes({20261103: 50, 20261104: 55}));
      expect(r.percents, [null, null, 0, closeTo(10, 1e-9)]);
      expect(r.incomplete, isTrue);
    });

    test('no data gives nulls', () {
      final r = indexReturns(days, const []);
      expect(r.percents, everyElement(isNull));
      expect(r.incomplete, isTrue);
    });
  });

  group('portfolioBenchPoints', () {
    test('includes cash and dividends, and tracks money put in', () {
      final txByAsset = {
        'a': [
          _tx('1', TxType.buy, d1, 1000),
          _tx('2', TxType.dividend, DateTime(2026, 11, 2), 50),
        ],
        'kas': [_tx('3', TxType.buy, d1, 500, asset: 'kas', qty: 500)],
      };
      final points = portfolioBenchPoints(
        daily: [
          DailyPoint(d1, 1500, false),
          DailyPoint(DateTime(2026, 11, 2), 1700, false),
        ],
        txByAsset: txByAsset,
        lotFactors: const {},
        cashAssetIds: const {'kas'},
      );
      expect(points[0].value, 1500);
      expect(points[1].value, 1700 + 50);
      expect(points[1].bought, 1000);
      expect(points[1].cost, 1500); // beli 1.000 + setoran kas 500
    });
  });
}
