import 'package:sararia_portfolio/features/portfolio/data/models/asset.dart';

/// CRUD master data aset (`assets`). Posisi (jumlah, modal, nilai)
/// dihitung di `PortfolioRepository`, bukan di sini.
abstract interface class AssetRepository {
  Future<List<Asset>> getAssets();

  Future<Asset?> getAssetById(String assetId);

  Future<void> createAsset(Asset asset);

  Future<void> updateAsset(Asset asset);

  /// Menghapus master aset. Melempar `AssetHasHoldingException` (lihat
  /// `core/errors/app_exceptions.dart`) bila aset masih punya transaksi.
  /// Histori lama dan harga manualnya ikut terhapus bersama asetnya.
  Future<void> deleteAsset(String assetId);
}
