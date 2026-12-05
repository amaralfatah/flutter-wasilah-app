import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sararia_portfolio/core/database/app_database.dart';
import 'package:sararia_portfolio/features/market/data/market_repository.dart';
import 'package:sararia_portfolio/features/portfolio/data/snapshot_rebuild_service.dart';
import 'package:sararia_portfolio/features/portfolio/domain/domain.dart';

class _FakeMarket implements MarketRepository {
  _FakeMarket(this.closes);

  final Map<String, List<DayPrice>> closes;

  @override
  Future<List<DayPrice>> getDailyCloses(
    String symbol, {
    required DateTime from,
  }) async => closes[symbol] ?? const [];

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

int _sec(DateTime d) => d.millisecondsSinceEpoch ~/ 1000;

void main() {
  late AppDatabase db;
  final migratedAt = DateTime(2026, 7, 10);

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
  });
  tearDown(() => db.close());

  Future<void> asset(String id, String category, [String? symbol]) =>
      db.customStatement(
        'INSERT INTO assets (id, name, code, category, market_symbol) '
        'VALUES (?, ?, ?, ?, ?)',
        [id, id.toUpperCase(), id.toUpperCase(), category, symbol],
      );

  Future<void> opening(String id, double qty, double price) =>
      db.customStatement(
        '''
        INSERT INTO transactions (id, asset_id, type, quantity, price_per_unit,
          price_currency, fx_rate_to_idr, fee, amount, occurred_at, note,
          created_at)
        VALUES (?, ?, 'buy', ?, ?, 'IDR', 1, 0, ?, ?, 'Saldo awal', ?)
        ''',
        [
          'open_$id',
          id,
          qty,
          price,
          qty * (id == 'bbri' ? 100 : 1) * price,
          _sec(DateTime(2025, 9)),
          _sec(migratedAt),
        ],
      );

  Future<void> snapshot(String id, int month, double value, double? cost) =>
      db.customStatement(
        '''
        INSERT INTO asset_snapshots (id, asset_id, total_value, recorded_at,
          total_cost)
        VALUES (?, ?, ?, ?, ?)
        ''',
        ['s_${id}_$month', id, value, _sec(DateTime(2026, month)), cost],
      );

  test('cash that grew becomes a fund with monthly history', () async {
    await asset('rdpu', 'cash');
    await opening('rdpu', 5632000, 1);
    await snapshot('rdpu', 1, 5000000, 5000000);
    await snapshot('rdpu', 3, 5300000, 5200000);
    await snapshot('rdpu', 6, 5632000, 5500000);

    final service = SnapshotRebuildService(db, _FakeMarket({}));
    final candidates = await service.candidates();
    expect(candidates, hasLength(1));
    expect(candidates.single.plan.becomesFund, isTrue);

    await service.apply(candidates);

    final category = await db
        .customSelect("SELECT category FROM assets WHERE id = 'rdpu'")
        .getSingle();
    expect(category.read<String>('category'), 'mutualFund');
    final txs = await db
        .customSelect("SELECT id FROM transactions WHERE asset_id = 'rdpu'")
        .get();
    expect(txs.length, greaterThan(1));
    expect(txs.map((r) => r.read<String>('id')), isNot(contains('open_rdpu')));
    expect(await service.candidates(), isEmpty);
  });

  test('stock with zero cost is rebuilt from value and close', () async {
    await asset('bbri', 'stock', 'BBRI.JK');
    await opening('bbri', 1, 0);
    await snapshot('bbri', 6, 310000, 0);

    final service = SnapshotRebuildService(
      db,
      _FakeMarket({
        'BBRI.JK': [const DayPrice(20260601, 3100)],
      }),
    );
    final candidates = await service.candidates();
    final plan = candidates.single.plan;
    expect(plan.isOk, isTrue);
    expect(plan.txs.single.quantity, 1);
    expect(plan.txs.single.pricePerUnit, 3100);

    await service.apply(candidates);
    final open = await db
        .customSelect("SELECT id FROM transactions WHERE id = 'open_bbri'")
        .getSingleOrNull();
    expect(open, isNull);
  });

  test('edited opening balance is not a candidate', () async {
    await asset('gold', 'preciousMetal');
    await opening('gold', 1, 1000);
    await db.customStatement(
      "UPDATE transactions SET note = 'diubah' WHERE id = 'open_gold'",
    );
    await snapshot('gold', 1, 1000, 1000);
    final service = SnapshotRebuildService(db, _FakeMarket({}));
    expect(await service.candidates(), isEmpty);
  });

  test('closeOn uses the last close within a week', () {
    final closes = [const DayPrice(20260102, 10), const DayPrice(20260105, 12)];
    expect(closeOn(closes, DateTime(2026, 1, 4)), 10);
    expect(closeOn(closes, DateTime(2026, 1, 20)), isNull);
  });
}
