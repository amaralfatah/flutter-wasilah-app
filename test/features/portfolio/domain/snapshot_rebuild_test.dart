import 'package:flutter_test/flutter_test.dart';
import 'package:sararia_portfolio/features/portfolio/domain/domain.dart';

final _migratedAt = DateTime(2026, 7, 10);

Tx _opening({
  required double quantity,
  required double price,
  double lot = 1,
  String currency = 'IDR',
  double fx = 1,
}) => Tx(
  id: 'open_a',
  assetId: 'a',
  type: TxType.buy,
  quantity: quantity,
  pricePerUnit: price,
  priceCurrency: currency,
  fxRateToIdr: fx,
  amount: quantity * lot * price,
  occurredAt: DateTime(2026),
  createdAt: _migratedAt,
  note: 'Saldo awal',
);

SnapshotPoint _s(int month, double value, [double? cost]) =>
    SnapshotPoint(at: DateTime(2026, month), valueIdr: value, costIdr: cost);

void main() {
  group('cash', () {
    test('deposits and withdrawals follow the balance', () {
      final plan = rebuildFromSnapshots(
        opening: _opening(quantity: 700, price: 1),
        kind: RebuildKind.cash,
        snapshots: [_s(1, 500, 500), _s(2, 800, 800), _s(3, 700, 700)],
      );
      expect(plan.isOk, isTrue);
      expect(plan.becomesFund, isFalse);
      expect(plan.txs.map((t) => (t.type, t.quantity)), [
        (TxType.buy, 500),
        (TxType.buy, 300),
        (TxType.sell, 100),
      ]);
      expect(replay(plan.txs, isCash: true).quantity, 700);
    });

    test('cash whose value grows becomes a fund with manual prices', () {
      final plan = rebuildFromSnapshots(
        opening: _opening(quantity: 1100, price: 1),
        kind: RebuildKind.cash,
        snapshots: [_s(1, 1000, 1000), _s(2, 1010, 1000), _s(3, 1100, 1080)],
        finalValueIdr: 1100,
      );
      expect(plan.isOk, isTrue);
      expect(plan.becomesFund, isTrue);
      final p = replay(plan.txs);
      expect(p.costBasisIdr, closeTo(1100, 1e-6));
      final last = plan.manualPrices.last;
      expect(p.quantity * last.price, closeTo(1100, 1e-6));
    });

    test('cash whose balance falls below its old cost stays cash', () {
      final plan = rebuildFromSnapshots(
        opening: _opening(quantity: 1000, price: 1),
        kind: RebuildKind.cash,
        snapshots: [_s(1, 8000, 8000), _s(2, 9000, 8000), _s(3, 0, 8000)],
        finalValueIdr: 1000,
      );
      expect(plan.isOk, isTrue);
      expect(plan.becomesFund, isFalse);
      expect(plan.txs.every((t) => t.amount > 0), isTrue);
      expect(replay(plan.txs, isCash: true).quantity, 1000);
    });
  });

  group('manual', () {
    test('cost flows become buys at previous NAV, value becomes price', () {
      final plan = rebuildFromSnapshots(
        opening: _opening(quantity: 1, price: 1500),
        kind: RebuildKind.manual,
        snapshots: [_s(1, 1000, 1000), _s(2, 1200, 1000), _s(3, 1700, 1500)],
        finalValueIdr: 1700,
      );
      expect(plan.isOk, isTrue);
      expect(plan.txs, hasLength(2));
      final p = replay(plan.txs);
      expect(p.costBasisIdr, closeTo(1500, 1e-6));
      expect(
        p.quantity * plan.manualPrices.last.price,
        closeTo(1700, 1e-6),
      );
      // Beli kedua memakai NAV Februari (1200 / 1 unit-awal).
      expect(plan.txs[1].pricePerUnit, closeTo(1200, 1e-6));
    });

    test('real units are kept', () {
      final plan = rebuildFromSnapshots(
        opening: _opening(quantity: 10, price: 150),
        kind: RebuildKind.manual,
        snapshots: [_s(1, 1000, 1000), _s(2, 1600, 1500)],
        finalValueIdr: 1600,
      );
      expect(replay(plan.txs).quantity, closeTo(10, 1e-9));
      expect(plan.manualPrices.last.price, closeTo(160, 1e-6));
    });

    test('partial sell lowers cost by its average-cost share', () {
      final plan = rebuildFromSnapshots(
        opening: _opening(quantity: 1, price: 500),
        kind: RebuildKind.manual,
        snapshots: [_s(1, 1000, 1000), _s(2, 600, 500)],
        finalValueIdr: 600,
      );
      expect(plan.txs.map((t) => t.type), [TxType.buy, TxType.sell]);
      expect(replay(plan.txs).costBasisIdr, closeTo(500, 1e-6));
    });
  });

  group('market', () {
    test('IDX lots from cost flow and close, matched to held lots', () {
      final closes = {1: 4000.0, 3: 5000.0};
      final plan = rebuildFromSnapshots(
        opening: _opening(quantity: 5, price: 4400, lot: 100),
        kind: RebuildKind.market,
        lotFactor: 100,
        snapshots: [
          _s(1, 1200000, 1200000),
          _s(2, 1300000, 1200000),
          _s(3, 2500000, 2200000),
        ],
        closeAt: (d) => closes[d.month] ?? 4500,
      );
      expect(plan.isOk, isTrue);
      final p = replay(plan.txs, lotFactor: 100);
      expect(p.quantity, 5);
      expect(p.costBasisIdr, closeTo(2200000, 1e-6));
      expect(plan.txs.map((t) => t.quantity), [3, 2]);
    });

    test('USD crypto scaled to held quantity, fx per date', () {
      final plan = rebuildFromSnapshots(
        opening: _opening(
          quantity: 0.02,
          price: 50000,
          currency: 'USD',
          fx: 16000,
        ),
        kind: RebuildKind.market,
        snapshots: [_s(1, 8000000, 8000000), _s(2, 16500000, 16000000)],
        closeAt: (d) => 50000,
        fxAt: (d) => 16000,
      );
      expect(plan.isOk, isTrue);
      final p = replay(plan.txs, preferredCurrency: 'USD');
      expect(p.quantity, closeTo(0.02, 1e-12));
      expect(p.costBasisIdr, closeTo(16000000, 1e-6));
      expect(plan.txs.every((t) => t.priceCurrency == 'USD'), isTrue);
    });

    test('missing close fails instead of guessing', () {
      final plan = rebuildFromSnapshots(
        opening: _opening(quantity: 1, price: 3000, lot: 100),
        kind: RebuildKind.market,
        lotFactor: 100,
        snapshots: [_s(1, 300000, 300000)],
        closeAt: (_) => null,
      );
      expect(plan.problem, RebuildProblem.missingPrices);
    });
  });

  test('IDX stock without cost: lots from value and close', () {
    final closes = {1: 3000.0, 2: 3200.0, 3: 3100.0};
    final plan = rebuildFromSnapshots(
      opening: _opening(quantity: 1, price: 0, lot: 100),
      kind: RebuildKind.market,
      lotFactor: 100,
      snapshots: [_s(1, 600000, 0), _s(2, 640000), _s(3, 310000)],
      closeAt: (d) => closes[d.month] ?? 3100,
    );
    expect(plan.isOk, isTrue);
    expect(plan.txs.map((t) => (t.type, t.quantity, t.pricePerUnit)), [
      (TxType.buy, 2, 3000),
      (TxType.sell, 1, 3100),
    ]);
    expect(replay(plan.txs, lotFactor: 100).quantity, 1);
  });

  test('stock without cost and without closes is reported', () {
    final plan = rebuildFromSnapshots(
      opening: _opening(quantity: 1, price: 0, lot: 100),
      kind: RebuildKind.market,
      lotFactor: 100,
      snapshots: [_s(1, 310000, 0)],
      closeAt: (_) => null,
    );
    expect(plan.problem, RebuildProblem.missingPrices);
  });

  test('cash without cost follows the balance and may end empty', () {
    final plan = rebuildFromSnapshots(
      opening: _opening(quantity: 0, price: 1),
      kind: RebuildKind.cash,
      snapshots: [_s(1, 500), _s(2, 800, 0), _s(3, 200)],
    );
    expect(plan.isOk, isTrue);
    expect(plan.txs.map((t) => (t.type, t.quantity)), [
      (TxType.buy, 500),
      (TxType.buy, 300),
      (TxType.sell, 600),
      (TxType.sell, 200),
    ]);
    expect(replay(plan.txs, isCash: true).quantity, 0);
  });

  test('snapshots without any cost leave nothing to rebuild', () {
    final plan = rebuildFromSnapshots(
      opening: _opening(quantity: 1, price: 1000),
      kind: RebuildKind.manual,
      snapshots: [_s(1, 1000)],
    );
    expect(plan.isOk, isTrue);
    expect(plan.txs, isEmpty);
  });
}
