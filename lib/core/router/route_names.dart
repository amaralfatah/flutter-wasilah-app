abstract final class RouteNames {
  static const String dashboard = '/dashboard';
  // Return bulanan & tahunan, dibuka dari Beranda (bukan tab).
  static const String returnsSegment = 'returns';
  static const String returns = '/dashboard/returns';
  // Perbandingan dengan IHSG, S&P 500, dan Bitcoin, dibuka dari Beranda.
  static const String compareSegment = 'compare';
  static const String compare = '/dashboard/compare';

  // Portofolio (holding): posisi, modal, transaksi per aset.
  static const String portfolio = '/portfolio';
  static const String portfolioMarketSegment = 'market';
  // Aset yang sudah terjual habis; didaftarkan sebelum `/portfolio/:id`.
  static const String soldAssets = '/portfolio/sold';

  // Master aset: identitas aset, dikelola dari Pengaturan.
  static const String masterAssets = '/settings/assets';
  static const String masterAssetCreate = '/settings/assets/new';

  // Form transaksi (beli/jual/dividen), layar penuh di luar tab.
  // `transactionNew` menerima query `assetId` dan `type` (buy/sell/dividend).
  static const String transactionNew = '/transaction/new';
  static const String transactionEdit = '/transaction/:txId';

  /// Alamat form transaksi baru, opsional dengan aset dan jenis awal.
  static String transactionNewPath({String? assetId, String? type}) => Uri(
    path: transactionNew,
    queryParameters: {'assetId': ?assetId, 'type': ?type},
  ).toString();

  /// Alamat form ubah untuk transaksi [txId].
  static String transactionEditPath(String txId) =>
      transactionEdit.replaceFirst(':txId', Uri.encodeComponent(txId));

  static const String target = '/target';
  static const String targetCreate = '/target/new';
  static const String settings = '/settings';
  static const String backupRestore = '/settings/backup/restore';
  static const String rebuildHistory = '/settings/rebuild-history';
}
