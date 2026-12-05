import 'dart:io';

import 'package:http/http.dart' as http;

/// Logo aset yang sudah tersimpan. `round`: gambarnya sudah lingkaran penuh,
/// jadi tampil tanpa latar putih.
typedef AssetLogo = ({File file, bool round});

/// Satu tempat mencari logo. `missingStatuses` adalah jawaban server yang
/// berarti logonya memang tidak ada di sana.
typedef LogoSource = ({
  String fileName,
  Uri url,
  bool round,
  Set<int> missingStatuses,
});

/// Logo aset dari endpoint gambar publik yang tidak resmi: saham BEI dari
/// Stockbit (logo bulat seperti di app-nya), lainnya dan cadangannya dari
/// Financial Modeling Prep. Logo diunduh sekali lalu disimpan sebagai file,
/// jadi tampil tanpa internet sesudahnya. Logo yang tidak tersedia dicatat
/// dengan file penanda supaya tidak diminta ulang tiap kali layar dibuka.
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

  static const _timeout = Duration(seconds: 10);

  /// Logo yang tidak ada di server dicoba lagi setelah selang ini.
  static const missingRetryAfter = Duration(days: 7);

  /// Logo untuk [marketSymbol], atau `null` bila tidak tersedia (tidak ada
  /// di server, offline, atau penyimpanan tidak bisa dipakai). Tidak pernah
  /// melempar: logo hanya hiasan.
  Future<AssetLogo?> logoFor(String marketSymbol) async {
    try {
      final sources = logoSources(marketSymbol);
      if (sources.isEmpty) {
        return null;
      }
      final folder = Directory('${(await _directory()).path}/asset_logos');

      for (final source in sources) {
        final logo = File('${folder.path}/${source.fileName}.png');
        final missing = File('${folder.path}/${source.fileName}.missing');

        if (logo.existsSync()) {
          return (file: logo, round: source.round);
        }
        if (missing.existsSync()) {
          final markedAt = DateTime.tryParse(missing.readAsStringSync());
          if (markedAt != null &&
              _clock().difference(markedAt) < missingRetryAfter) {
            continue;
          }
        }

        final response = await _httpClient.get(source.url).timeout(_timeout);

        if (source.missingStatuses.contains(response.statusCode)) {
          folder.createSync(recursive: true);
          missing.writeAsStringSync(_clock().toIso8601String());
          continue;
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
        return (file: logo, round: source.round);
      }
      return null;
    } on Object catch (_) {
      // path_provider tidak tersedia, jaringan putus, disk penuh, dsb.
      return null;
    }
  }
}

/// Tempat mencari logo untuk simbol Yahoo, terurut dari yang diutamakan.
/// Kosong bila simbolnya tidak punya logo (lihat [fmpLogoName]).
List<LogoSource> logoSources(String marketSymbol) {
  final fmpName = fmpLogoName(marketSymbol);
  if (fmpName == null) {
    return const [];
  }
  String safe(String name) => name.replaceAll(RegExp('[^A-Z0-9.]'), '_');
  final idxTicker = fmpName.endsWith('.JK')
      ? fmpName.substring(0, fmpName.length - 3)
      : null;

  return [
    if (idxTicker != null && idxTicker.isNotEmpty)
      (
        fileName: 'stockbit_${safe(idxTicker)}',
        url: Uri.parse(
          'https://assets.stockbit.com/logos/companies/'
          '${Uri.encodeComponent(idxTicker)}.png',
        ),
        round: true,
        // Stockbit menjawab 403 untuk gambar yang tidak ada.
        missingStatuses: const {HttpStatus.forbidden, HttpStatus.notFound},
      ),
    (
      fileName: safe(fmpName),
      url: Uri.parse(
        'https://financialmodelingprep.com/image-stock/'
        '${Uri.encodeComponent(fmpName)}.png',
      ),
      round: false,
      missingStatuses: const {HttpStatus.notFound},
    ),
  ];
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
