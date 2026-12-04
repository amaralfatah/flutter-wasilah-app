import 'package:sararia_portfolio/features/portfolio/data/models/allocation_target.dart';
import 'package:sararia_portfolio/features/portfolio/data/models/asset_snapshot.dart';
import 'package:sararia_portfolio/features/portfolio/data/models/portfolio_position.dart';
import 'package:sararia_portfolio/features/portfolio/data/models/portfolio_snapshot.dart';
import 'package:sararia_portfolio/features/portfolio/data/models/portfolio_summary.dart';

/// Sisi porto: posisi (dihitung dari transaksi), histori bulanan, dan
/// target alokasi. Master data aset
/// (nama/kode/kategori/simbol) ada di `AssetRepository`.
abstract interface class PortfolioRepository {
  Future<PortfolioSummary> getPortfolioSummary();

  /// Aset yang punya transaksi dan jumlahnya lebih dari nol, nilai terbesar
  /// dulu. Aset yang sudah terjual habis tidak ikut.
  Future<List<PortfolioPosition>> getPositions();

  Future<PortfolioPosition?> getPositionByAssetId(String assetId);

  Future<List<PortfolioSnapshot>> getPortfolioHistory();

  /// Histori per-aset lama (`asset_snapshots`), hanya dibaca. Tidak ada
  /// penulisan baru sejak transaksi menjadi satu-satunya sumber data.
  Future<List<AssetSnapshot>> getAssetHistory(String assetId);

  /// Menyimpan titik histori bulan ini ([now], default sekarang): satu baris
  /// per bulan, diganti setiap kali nilainya berubah. Catatan bulan itu
  /// dipertahankan. Tidak menulis bila angkanya sama dengan yang tersimpan.
  Future<void> recordMonthlySnapshot({
    required double totalValue,
    required double? totalCost,
    DateTime? now,
  });

  Future<List<AllocationTarget>> getAllocationTargets();

  Future<void> saveAllocationTarget(AllocationTarget target);

  Future<void> deleteAllocationTarget(String targetId);

  /// Berbunyi setiap kali data aset/portofolio berubah (termasuk master aset,
  /// karena berbagi database yang sama).
  Stream<void> get changes;
}
