import 'package:sararia_portfolio/features/portfolio/domain/domain.dart';

/// Transaksi beli/jual/dividen dan harga manual. Setiap tulis divalidasi
/// terhadap linimasa aset: input tidak sah melempar
/// `InvalidTransactionException`, jual yang melebihi jumlah dipegang melempar
/// `OversoldTransactionException`; data tidak berubah bila ditolak.
abstract interface class TransactionRepository {
  /// Terbaru lebih dulu. [assetId] null berarti semua aset.
  Stream<List<Tx>> watchTransactions({String? assetId});

  Future<List<Tx>> listTransactions({String? assetId});

  /// [cashAssetId]: beli dibayar dari (atau hasil jual masuk ke) aset kas
  /// itu, dicatat sebagai tarik/setor kas berpasangan ([cashLegIdOf]).
  Future<void> addTransaction(Tx tx, {String? cashAssetId});

  /// Mengganti transaksi ber-id sama. Boleh memindahkan ke aset lain; kedua
  /// linimasa divalidasi. Pasangan kas lama diganti sesuai [cashAssetId]
  /// (`null` melepasnya).
  Future<void> updateTransaction(Tx tx, {String? cashAssetId});

  /// Ikut menghapus pasangan kasnya.
  Future<void> deleteTransaction(String id);

  /// Memasukkan kembali transaksi yang baru dihapus (urungkan).
  Future<void> restoreTransaction(Tx tx);

  Future<void> addManualPrice({
    required String assetId,
    required double price,
    required DateTime recordedAt,
    String currency = 'IDR',
  });

  /// Terbaru lebih dulu.
  Future<List<ManualPrice>> manualPrices(String assetId);

  Stream<List<ManualPrice>> watchManualPrices(String assetId);

  Future<void> deleteManualPrice(String id);
}
