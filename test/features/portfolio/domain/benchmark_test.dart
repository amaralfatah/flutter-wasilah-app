import 'package:flutter_test/flutter_test.dart';
import 'package:sararia_portfolio/features/portfolio/data/models/portfolio_return.dart';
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
  final to = DateTime(2026, 11, 5);

  test('single buy: units follow the benchmark close', () {
    final sim = simulateBenchmark(
      txs: [_tx('1', TxType.buy, d1, 1000, fee: 10)],
      cashAssetIds: const {},
      closes: _closes({
        20261101: 100,
        20261102: 110,
        20261103: 90,
        20261104: 120,
        20261105: 121,
      }),
      to: to,
    )!;
    expect(sim.incomplete, isFalse);
    expect(sim.points.length, 5);
    // 1010 / 100 = 10.1 unit; akhir 10.1 * 121 = 1222.1 vs modal 1010.
    expect(sim.sinceInceptionPercent, closeTo(21, 1e-9));
    expect(sim.points[1].sinceStartPercent, closeTo(10, 1e-9));
    expect(sim.points[2].sinceStartPercent, closeTo(-10, 1e-9));
  });

  test('buys on different dates use the close of each date', () {
    final sim = simulateBenchmark(
      txs: [
        _tx('1', TxType.buy, d1, 1000),
        _tx('2', TxType.buy, DateTime(2026, 11, 3), 1000),
      ],
      cashAssetIds: const {},
      closes: _closes({20261101: 100, 20261102: 100, 20261103: 200}),
      to: DateTime(2026, 11, 3),
    )!;
    // 10 + 5 unit x 200 = 3000 vs modal 2000.
    expect(sim.sinceInceptionPercent, closeTo(50, 1e-9));
  });

  test('uses the close on or before the day (weekend gap)', () {
    final sim = simulateBenchmark(
      txs: [_tx('1', TxType.buy, DateTime(2026, 11, 2), 1000)],
      cashAssetIds: const {},
      closes: _closes({20261101: 100, 20261105: 200}),
      to: to,
    )!;
    expect(sim.points.first.value, closeTo(1000, 1e-9));
    expect(sim.sinceInceptionPercent, closeTo(100, 1e-9));
  });

  test('partial sell sells units by cost share and keeps units >= 0', () {
    final sim = simulateBenchmark(
      txs: [
        _tx('1', TxType.buy, d1, 1000, qty: 10),
        _tx('2', TxType.sell, DateTime(2026, 11, 2), 700, qty: 5),
        _tx('3', TxType.sell, DateTime(2026, 11, 3), 900, qty: 5),
      ],
      cashAssetIds: const {},
      closes: _closes({20261101: 100, 20261102: 100, 20261103: 200}),
      to: DateTime(2026, 11, 4),
    )!;
    // Hari 2: jual setengah modal -> 5 unit x 100 = 500 hasil.
    expect(sim.points[1].value, closeTo(500, 1e-9));
    expect(sim.points[1].cost, closeTo(500, 1e-9));
    // Hari 3: jual sisa -> 5 unit x 200 = 1000 hasil; unit habis, tak negatif.
    expect(sim.points[2].value, 0);
    expect(sim.points[3].value, 0);
    expect(sim.sinceInceptionPercent, closeTo(50, 1e-9));
  });

  test('sell share is taken against cost of all non-cash assets', () {
    final sim = simulateBenchmark(
      txs: [
        _tx('1', TxType.buy, d1, 1000),
        _tx('2', TxType.buy, d1, 3000, asset: 'b'),
        _tx('3', TxType.sell, DateTime(2026, 11, 2), 1200),
      ],
      cashAssetIds: const {},
      closes: _closes({20261101: 100, 20261102: 100}),
      to: DateTime(2026, 11, 2),
    )!;
    // Jual seluruh aset 'a' = 1000 dari 4000 modal -> 25% unit.
    expect(sim.points.last.value, closeTo(3000, 1e-9));
    expect(sim.points.last.cost, closeTo(4000 - 1000, 1e-9));
  });

  test('oversell clipped by the ledger never drives units negative', () {
    final sim = simulateBenchmark(
      txs: [
        _tx('1', TxType.buy, d1, 1000),
        _tx('2', TxType.sell, DateTime(2026, 11, 2), 3000, qty: 3),
      ],
      cashAssetIds: const {},
      closes: _closes({20261101: 100, 20261102: 100}),
      to: DateTime(2026, 11, 3),
    )!;
    expect(sim.points.every((p) => p.value >= 0), isTrue);
    expect(sim.points.last.value, 0);
  });

  test('USD benchmark converts with daily fx', () {
    final sim = simulateBenchmark(
      txs: [_tx('1', TxType.buy, d1, 1500000)],
      cashAssetIds: const {},
      closes: _closes({20261101: 100, 20261102: 110}),
      fxCloses: _closes({20261101: 15000, 20261102: 16500}),
      to: DateTime(2026, 11, 2),
    )!;
    // 1.500.000 / (100 x 15.000) = 1 unit; akhir 110 x 16.500 = 1.815.000.
    expect(sim.points.last.value, closeTo(1815000, 1e-6));
    expect(sim.sinceInceptionPercent, closeTo(21, 1e-9));
  });

  test('missing fx data gives null', () {
    expect(
      simulateBenchmark(
        txs: [_tx('1', TxType.buy, d1, 1000)],
        cashAssetIds: const {},
        closes: _closes({20261101: 100}),
        fxCloses: const [],
        to: to,
      ),
      isNull,
    );
  });

  test('benchmark data starting after the first buy is flagged incomplete', () {
    final sim = simulateBenchmark(
      txs: [_tx('1', TxType.buy, d1, 1000)],
      cashAssetIds: const {},
      closes: _closes({20261103: 200, 20261104: 220}),
      to: DateTime(2026, 11, 4),
    )!;
    expect(sim.incomplete, isTrue);
    // Dibeli di harga pertama yang ada (200).
    expect(sim.sinceInceptionPercent, closeTo(10, 1e-9));
  });

  test('no buys or no benchmark data gives null', () {
    expect(
      simulateBenchmark(
        txs: const [],
        cashAssetIds: const {},
        closes: _closes({20261101: 100}),
        to: to,
      ),
      isNull,
    );
    expect(
      simulateBenchmark(
        txs: [_tx('1', TxType.buy, d1, 1000)],
        cashAssetIds: const {},
        closes: const [],
        to: to,
      ),
      isNull,
    );
  });

  test('cash and dividends are ignored', () {
    final sim = simulateBenchmark(
      txs: [
        _tx('1', TxType.buy, d1, 5000, asset: 'kas'),
        _tx('2', TxType.buy, d1, 1000),
        _tx('3', TxType.dividend, DateTime(2026, 11, 2), 50),
      ],
      cashAssetIds: const {'kas'},
      closes: _closes({20261101: 100, 20261102: 100}),
      to: DateTime(2026, 11, 2),
    )!;
    expect(sim.points.last.bought, 1000);
    expect(sim.sinceInceptionPercent, closeTo(0, 1e-9));
  });

  group('returnSeries', () {
    final points = [
      for (var i = 0; i < 5; i++)
        BenchPoint(
          day: DateTime(2026, 11, 1 + i),
          value: 1000.0 + i * 100,
          cost: 1000,
          bought: 1000,
        ),
    ];

    test('since start without a window', () {
      final s = returnSeries(points);
      expect(s.map((p) => p.percent), [0, 10, 20, 30, 40]);
    });

    test('window start before first point behaves like since start', () {
      final s = returnSeries(points, startDay: DateTime(2026, 10, 20));
      expect(s.length, 5);
      expect(s.last.percent, closeTo(40, 1e-9));
    });

    test('window matches periodReturn and starts at zero', () {
      final s = returnSeries(points, startDay: DateTime(2026, 11, 3));
      expect(s.length, 3);
      expect(s.first.percent, 0);
      final expected = periodReturn(
        valueStart: 1200,
        costStart: 1000,
        valueEnd: 1400,
        costEnd: 1000,
      ).percentage;
      expect(s.last.percent, closeTo(expected!, 1e-9));
    });

    test('window with flows uses Modified Dietz', () {
      final flows = [
        BenchPoint(
          day: DateTime(2026, 11),
          value: 1000,
          cost: 1000,
          bought: 1000,
        ),
        BenchPoint(
          day: DateTime(2026, 11, 2),
          value: 2200,
          cost: 2000,
          bought: 2000,
        ),
      ];
      final s = returnSeries(flows, startDay: DateTime(2026, 11, 2));
      expect(s.single.percent, 0);
      final w = returnSeries(
        [
          flows.first,
          flows.last,
          BenchPoint(
            day: DateTime(2026, 11, 3),
            value: 3300,
            cost: 3000,
            bought: 3000,
          ),
        ],
        startDay: DateTime(2026, 11, 2),
      );
      final expected = periodReturn(
        valueStart: 2200,
        costStart: 2000,
        valueEnd: 3300,
        costEnd: 3000,
      ).percentage;
      expect(w.last.percent, closeTo(expected!, 1e-9));
    });
  });

  group('portfolioBenchPoints', () {
    test('excludes cash, includes dividends, matches since-start formula', () {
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
      expect(points[0].value, 1000);
      expect(points[1].value, 1200 + 50);
      expect(points[1].bought, 1000);
      // (1250 - 1000) / 1000
      expect(points[1].sinceStartPercent, closeTo(25, 1e-9));
    });
  });
}
