import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sararia_portfolio/features/portfolio/data/models/portfolio_position.dart';
import 'package:sararia_portfolio/features/portfolio/data/sold_position.dart';
import 'package:sararia_portfolio/features/portfolio/domain/domain.dart';
import 'package:sararia_portfolio/features/portfolio/providers/portfolio_providers.dart';
import 'package:sararia_portfolio/features/portfolio/providers/transaction_controller.dart';

/// Aset yang sudah terjual habis (punya transaksi, jumlah nol), untung
/// terealisasi terbesar dulu. Tidak ikut daftar posisi aktif.
final soldPositionListProvider = FutureProvider<List<PortfolioPosition>>((
  ref,
) async {
  ref.watch(portfolioChangesProvider);
  final assets = await ref.watch(assetRepositoryProvider).getAssets();
  final txs = await ref.watch(transactionRepositoryProvider).listTransactions();
  final byAsset = <String, List<Tx>>{};
  for (final tx in txs) {
    (byAsset[tx.assetId] ??= []).add(tx);
  }
  final sold = [
    for (final asset in assets)
      ?soldPositionOf(asset, byAsset[asset.id] ?? const []),
  ]..sort((a, b) => b.holding.realizedPnl.compareTo(a.holding.realizedPnl));
  return sold;
});

/// Posisi untuk halaman detail: posisi aktif, atau posisi yang sudah
/// terjual habis bila aset itu punya transaksi. `null` bila aset tidak ada
/// atau belum punya transaksi.
final FutureProviderFamily<PortfolioPosition?, String> holdingDetailProvider =
    FutureProvider.family<PortfolioPosition?, String>((ref, assetId) async {
      final active = await ref.watch(positionDetailProvider(assetId).future);
      if (active != null) {
        return active;
      }
      final sold = await ref.watch(soldPositionListProvider.future);
      return sold.where((position) => position.id == assetId).firstOrNull;
    });
