import 'package:sararia_portfolio/features/portfolio/data/models/asset.dart';
import 'package:sararia_portfolio/features/portfolio/data/models/portfolio_position.dart';

/// Untung/rugi gabungan portofolio: `amount` dalam rupiah, `cost` modal
/// aset investasi (tanpa kas, sama dengan "Modal" di Beranda), dan
/// `percentage` return `amount / cost * 100` (`null` bila modal 0).
typedef PortfolioReturn = ({double amount, double cost, double? percentage});

/// Posisi aktif: aset bernilai 0 sudah nonaktif/diarsipkan, historinya
/// tetap tersimpan tapi tidak ikut dihitung sebagai kepemilikan.
List<PortfolioPosition> activePositionsOf(List<PortfolioPosition> positions) {
  return positions
      .where((position) => position.currentValue != 0)
      .toList(growable: false);
}

/// Untung/rugi gabungan dari [activeAssets] tanpa kas (kas selalu impas,
/// jadi hanya mengencerkan persen); `null` bila tak ada aset non-kas yang
/// punya modal. Aset tanpa modal dianggap impas (modal = nilai).
///
/// Penyebutnya sama dengan [investedCapitalOf], jadi untung/rugi dibagi
/// "Modal" yang tampil = persen yang tampil. Satu-satunya rumus return
/// portofolio: dipakai kartu Beranda dan kartu share.
PortfolioReturn? totalPortfolioReturn(List<PortfolioPosition> activeAssets) {
  final nonCash = activeAssets
      .where((asset) => asset.category != AssetCategory.cash)
      .toList(growable: false);
  if (nonCash.every((asset) => asset.totalCost == null)) {
    return null;
  }

  var value = 0.0;
  var cost = 0.0;
  for (final asset in nonCash) {
    value += asset.currentValue;
    cost += asset.totalCost ?? asset.currentValue;
  }

  return (
    amount: value - cost,
    cost: cost,
    percentage: cost <= 0 ? null : (value - cost) / cost * 100,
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

/// Return satu periode, bersih dari setoran/penarikan (Modified Dietz,
/// arus dianggap terjadi di tengah periode).
///
/// Arus bersih `F = costEnd - costStart`; `amount = vEnd - vStart - F`;
/// `percentage = amount / (vStart + 0.5 * F) * 100`. `percentage` `null`
/// bila penyebut <= 0.
({double amount, double? percentage}) periodReturn({
  required double valueStart,
  required double costStart,
  required double valueEnd,
  required double costEnd,
}) {
  final flow = costEnd - costStart;
  final amount = valueEnd - valueStart - flow;
  final base = valueStart + 0.5 * flow;
  return (amount: amount, percentage: base <= 0 ? null : amount / base * 100);
}

/// Angka yang disimpan di titik histori bulanan: nilai seluruh portofolio
/// (kas ikut) dan modalnya. Modal aset investasi sama dengan "Modal" di
/// Beranda ([investedCapitalOf]); saldo kas ditambahkan apa adanya, karena
/// kas selalu impas. Dengan begitu untung/rugi histori (nilai dikurangi
/// modal) sama dengan untung/rugi di Beranda, dan setoran ke kas tidak
/// terbaca sebagai untung.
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
