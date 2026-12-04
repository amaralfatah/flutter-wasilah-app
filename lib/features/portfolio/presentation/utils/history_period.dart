import 'package:sararia_portfolio/features/portfolio/data/models/value_snapshot.dart';

/// Snapshot yang masuk jendela periode, dibandingkan per bulan (histori
/// bulanan, satu titik per bulan). Bulan awal ikut sebagai titik acuan
/// supaya return periode punya nilai awal: 1 bulan di bulan Maret memuat
/// Februari dan Maret. [months] `null` dan [yearToDate] `true` berarti
/// sejak Desember tahun lalu; keduanya kosong berarti semua histori.
/// Urutan [history] dipertahankan.
List<T> snapshotsInPeriod<T extends ValueSnapshot>(
  List<T> history,
  DateTime now, {
  int? months,
  bool yearToDate = false,
}) {
  final firstIndex = yearToDate
      ? (now.year - 1) * 12 + 11
      : months == null
      ? null
      : now.year * 12 + (now.month - 1) - months;
  if (firstIndex == null) {
    return history;
  }
  return history
      .where(
        (item) =>
            item.recordedAt.year * 12 + (item.recordedAt.month - 1) >=
            firstIndex,
      )
      .toList();
}
