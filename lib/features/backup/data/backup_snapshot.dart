import 'dart:io';

import 'package:flutter_wasilah_app/core/database/app_database.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqlite3/sqlite3.dart' as sqlite3;

class BackupSnapshotService {
  const BackupSnapshotService({
    Future<Directory> Function() tempDirectory = getTemporaryDirectory,
  }) : _tempDirectory = tempDirectory;

  /// Folder tempat snapshot ditulis. Bisa diganti di test, karena
  /// `path_provider` tidak tersedia tanpa platform.
  final Future<Directory> Function() _tempDirectory;

  Future<File> createSnapshot(AppDatabase database) async {
    final tempDir = await _tempDirectory();
    final snapshotPath = p.join(
      tempDir.path,
      'wasilah_backup_${DateTime.now().millisecondsSinceEpoch}.sqlite',
    );
    final snapshotFile = File(snapshotPath);
    if (snapshotFile.existsSync()) {
      await snapshotFile.delete();
    }

    final escapedPath = snapshotPath.replaceAll("'", "''");
    await database.customStatement("VACUUM INTO '$escapedPath'");

    return snapshotFile;
  }

  bool isValidSqliteFile(File file) {
    if (!file.existsSync() || file.lengthSync() == 0) {
      return false;
    }

    sqlite3.Database? database;
    try {
      database = sqlite3.sqlite3.open(
        file.path,
        mode: sqlite3.OpenMode.readOnly,
      );
      final result = database.select('PRAGMA integrity_check');
      return result.isNotEmpty && result.first.values.first == 'ok';
    } on Object {
      return false;
    } finally {
      database?.dispose();
    }
  }

  /// Skema drift (`PRAGMA user_version`) yang tersimpan di [file], atau null
  /// kalau file tidak bisa dibuka. Panggil hanya setelah [isValidSqliteFile].
  int? readSchemaVersion(File file) {
    sqlite3.Database? database;
    try {
      database = sqlite3.sqlite3.open(
        file.path,
        mode: sqlite3.OpenMode.readOnly,
      );
      final result = database.select('PRAGMA user_version');
      return result.first.values.first as int?;
    } on Object {
      return null;
    } finally {
      database?.dispose();
    }
  }
}
