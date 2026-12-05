import 'package:flutter_test/flutter_test.dart';
import 'package:sararia_portfolio/features/portfolio/data/models/asset.dart';
import 'package:sararia_portfolio/features/portfolio/data/models/holding.dart';
import 'package:sararia_portfolio/features/portfolio/data/models/portfolio_position.dart';
import 'package:sararia_portfolio/features/portfolio/data/models/portfolio_return.dart';

PortfolioPosition _p(
  String id,
  AssetCategory category,
  double value, [
  double? cost,
]) {
  return PortfolioPosition(
    asset: Asset(id: id, name: id, code: id, category: category),
    holding: Holding(
      assetId: id,
      currentValue: value,
      totalCost: cost,
      lastUpdatedAt: DateTime(2026),
    ),
    allocationPercentage: 0,
  );
}

void main() {
  test('activePositionsOf dan investedCapitalOf', () {
    final all = [
      _p('a', AssetCategory.stock, 100, 80),
      _p('b', AssetCategory.cash, 50, 50),
      _p('c', AssetCategory.crypto, 20),
      _p('d', AssetCategory.stock, 0, 10),
    ];
    final active = activePositionsOf(all);
    expect(active.length, 3);
    expect(investedCapitalOf(active), 100);
    expect(investedCapitalOf([_p('b', AssetCategory.cash, 50, 50)]), isNull);
  });
}
