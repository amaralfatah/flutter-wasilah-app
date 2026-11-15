import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_wasilah_app/features/portfolio/data/models/asset.dart';
import 'package:flutter_wasilah_app/features/portfolio/data/models/holding.dart';
import 'package:flutter_wasilah_app/features/portfolio/data/models/portfolio_position.dart';
import 'package:flutter_wasilah_app/features/portfolio/providers/portfolio_providers.dart';

void main() {
  PortfolioPosition position(String id, DateTime lastUpdatedAt) =>
      PortfolioPosition(
        asset: Asset(
          id: id,
          name: id,
          code: id,
          category: AssetCategory.stock,
        ),
        holding: Holding(
          assetId: id,
          currentValue: 100,
          lastUpdatedAt: lastUpdatedAt,
        ),
        allocationPercentage: 0,
      );

  test('keeps only holdings last recorded before this month', () {
    final pending = pendingThisMonth(
      [
        (assetId: 'old', totalValue: 1, fxCurrency: null, fxRate: null),
        (assetId: 'fresh', totalValue: 2, fxCurrency: null, fxRate: null),
        (assetId: 'unknown', totalValue: 3, fxCurrency: null, fxRate: null),
      ],
      [
        position('old', DateTime(2026, 10, 31, 23, 59)),
        position('fresh', DateTime(2026, 11)),
      ],
      DateTime(2026, 11, 15),
    );

    expect(pending.map((record) => record.assetId), ['old']);
  });
}
