import 'dart:io';

import 'package:http/http.dart' as http;

/// Logo aset dari Financial Modeling Prep (endpoint gambar publik, tidak
/// resmi). Logo diunduh sekali lalu disimpan sebagai file, jadi tampil
/// tanpa internet sesudahnya. Logo yang tidak tersedia dicatat dengan file
/// penanda supaya tidak diminta ulang tiap kali layar dibuka.
class AssetLogoRepository {
  AssetLogoRepository(
    this._httpClient, {
    required Future<Directory> Function() directory,
    DateTime Function()? clock,
  }) : _directory = directory,
       _clock = clock ?? DateTime.now;

  final http.Client _httpClient;
  final Future<Directory> Function() _directory;
  final DateTime Function() _clock;

  static const _baseUrl = 'https://financialmodelingprep.com/image-stock';
  static const _timeout = Duration(seconds: 10);

  /// Logo yang tidak ada di FMP dicoba lagi setelah selang ini.
  static const missingRetryAfter = Duration(days: 7);

  /// File logo untuk [marketSymbol], atau `null` bila tidak tersedia
  /// (tidak ada di FMP, offline, atau penyimpanan tidak bisa dipakai).
  /// Tidak pernah melempar: logo hanya hiasan.
  Future<File?> logoFor(String marketSymbol) async {
    final remoteName = fmpLogoName(marketSymbol);
    if (remoteName == null) {
      return null;
    }

    try {
      final folder = Directory('${(await _directory()).path}/asset_logos');
      final fileName = remoteName.replaceAll(RegExp('[^A-Z0-9.]'), '_');
      final logo = File('${folder.path}/$fileName.png');
      final missing = File('${folder.path}/$fileName.missing');

      if (logo.existsSync()) {
        return logo;
      }
      if (missing.existsSync()) {
        final markedAt = DateTime.tryParse(missing.readAsStringSync());
        if (markedAt != null &&
            _clock().difference(markedAt) < missingRetryAfter) {
          return null;
        }
      }

      final response = await _httpClient
          .get(
            Uri.parse('$_baseUrl/${Uri.encodeComponent(remoteName)}.png'),
          )
          .timeout(_timeout);

      if (response.statusCode == HttpStatus.notFound) {
        folder.createSync(recursive: true);
        missing.writeAsStringSync(_clock().toIso8601String());
        return null;
      }
      final contentType = response.headers['content-type'] ?? '';
      if (response.statusCode != HttpStatus.ok ||
          !contentType.startsWith('image/') ||
          response.bodyBytes.isEmpty) {
        // Gangguan sementara: tidak dicatat, dicoba lagi lain kali.
        return null;
      }

      folder.createSync(recursive: true);
      // Tulis ke file sementara dulu supaya file logo tidak pernah
      // setengah jadi bila app ditutup di tengah penulisan.
      File('${logo.path}.tmp')
        ..writeAsBytesSync(response.bodyBytes, flush: true)
        ..renameSync(logo.path);
      if (missing.existsSync()) {
        missing.deleteSync();
      }
      return logo;
    } on Object catch (_) {
      // path_provider tidak tersedia, jaringan putus, disk penuh, dsb.
      return null;
    }
  }
}

/// Nama file logo di FMP untuk simbol Yahoo: saham dipakai apa adanya
/// (`BBCA.JK`, `AAPL`), kripto tanpa tanda hubung (`BTC-USD` -> `BTCUSD`).
/// Indeks (`^JKSE`), forex/futures (`=X`, `=F`), dan simbol kosong tidak
/// punya logo.
String? fmpLogoName(String marketSymbol) {
  final symbol = marketSymbol.trim().toUpperCase();
  if (symbol.isEmpty || symbol.contains('^') || symbol.contains('=')) {
    return null;
  }
  return symbol.replaceAll('-', '');
}
