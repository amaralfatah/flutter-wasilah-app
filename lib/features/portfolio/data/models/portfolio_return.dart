import 'package:sararia_portfolio/features/portfolio/data/models/asset.dart';
import 'package:sararia_portfolio/features/portfolio/data/models/portfolio_position.dart';

/// Posisi aktif: aset bernilai 0 sudah nonaktif/diarsipkan, historinya
/// tetap tersimpan tapi tidak ikut dihitung sebagai kepemilikan.
List<PortfolioPosition> activePositionsOf(List<PortfolioPosition> positions) {
  return positions
      .where((position) => position.currentValue != 0)
      .toList(growable: false);
}

/// Modal aset investasi (kas dikeluarkan), aset tanpa modal dihitung
/// sebesar nilainya. `null` bila tidak ada aset non-kas.
double? investedCapitalOf(List<PortfolioPosition> activeAssets) {
  final nonCash = activeAssets
      .where((asset) => asset.category != AssetCategory.cash)
      .toList(growable: false);
  if (nonCash.isEmpty) {
    return null;
  }
  return nonCash.fold<double>(
    0,
    (sum, asset) => sum + (asset.totalCost ?? asset.currentValue),
  );
}

/// Nilai seluruh portofolio (kas ikut) dan modalnya: modal aset investasi
/// ([investedCapitalOf]) ditambah saldo kas apa adanya, karena kas selalu
/// impas. Dipakai titik histori bulanan dan "Modal" di kartu share, jadi
/// nilai dikurangi modal = untung/rugi, dan setoran ke kas tidak terbaca
/// sebagai untung.
({double value, double cost}) monthlySnapshotTotalsOf(
  List<PortfolioPosition> positions,
) {
  final active = activePositionsOf(positions);
  final cash = active
      .where((position) => position.category == AssetCategory.cash)
      .fold<double>(0, (sum, position) => sum + position.currentValue);
  return (
    value: active.fold<double>(0, (sum, p) => sum + p.currentValue),
    cost: (investedCapitalOf(active) ?? 0) + cash,
  );
}
