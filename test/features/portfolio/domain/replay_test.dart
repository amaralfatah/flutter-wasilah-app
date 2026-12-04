import 'package:flutter_test/flutter_test.dart';
import 'package:sararia_portfolio/features/portfolio/data/purchase_math.dart';
import 'package:sararia_portfolio/features/portfolio/data/sale_math.dart';
import 'package:sararia_portfolio/features/portfolio/domain/domain.dart';

int _n = 0;

Tx tx(
  TxType type, {
  double qty = 0,
  double price = 0,
  double fee = 0,
  double fx = 1,
  String currency = 'IDR',
  double lot = 1,
  double? amount,
  DateTime? at,
  DateTime? created,
  String? id,
  String asset = 'a',
}) {
  _n++;
  return Tx(
    id: id ?? 't${_n.toString().padLeft(4, '0')}',
    assetId: asset,
    type: type,
    quantity: qty,
    pricePerUnit: price,
    priceCurrency: currency,
    fxRateToIdr: fx,
    fee: fee,
    amount: amount ?? qty * lot * price,
    occurredAt: at ?? DateTime(2025, 1, _n.clamp(1, 28)),
    createdAt: created ?? DateTime(2025, 1, 1, 0, 0, _n % 60),
  );
}

Tx buy(
  double qty,
  double price, {
  DateTime? at,
  double fee = 0,
  double fx = 1,
  double lot = 1,
  String? id,
  String currency = 'IDR',
  DateTime? created,
}) => tx(
  TxType.buy,
  qty: qty,
  price: price,
  at: at,
  fee: fee,
  fx: fx,
  lot: lot,
  id: id,
  currency: currency,
  created: created,
);

Tx sell(
  double qty,
  double price, {
  DateTime? at,
  double fee = 0,
  double fx = 1,
  double lot = 1,
  String? id,
}) => tx(
  TxType.sell,
  qty: qty,
  price: price,
  at: at,
  fee: fee,
  fx: fx,
  lot: lot,
  id: id,
);

Tx div(double amount, {DateTime? at, double tax = 0, double fx = 1}) =>
    tx(TxType.dividend, amount: amount, fee: tax, at: at, fx: fx);

DateTime d(int day) => DateTime(2025, 2, day);

void main() {
  group('TxType', () {
    test('fromDb and dbValue roundtrip', () {
      for (final t in TxType.values) {
        expect(TxType.fromDb(t.dbValue), t);
      }
      expect(() => TxType.fromDb('x'), throwsArgumentError);
    });
  });

  group('Tx', () {
    test('value equality', () {
      final a = buy(1, 10, id: 'x', at: d(1));
      final b = Tx(
        id: 'x',
        assetId: 'a',
        type: TxType.buy,
        quantity: 1,
        pricePerUnit: 10,
        amount: 10,
        occurredAt: d(1),
        createdAt: a.createdAt,
      );
      expect(a, b);
      expect(a.hashCode, b.hashCode);
    });
  });

  group('replay basics', () {
    test('empty', () {
      final p = replay([]);
      expect(p.quantity, 0);
      expect(p.firstBuyAt, isNull);
      expect(p.issues, isEmpty);
      expect(totalPnlPercent(p, 0), isNull);
    });

    test('average cost across buys with fees', () {
      final p = replay([
        buy(10, 100, at: d(1), fee: 10),
        buy(10, 200, at: d(2), fee: 20),
      ]);
      expect(p.quantity, 20);
      expect(p.costBasisIdr, 3030);
      expect(p.avgPrice, closeTo(151.5, 1e-9));
      expect(p.totalBoughtIdr, 3030);
      expect(p.firstBuyAt, d(1));
      expect(p.lastTxPrice, 200);
    });

    test('sell reduces cost proportionally, avg unchanged, fee deducted', () {
      final p = replay([
        buy(10, 100, at: d(1)),
        sell(4, 150, at: d(2), fee: 10),
      ]);
      expect(p.quantity, 6);
      expect(p.avgPrice, closeTo(100, 1e-9));
      expect(p.costBasisIdr, closeTo(600, 1e-9));
      expect(p.realizedIdr, closeTo(590 - 400, 1e-9));
      expect(p.totalSoldIdr, 590);
    });

    test('pnl helpers', () {
      final p = replay([
        buy(10, 100, at: d(1)),
        sell(5, 150, at: d(2)),
        div(50, at: d(3), tax: 10),
      ]);
      // realized 250, cost left 500, dividends 40
      expect(p.realizedIdr, 250);
      expect(p.dividendsIdr, 40);
      expect(unrealizedIdr(p, 700), 200);
      expect(totalPnlIdr(p, 700), 490);
      expect(totalPnlPercent(p, 700), closeTo(49, 1e-9));
    });
  });

  group('ordering', () {
    test('same timestamp: buy before sell regardless of input order', () {
      final at = d(5);
      final b = buy(5, 10, at: at, id: 'b');
      final s = sell(5, 12, at: at, id: 's');
      final p1 = replay([s, b]);
      final p2 = replay([b, s]);
      expect(p1.issues, isEmpty);
      expect(p1.quantity, 0);
      expect(p1.realizedIdr, 10);
      expect(p2.realizedIdr, p1.realizedIdr);
    });

    test('same timestamp: dividend between buy and sell', () {
      final at = d(5);
      final p = replay([
        sell(5, 12, at: at),
        div(7, at: at),
        buy(5, 10, at: at),
      ]);
      expect(p.dividendsIdr, 7);
      expect(p.issues, isEmpty);
    });

    test('createdAt then id break remaining ties', () {
      final at = d(5);
      final first = buy(1, 10, at: at, id: 'b', created: DateTime(2025));
      final second = buy(1, 30, at: at, id: 'a', created: DateTime(2026));
      expect(replay([second, first]).lastTxPrice, 30);
      final c1 = buy(1, 10, at: at, id: 'a', created: DateTime(2025));
      final c2 = buy(1, 30, at: at, id: 'b', created: DateTime(2025));
      expect(replay([c2, c1]).lastTxPrice, 30);
    });

    test('backdated insert equals in-order', () {
      final txs = [
        buy(10, 100, at: d(1)),
        buy(10, 120, at: d(3)),
        sell(5, 150, at: d(4)),
      ];
      final late = buy(5, 90, at: d(2));
      final a = replay([...txs, late]);
      final b = replay([txs[0], late, txs[1], txs[2]]);
      expect(a.quantity, b.quantity);
      expect(a.costBasisIdr, b.costBasisIdr);
      expect(a.realizedIdr, b.realizedIdr);
    });
  });

  group('oversell', () {
    test('clamps to held and records an issue', () {
      final s = sell(15, 20, at: d(2), id: 's');
      final p = replay([buy(10, 10, at: d(1)), s]);
      expect(p.quantity, 0);
      expect(p.issues, [
        const TxIssue(
          txId: 's',
          kind: TxIssueKind.oversold,
          requested: 15,
          available: 10,
        ),
      ]);
      // proceeds scaled to the clamped share: 300 * 10/15 = 200
      expect(p.totalSoldIdr, closeTo(200, 1e-9));
      expect(p.realizedIdr, closeTo(100, 1e-9));
    });

    test('selling with nothing held does nothing but record', () {
      final p = replay([sell(1, 10, id: 's')]);
      expect(p.quantity, 0);
      expect(p.realizedIdr, 0);
      expect(p.issues.single.available, 0);
    });

    test('validateTimeline rejects oversell, accepts valid', () {
      expect(
        validateTimeline([buy(1, 1, at: d(1)), sell(2, 1, at: d(2))]),
        hasLength(1),
      );
      expect(
        validateTimeline([buy(2, 1, at: d(1)), sell(2, 1, at: d(2))]),
        isEmpty,
      );
    });

    test('editing an earlier buy smaller after sells raises an issue', () {
      final sells = sell(8, 12, at: d(3), id: 's');
      expect(
        validateTimeline([buy(10, 10, at: d(1), id: 'b'), sells]),
        isEmpty,
      );
      expect(
        validateTimeline([buy(5, 10, at: d(1), id: 'b'), sells]).single.txId,
        's',
      );
    });

    test('deleting a buy that a later sell depends on gives an issue', () {
      final b1 = buy(5, 10, at: d(1));
      final b2 = buy(5, 10, at: d(2));
      final s = sell(8, 12, at: d(3), id: 's');
      expect(validateTimeline([b1, b2, s]), isEmpty);
      expect(validateTimeline([b2, s]).single.txId, 's');
    });

    test('tolerates sub-dust overshoot', () {
      final p = replay([
        buy(0.00085, 100000, at: d(1)),
        sell(0.0008500000001, 100000, at: d(2)),
      ]);
      expect(p.issues, isEmpty);
      expect(p.quantity, 0);
    });
  });

  group('edits change realized', () {
    test('editing earlier buy price after sells changes realized', () {
      final s = sell(5, 150, at: d(3));
      final before = replay([buy(10, 100, at: d(1), id: 'b'), s]);
      final after = replay([buy(10, 120, at: d(1), id: 'b'), s]);
      expect(before.realizedIdr, 250);
      expect(after.realizedIdr, 150);
    });
  });

  group('dividends', () {
    test('accumulate on fully sold asset', () {
      final p = replay([
        buy(10, 10, at: d(1)),
        sell(10, 12, at: d(2)),
        div(30, at: d(3), tax: 3),
      ]);
      expect(p.quantity, 0);
      expect(p.dividendsIdr, 27);
      expect(p.realizedIdr, 20);
    });

    test('foreign dividend uses fx and tax', () {
      final p = replay([
        buy(1, 100, at: d(1), fx: 16000, currency: 'USD'),
        div(10, at: d(2), tax: 3, fx: 16500),
      ]);
      expect(p.dividendsIdr, 7 * 16500);
      expect(p.lastFxRate, 16500);
    });

    test('dividends do not touch quantity, cost or lastTxPrice', () {
      final p = replay([buy(1, 100, at: d(1)), div(5, at: d(2))]);
      expect(p.quantity, 1);
      expect(p.costBasisIdr, 100);
      expect(p.lastTxPrice, 100);
    });
  });

  group('rebuy', () {
    test('sell all then rebuy resets avg', () {
      final p = replay([
        buy(10, 100, at: d(1)),
        sell(10, 200, at: d(2)),
        buy(5, 50, at: d(3)),
      ]);
      expect(p.quantity, 5);
      expect(p.avgPrice, 50);
      expect(p.costBasisIdr, 250);
      expect(p.realizedIdr, 1000);
      expect(p.totalBoughtIdr, 1250);
      expect(p.firstBuyAt, d(1));
    });

    test('dust remainder resets cost', () {
      final p = replay([
        buy(0.3, 100, at: d(1)),
        sell(0.1, 100, at: d(2)),
        sell(0.1, 100, at: d(3)),
        sell(0.1, 100, at: d(4)),
      ]);
      expect(p.quantity, 0);
      expect(p.costBasisIdr, 0);
      expect(p.avgPrice, 0);
    });
  });

  group('currency, lot', () {
    test('USD with different fx per tx: cost at trade fx', () {
      final p = replay([
        buy(1, 100, at: d(1), fx: 15000, currency: 'USD'),
        buy(1, 200, at: d(2), fx: 16000, currency: 'USD'),
      ]);
      expect(p.costBasisIdr, 100 * 15000 + 200 * 16000);
      expect(p.avgPrice, 150);
      expect(p.lastFxRate, 16000);
      // sell half at yet another fx
      final q = replay([
        buy(1, 100, at: d(1), fx: 15000, currency: 'USD'),
        buy(1, 200, at: d(2), fx: 16000, currency: 'USD'),
        sell(1, 300, at: d(3), fx: 17000),
      ]);
      expect(q.totalSoldIdr, 300 * 17000);
      expect(q.realizedIdr, 300 * 17000 - (4700000 / 2));
    });

    test('lot factor 100: avg per share', () {
      final p = replay([
        buy(2, 1000, at: d(1), lot: 100, fee: 500),
        sell(1, 1200, at: d(2), lot: 100, fee: 300),
      ], lotFactor: 100);
      // cost 200000 + 500; avg = 200500 / 200
      expect(p.avgPrice, closeTo(1002.5, 1e-9));
      expect(p.quantity, 1);
      expect(p.costBasisIdr, closeTo(100250, 1e-9));
      expect(p.realizedIdr, closeTo(119700 - 100250, 1e-9));
    });

    test('fees on buy raise cost, on sell lower proceeds', () {
      final p = replay([
        buy(1, 100, at: d(1), fee: 5),
        sell(1, 100, at: d(2), fee: 5),
      ]);
      expect(p.realizedIdr, -10);
    });
  });

  group('cash', () {
    Tx dep(double v, DateTime at) =>
        tx(TxType.buy, qty: v, price: 1, at: at, amount: v);
    Tx wd(double v, DateTime at, {String? id}) =>
        tx(TxType.sell, qty: v, price: 1, at: at, amount: v, id: id);

    test('deposit and withdraw', () {
      final p = replay([dep(1000, d(1)), wd(400, d(2))], isCash: true);
      expect(p.quantity, 600);
      expect(p.avgPrice, 1);
      expect(p.costBasisIdr, 600);
      expect(p.realizedIdr, 0);
      expect(p.totalBoughtIdr, 0);
      expect(p.lastTxPrice, 1);
      expect(totalPnlPercent(p, 600), isNull);
    });

    test('withdraw below zero clamps and records issue', () {
      final p = replay([dep(100, d(1)), wd(150, d(2), id: 'w')], isCash: true);
      expect(p.quantity, 0);
      expect(p.issues.single.txId, 'w');
      expect(p.issues.single.available, 100);
    });

    test('dividends ignored on cash', () {
      final p = replay([dep(100, d(1)), div(5, at: d(2))], isCash: true);
      expect(p.dividendsIdr, 0);
    });
  });

  group('matches legacy math', () {
    test('purchases equal applyPurchase', () {
      final legacy = applyPurchase(
        quantity: 10,
        avgBuyPrice: 100,
        totalCost: 16000000,
        boughtQuantity: 5,
        paid: 800 + 10,
        rateToIdr: 16000,
      )!;
      final p = replay([
        buy(10, 100, fx: 16000, at: d(1), currency: 'USD'),
        buy(5, 160, fx: 16000, fee: 10, at: d(2), currency: 'USD'),
      ]);
      expect(p.quantity, legacy.quantity);
      expect(p.avgPrice, closeTo(legacy.avgBuyPrice, 1e-9));
      expect(p.costBasisIdr, closeTo(legacy.totalCost, 1e-6));
    });

    test('purchase with lot factor equals applyPurchase', () {
      final legacy = applyPurchase(
        quantity: 3,
        avgBuyPrice: 1000,
        totalCost: 300000,
        boughtQuantity: 2,
        paid: 240000,
        rateToIdr: 1,
        lotFactor: 100,
      )!;
      final p = replay([
        buy(3, 1000, lot: 100, at: d(1)),
        buy(2, 1200, lot: 100, at: d(2)),
      ], lotFactor: 100);
      expect(p.avgPrice, closeTo(legacy.avgBuyPrice, 1e-9));
      expect(p.costBasisIdr, closeTo(legacy.totalCost, 1e-6));
    });

    test('sale equals applySale', () {
      final legacy = applySale(
        quantity: 0.0008,
        avgBuyPrice: 78125,
        totalCost: 1000000,
        soldQuantity: 0.0004,
        received: 40,
        rateToIdr: 16000,
      )!;
      // Build the same starting point explicitly: cost Rp1.000.000.
      final start = Tx(
        id: 'o',
        assetId: 'a',
        type: TxType.buy,
        quantity: 0.0008,
        pricePerUnit: 78125,
        fxRateToIdr: 1000000 / (0.0008 * 78125),
        amount: 0.0008 * 78125,
        occurredAt: d(1),
        createdAt: d(1),
      );
      // received $40 => amount 40
      final s2 = replay([
        start,
        Tx(
          id: 's',
          assetId: 'a',
          type: TxType.sell,
          quantity: 0.0004,
          pricePerUnit: 100000,
          fxRateToIdr: 16000,
          amount: 40,
          occurredAt: d(2),
          createdAt: d(2),
        ),
      ]);
      expect(s2.quantity, closeTo(legacy.quantity, 1e-12));
      expect(s2.costBasisIdr, closeTo(legacy.totalCost!, 1e-6));
      expect(s2.realizedIdr, closeTo(legacy.realizedProfit!, 1e-6));
    });
  });

  group('changeBetween', () {
    test('amount and percent', () {
      final c = changeBetween(200, 250);
      expect(c.amount, 50);
      expect(c.percent, 25);
      expect(changeBetween(0, 10).percent, isNull);
    });
  });

  group('day helpers', () {
    test('roundtrip', () {
      expect(dayKeyOf(DateTime(2025, 3, 9, 23, 59)), 20250309);
      expect(dateOfDayKey(20250309), DateTime(2025, 3, 9));
    });
  });
}
