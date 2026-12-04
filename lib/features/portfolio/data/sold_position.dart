import 'package:sararia_portfolio/features/portfolio/data/market_valuation.dart';
import 'package:sararia_portfolio/features/portfolio/data/models/asset.dart';
import 'package:sararia_portfolio/features/portfolio/data/models/holding.dart';
import 'package:sararia_portfolio/features/portfolio/data/models/portfolio_position.dart';
import 'package:sararia_portfolio/features/portfolio/domain/domain.dart';

/// Posisi aset yang pernah punya transaksi tetapi sudah terjual habis:
/// jumlah dan nilai nol, untung terealisasi dan dividen tetap ada.
/// `null` bila aset belum punya transaksi, atau masih dipegang (itu urusan
/// `getPositions` di repository).
PortfolioPosition? soldPositionOf(Asset asset, List<Tx> txs) {
  if (txs.isEmpty) {
    return null;
  }
  final isCash = asset.category == AssetCategory.cash;
  final position = replay(
    txs,
    lotFactor: lotToShareFactor(asset.marketSymbol),
    isCash: isCash,
  );
  if (position.quantity > 0) {
    return null;
  }
  final trades = txs.where((tx) => tx.type != TxType.dividend).toList()
    ..sort(compareTx);
  final lastChange = txs
      .map((tx) => tx.occurredAt)
      .reduce((a, b) => a.isAfter(b) ? a : b);
  return PortfolioPosition(
    asset: asset,
    holding: Holding(
      assetId: asset.id,
      currentValue: 0,
      lastUpdatedAt: lastChange,
      totalCost: 0,
      quantity: 0,
      priceCurrency: isCash ? 'IDR' : trades.lastOrNull?.priceCurrency,
      realizedPnl: position.realizedIdr,
      dividends: position.dividendsIdr,
      totalBought: position.totalBoughtIdr,
    ),
    allocationPercentage: 0,
  );
}
