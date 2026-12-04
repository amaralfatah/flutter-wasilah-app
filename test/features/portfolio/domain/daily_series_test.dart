import 'package:flutter_test/flutter_test.dart';
import 'package:sararia_portfolio/features/portfolio/domain/domain.dart';

Tx _tx(
  String id,
  TxType type,
  DateTime at, {
  String asset = 'a',
  double qty = 0,
  double price = 0,
  double fx = 1,
  double lot = 1,
}) => Tx(
  id: id,
  assetId: asset,
  type: type,
  quantity: qty,
  pricePerUnit: price,
  fxRateToIdr: fx,
  amount: qty * lot * price,
  occurredAt: at,
  createdAt: at,
);

List<DailyPoint> _run({
  required DateTime from,
  required DateTime to,
  Map<String, List<Tx>> txs = const {},
  Map<String, double> lots = const {},
  Map<String, String?> symbols = const {},
  Map<String, List<DayPrice>> closes = const {},
  Map<String, List<ManualPrice>> manual = const {},
  Map<String, String?> fxSymbols = const {},
  Map<String, List<DayPrice>> fxCloses = const {},
  Set<String> cash = const {},
}) => dailyValueSeries(
  txByAsset: txs,
  lotFactors: lots,
  symbolByAsset: symbols,
  marketCloses: closes,
  manualPrices: manual,
  fxSymbolByAsset: fxSymbols,
  fxCloses: fxCloses,
  cashAssetIds: cash,
  from: from,
  to: to,
);

void main() {
  test('empty portfolio gives zero points, one per day', () {
    final s = _run(from: DateTime(2025, 1, 30), to: DateTime(2025, 2, 2));
    expect(s.length, 4);
    expect(s.map((p) => p.valueIdr), everyElement(0));
    expect(s.any((p) => p.incomplete), isFalse);
    expect(s.first.day, DateTime(2025, 1, 30));
    expect(s.last.day, DateTime(2025, 2, 2));
  });

  test('asset bought mid-range is 0 before and valued from buy day', () {
    final s = _run(
      txs: {
        'a': [
          _tx('1', TxType.buy, DateTime(2025, 3, 3, 15), qty: 2, price: 10),
        ],
      },
      symbols: {'a': 'AAA'},
      closes: {
        'AAA': [
          const DayPrice(20250303, 11),
          const DayPrice(20250304, 12),
        ],
      },
      from: DateTime(2025, 3),
      to: DateTime(2025, 3, 4),
    );
    expect(s.map((p) => p.valueIdr), [0, 0, 22, 24]);
    expect(s.any((p) => p.incomplete), isFalse);
  });

  test('weekend carries the last close forward', () {
    final s = _run(
      txs: {
        'a': [_tx('1', TxType.buy, DateTime(2025, 3, 3), qty: 1, price: 10)],
      },
      symbols: {'a': 'AAA'},
      // Fri 7 Mar close, Mon 10 Mar close
      closes: {
        'AAA': [const DayPrice(20250307, 50), const DayPrice(20250310, 60)],
      },
      from: DateTime(2025, 3, 7),
      to: DateTime(2025, 3, 10),
    );
    expect(s.map((p) => p.valueIdr), [50, 50, 50, 60]);
    expect(s.any((p) => p.incomplete), isFalse);
  });

  test('sell reduces quantity from the sell day on', () {
    final s = _run(
      txs: {
        'a': [
          _tx('1', TxType.buy, DateTime(2025, 3), qty: 10, price: 10),
          _tx('2', TxType.sell, DateTime(2025, 3, 2, 9), qty: 4, price: 10),
        ],
      },
      symbols: {'a': 'AAA'},
      closes: {
        'AAA': [const DayPrice(20250301, 10)],
      },
      from: DateTime(2025, 3),
      to: DateTime(2025, 3, 3),
    );
    expect(s.map((p) => p.valueIdr), [100, 60, 60]);
  });

  test('manual price steps and is not incomplete for symbol-less asset', () {
    final s = _run(
      txs: {
        'a': [_tx('1', TxType.buy, DateTime(2025, 3), qty: 2, price: 100)],
      },
      manual: {
        'a': [
          ManualPrice(DateTime(2025, 3, 3, 8), 120, 'IDR'),
          ManualPrice(DateTime(2025, 3, 5), 150, 'IDR'),
        ],
      },
      from: DateTime(2025, 3, 2),
      to: DateTime(2025, 3, 5),
    );
    // day 2 has no manual yet: tx price fallback (incomplete)
    expect(s.map((p) => p.valueIdr), [200, 240, 240, 300]);
    expect(s.map((p) => p.incomplete), [true, false, false, false]);
  });

  test('latest of manual price and last trade wins per day', () {
    final s = _run(
      txs: {
        'a': [
          _tx('1', TxType.buy, DateTime(2025, 3), qty: 2, price: 100),
          _tx('2', TxType.buy, DateTime(2025, 3, 4), qty: 2, price: 200),
        ],
      },
      manual: {
        'a': [ManualPrice(DateTime(2025, 3, 2, 8), 150, 'IDR')],
      },
      from: DateTime(2025, 3),
      to: DateTime(2025, 3, 4),
    );
    // 1 Mar: harga beli; 2-3 Mar: harga manual lebih baru; 4 Mar: beli
    // kedua (200) lebih baru daripada harga manual, jadi 4 unit x 200.
    expect(s.map((p) => p.valueIdr), [200, 300, 300, 800]);
  });

  test('no market data falls back to tx price and is incomplete', () {
    final s = _run(
      txs: {
        'a': [_tx('1', TxType.buy, DateTime(2025, 3), qty: 3, price: 10)],
      },
      symbols: {'a': 'AAA'},
      from: DateTime(2025, 3),
      to: DateTime(2025, 3, 2),
    );
    expect(s.map((p) => p.valueIdr), [30, 30]);
    expect(s.every((p) => p.incomplete), isTrue);
  });

  test('USD asset uses fx close, then tx fx on a gap (incomplete)', () {
    final s = _run(
      txs: {
        'a': [
          _tx(
            '1',
            TxType.buy,
            DateTime(2025, 3),
            qty: 1,
            price: 100,
            fx: 15000,
          ),
        ],
      },
      symbols: {'a': 'AAA'},
      closes: {
        'AAA': [const DayPrice(20250301, 100)],
      },
      fxSymbols: {'a': 'USDIDR=X'},
      fxCloses: {
        'USDIDR=X': [const DayPrice(20250302, 16000)],
      },
      from: DateTime(2025, 3),
      to: DateTime(2025, 3, 3),
    );
    expect(s.map((p) => p.valueIdr), [100 * 15000, 100 * 16000, 100 * 16000]);
    expect(s.map((p) => p.incomplete), [true, false, false]);
  });

  test('lot factor multiplies shares', () {
    final s = _run(
      txs: {
        'a': [
          _tx(
            '1',
            TxType.buy,
            DateTime(2025, 3),
            qty: 2,
            price: 1000,
            lot: 100,
          ),
        ],
      },
      lots: {'a': 100},
      symbols: {'a': 'BBCA.JK'},
      closes: {
        'BBCA.JK': [const DayPrice(20250301, 1100)],
      },
      from: DateTime(2025, 3),
      to: DateTime(2025, 3),
    );
    expect(s.single.valueIdr, 220000);
  });

  test('cash counts at face value, never incomplete', () {
    final s = _run(
      txs: {
        'c': [
          _tx(
            '1',
            TxType.buy,
            DateTime(2025, 3),
            asset: 'c',
            qty: 500,
            price: 1,
          ),
        ],
      },
      cash: {'c'},
      from: DateTime(2025, 3),
      to: DateTime(2025, 3, 2),
    );
    expect(s.map((p) => p.valueIdr), [500, 500]);
    expect(s.any((p) => p.incomplete), isFalse);
  });

  test('sums several assets and handles oversell clamp', () {
    final s = _run(
      txs: {
        'a': [_tx('1', TxType.buy, DateTime(2025, 3), qty: 1, price: 10)],
        'b': [
          _tx(
            '2',
            TxType.buy,
            DateTime(2025, 3),
            asset: 'b',
            qty: 1,
            price: 5,
          ),
          _tx(
            '3',
            TxType.sell,
            DateTime(2025, 3, 2),
            asset: 'b',
            qty: 9,
            price: 5,
          ),
        ],
      },
      symbols: {'a': 'A', 'b': 'B'},
      closes: {
        'A': [const DayPrice(20250301, 10)],
        'B': [const DayPrice(20250301, 5)],
      },
      from: DateTime(2025, 3),
      to: DateTime(2025, 3, 2),
    );
    expect(s.map((p) => p.valueIdr), [15, 10]);
  });

  test('five years of 30 assets is fast', () {
    final txs = <String, List<Tx>>{};
    final closes = <String, List<DayPrice>>{};
    final symbols = <String, String?>{};
    for (var i = 0; i < 30; i++) {
      final id = 'x$i';
      txs[id] = [
        for (var k = 0; k < 20; k++)
          _tx(
            '$id-$k',
            TxType.buy,
            DateTime(2021, 1, 1 + k * 80),
            asset: id,
            qty: 1,
            price: 10,
          ),
      ];
      symbols[id] = id;
      closes[id] = [
        for (var k = 0; k < 1800; k++)
          DayPrice(dayKeyOf(DateTime(2021, 1, 1 + k)), 10.0 + k),
      ];
    }
    final sw = Stopwatch()..start();
    final s = _run(
      txs: txs,
      symbols: symbols,
      closes: closes,
      from: DateTime(2021),
      to: DateTime(2025, 12, 31),
    );
    sw.stop();
    expect(s.length, greaterThan(1800));
    expect(sw.elapsedMilliseconds, lessThan(2000));
  });
}
