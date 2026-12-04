import 'package:sararia_portfolio/features/portfolio/domain/domain.dart'
    show TxIssue;

class InvalidTargetPercentageException implements Exception {
  const InvalidTargetPercentageException();
}

class TargetPercentageExceededException implements Exception {
  const TargetPercentageExceededException();
}

class GoogleNotConnectedException implements Exception {
  const GoogleNotConnectedException();
}

class GoogleAuthorizationRequiredException implements Exception {
  const GoogleAuthorizationRequiredException();
}

class InvalidBackupFileException implements Exception {
  const InvalidBackupFileException();
}

/// Backup file berasal dari versi skema database yang lebih baru daripada
/// yang dipahami app terpasang saat ini.
class IncompatibleBackupVersionException implements Exception {
  const IncompatibleBackupVersionException();
}

/// Backup file berasal dari versi skema yang terlalu lama untuk dimigrasikan
/// oleh app terpasang.
class OutdatedBackupVersionException implements Exception {
  const OutdatedBackupVersionException();
}

/// Database hasil restore gagal dibuka/dimigrasikan setelah file diganti.
class RestoreVerificationFailedException implements Exception {
  const RestoreVerificationFailedException();
}

class RestoreInProgressException implements Exception {
  const RestoreInProgressException();
}

class InvalidSnapshotException implements Exception {
  const InvalidSnapshotException();
}

class GoogleConnectFailedException implements Exception {
  const GoogleConnectFailedException();
}

class BackupFailedException implements Exception {
  const BackupFailedException();
}

/// Auto-backup terakhir gagal; ditampilkan di pengaturan sampai ada backup
/// yang berhasil.
class AutoBackupFailedException implements Exception {
  const AutoBackupFailedException();
}

class MarketSymbolNotFoundException implements Exception {
  const MarketSymbolNotFoundException();
}

class MarketDataUnavailableException implements Exception {
  const MarketDataUnavailableException();
}

/// Dilempar saat menghapus master aset yang masih punya transaksi. Hapus
/// transaksinya dulu sebelum asetnya bisa dihapus.
class AssetHasHoldingException implements Exception {
  const AssetHasHoldingException();
}

/// Input transaksi tidak sah: jumlah/nominal tidak positif, biaya negatif,
/// kurs nol, dividen pada kas, aset tidak ada, atau transaksi tidak ditemukan.
class InvalidTransactionException implements Exception {
  const InvalidTransactionException();
}

/// Transaksi (tambah, ubah, atau hapus) membuat jumlah jual melebihi yang
/// dipegang pada suatu saat. [issues] berisi `TxIssue` dari domain.
class OversoldTransactionException implements Exception {
  const OversoldTransactionException(this.issues);

  final List<TxIssue> issues;
}
