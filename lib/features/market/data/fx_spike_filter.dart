import 'package:sararia_portfolio/features/portfolio/domain/domain.dart'
    show DayPrice, closeOn;

/// Simbol kurs Yahoo (`USDIDR=X`, `EURIDR=X`, ...).
bool isFxSymbol(String symbol) => symbol.endsWith('=X');

/// Lompatan dari penutupan sebelumnya yang masih dianggap pergerakan biasa.
const _maxMove = 0.015;

/// Seberapa dekat kurs harus kembali ke tingkat sebelum lompatan.
const _returnTolerance = 0.01;

/// Paling banyak titik berturut-turut yang bisa dibuang sebagai satu
/// lonjakan.
const _maxRun = 5;

/// Buang penutupan kurs yang melompat lebih dari 1,5% lalu kembali ke
/// tingkat semula (selisih paling banyak 1%) dalam paling lama [_maxRun]
/// titik.
///
/// Riwayat `USDIDR=X` Yahoo kadang memuat penutupan sekitar 3% di bawah
/// kurs sebenarnya selama satu sampai empat hari, lalu kembali lagi.
/// Rupiah tidak bergerak seperti itu, dan untung/rugi aset dolar ikut
/// naik-turun palsu karenanya. Titik yang dibuang tidak diganti: [closeOn]
/// memakai penutupan sebelumnya. Lompatan yang tidak kembali (kurs memang
/// pindah tingkat) tetap dipakai, begitu pula lompatan di ujung riwayat
/// yang belum bisa dipastikan.
List<DayPrice> withoutFxSpikes(List<DayPrice> closes) {
  if (closes.length < 3) {
    return closes;
  }
  double gap(double a, double b) => (a / b - 1).abs();

  final kept = <DayPrice>[closes.first];
  var i = 1;
  while (i < closes.length) {
    final anchor = kept.last.close;
    if (gap(closes[i].close, anchor) <= _maxMove) {
      kept.add(closes[i++]);
      continue;
    }
    // Cari titik yang kembali ke tingkat sebelum lompatan.
    int? back;
    for (var j = i + 1; j < closes.length && j <= i + _maxRun; j++) {
      if (gap(closes[j].close, anchor) <= _returnTolerance) {
        back = j;
        break;
      }
    }
    if (back == null) {
      kept.add(closes[i++]);
    } else {
      i = back;
    }
  }
  return kept;
}
