import 'package:sararia_portfolio/features/portfolio/data/models/asset.dart';
import 'package:sararia_portfolio/features/portfolio/data/models/portfolio_position.dart';

/// Untung/rugi gabungan portofolio: `amount` dalam rupiah, `cost` modal
/// yang dipakai menghitung return (kas ikut), dan `percentage` return
/// sederhana `(nilai - modal) / modal * 100` (`null` bila modal 0).
typedef PortfolioReturn = ({double amount, double cost, double? percentage});

/// Posisi aktif: aset bernilai 0 sudah nonaktif/diarsipkan, historinya
/// tetap tersimpan tapi tidak ikut dihitung sebagai kepemilikan.
List<PortfolioPosition> activePositionsOf(List<PortfolioPosition> positions) {
  return positions
      .where((position) => position.currentValue != 0)
      .toList(growable: false);
}

/// Untung/rugi gabungan dari [activeAssets], termasuk kas; `null` bila
/// belum ada aset yang punya modal. Aset tanpa modal dianggap impas
/// (modal = nilai) supaya tidak terbaca sebagai untung — sama dengan
/// perhitungan histori portofolio.
///
/// Satu-satunya rumus return portofolio: dipakai kartu ringkasan Beranda
/// dan kartu share Performa Portofolio agar angkanya tidak bisa berbeda.
PortfolioReturn? totalPortfolioReturn(List<PortfolioPosition> activeAssets) {
  if (activeAssets.every((asset) => asset.totalCost == null)) {
    return null;
  }

  var value = 0.0;
  var cost = 0.0;
  for (final asset in activeAssets) {
    value += asset.currentValue;
    cost += asset.totalCost ?? asset.currentValue;
  }

  return (
    amount: value - cost,
    cost: cost,
    percentage: cost == 0 ? null : (value - cost) / cost * 100,
  );
}

/// Modal yang ditampilkan ke pengguna: hanya aset investasi (kas
/// dikeluarkan), aset tanpa modal dihitung sebesar nilainya. `null` bila
/// tidak ada aset non-kas.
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
