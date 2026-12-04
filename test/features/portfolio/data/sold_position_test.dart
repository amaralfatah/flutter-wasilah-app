import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sararia_portfolio/core/database/app_database.dart';
import 'package:sararia_portfolio/features/portfolio/data/models/asset.dart';
import 'package:sararia_portfolio/features/portfolio/data/repository/drift_transaction_repository.dart';
import 'package:sararia_portfolio/features/portfolio/data/sold_position.dart';
import 'package:sararia_portfolio/features/portfolio/domain/domain.dart';
import 'package:sararia_portfolio/features/portfolio/providers/portfolio_providers.dart';
import 'package:sararia_portfolio/features/portfolio/providers/sold_position_providers.dart';

const _btc = Asset(
  id: 'btc',
  name: 'Bitcoin',
  code: 'BTC',
  category: AssetCategory.crypto,
);

Tx _tx(String id, TxType type, int day, double qty, double price) => Tx(
  id: id,
  assetId: 'btc',
  type: type,
  quantity: qty,
  pricePerUnit: price,
  amount: qty * price,
  occurredAt: DateTime(2026, 5, day),
  createdAt: DateTime(2026, 5, day),
);

void main() {
  group('soldPositionOf', () {
    test('is null without transactions or while still held', () {
      expect(soldPositionOf(_btc, const []), isNull);
      expect(soldPositionOf(_btc, [_tx('b', TxType.buy, 1, 1, 100)]), isNull);
    });

    test('keeps realized profit and dividends at zero quantity', () {
      final position = soldPositionOf(_btc, [
        _tx('b', TxType.buy, 1, 2, 100),
        _tx('s', TxType.sell, 2, 2, 150),
      ])!;

      expect(position.quantity, 0);
      expect(position.currentValue, 0);
      expect(position.holding.realizedPnl, 100);
      expect(position.holding.totalBought, 200);
      expect(position.allocationPercentage, 0);
    });
  });

  group('holdingDetailProvider', () {
    late AppDatabase db;
    late ProviderContainer container;

    setUp(() async {
      db = AppDatabase.forTesting(NativeDatabase.memory());
      await db.customStatement(
        'INSERT INTO assets (id, name, code, category, market_symbol) VALUES '
        "('btc','Bitcoin','BTC','crypto',NULL)",
      );
      container = ProviderContainer(
        overrides: [appDatabaseProvider.overrideWithValue(db)],
      );
    });
    tearDown(() async {
      container.dispose();
      await db.close();
    });

    test('opens a held asset and a fully sold one, lists only sold', () async {
      final repo = DriftTransactionRepository(db);
      await repo.addTransaction(_tx('b', TxType.buy, 1, 2, 100));

      final held = await container.read(holdingDetailProvider('btc').future);
      expect(held!.quantity, 2);
      expect(await container.read(soldPositionListProvider.future), isEmpty);

      await repo.addTransaction(_tx('s', TxType.sell, 2, 2, 150));
      // Biarkan pemberitahuan tulis sampai ke provider.
      await pumpEventQueue();

      final sold = await container.read(holdingDetailProvider('btc').future);
      expect(sold!.quantity, 0);
      expect(sold.holding.realizedPnl, 100);
      expect(await container.read(positionListProvider.future), isEmpty);
      expect(
        (await container.read(soldPositionListProvider.future)).single.id,
        'btc',
      );
      expect(
        await container.read(holdingDetailProvider('nope').future),
        isNull,
      );
    });
  });
}
