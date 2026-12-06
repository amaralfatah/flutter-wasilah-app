import 'package:sararia_portfolio/features/market/data/models/price_series.dart';
import 'package:sararia_portfolio/features/portfolio/data/market_valuation.dart';
import 'package:sararia_portfolio/features/portfolio/data/models/asset.dart';
import 'package:sararia_portfolio/features/portfolio/data/models/portfolio_position.dart';
import 'package:sararia_portfolio/features/portfolio/data/models/portfolio_snapshot.dart';
import 'package:sararia_portfolio/features/portfolio/domain/domain.dart';

// Hitungan murni untuk Beranda: perubahan 24 jam, rincian untung/rugi,
// seri nilai, dan return bulanan/tahunan. Tanpa Riverpod dan tanpa UI.

// ======================= TOTAL UNTUNG/RUGI =========================

/// Rincian total untung/rugi (IDR) seluruh aset non-kas, termasuk aset yang
/// sudah terjual habis. Kas selalu impas, jadi tidak menambah untung/rugi.
class TotalPnl {
  const TotalPnl({
    required this.unrealized,
    required this.realized,
    required this.dividends,
  });

  final double unrealized;
  final double realized;
  final double dividends;

  double get total => unrealized + realized + dividends;
}

/// Menghitung [TotalPnl] dari semua transaksi ([txByAsset]) dan nilai
/// pasar posisi aktif ([positions]). `null` bila tak ada transaksi aset
/// non-kas.
TotalPnl? totalPnlOf({
  required Map<String, List<Tx>> txByAsset,
  required List<Asset> assets,
  required List<PortfolioPosition> positions,
}) {
  final valueById = {
    for (final position in positions) position.id: position.currentValue,
  };
  var unrealized = 0.0;
  var realized = 0.0;
  var dividends = 0.0;
  var any = false;
  for (final asset in assets) {
    if (asset.category == AssetCategory.cash) {
      continue;
    }
    final txs = txByAsset[asset.id];
    if (txs == null || txs.isEmpty) {
      continue;
    }
    any = true;
    final position = replay(
      txs,
      lotFactor: lotToShareFactor(asset.marketSymbol),
    );
    if (position.quantity > 0) {
      unrealized += unrealizedIdr(position, valueById[asset.id] ?? 0);
    }
    realized += position.realizedIdr;
    dividends += position.dividendsIdr;
  }
  if (!any) {
    return null;
  }
  return TotalPnl(
    unrealized: unrealized,
    realized: realized,
    dividends: dividends,
  );
}

// ======================= SERI 24 JAM TERAKHIR ======================

/// Satu aset berharga pasar pada seri 24 jam: titik harganya, `units`
/// (nilai IDR sekarang per 1 satuan harga terakhir), dan seri kurs ke IDR
/// bila harganya bukan rupiah.
typedef IntradayHolding = ({
  List<PricePoint> points,
  double units,
  List<PricePoint>? fx,
});

/// Nilai portofolio dari `now - window` sampai titik data terakhir. Tiap
/// aset pasar = `units` x harga terakhir sampai titik itu, dikali kurs
/// saat itu dibanding kurs terakhir bila harganya bukan rupiah; aset lain
/// datar di `flatValue`. Selama bursa tutup harga terakhir dipakai terus,
/// jadi bagiannya datar. Titik pertama adalah nilai tepat di awal jendela,
/// sehingga selisih titik terakhir dan pertama = perubahan 24 jam.
/// Dikecilkan jadi paling banyak [maxPoints] titik.
List<PricePoint> last24hPortfolioSeries({
  required List<IntradayHolding> holdings,
  required double flatValue,
  required DateTime now,
  Duration window = const Duration(hours: 24),
  int maxPoints = 240,
}) {
  final usable = holdings.where((h) => h.points.isNotEmpty).toList();
  if (usable.isEmpty) {
    return const [];
  }
  final start = now.subtract(window);
  final times = <DateTime>{
    start,
    for (final holding in usable) ...[
      for (final point in holding.points)
        if (point.time.isAfter(start)) point.time,
      for (final point in holding.fx ?? const <PricePoint>[])
        if (point.time.isAfter(start)) point.time,
    ],
  }.toList()..sort();
  if (times.last.isBefore(now)) {
    times.add(now);
  }

  final result = [
    for (final time in times)
      PricePoint(
        time: time,
        close: usable.fold(flatValue, (total, holding) {
          final fx = holding.fx;
          final fxFactor = fx == null || fx.isEmpty
              ? 1.0
              : closeAt(fx, time) / fx.last.close;
          return total +
              holding.units * closeAt(holding.points, time) * fxFactor;
        }),
      ),
  ];
  if (result.length <= maxPoints) {
    return result;
  }
  final step = (result.length - 1) / (maxPoints - 1);
  return [
    for (var i = 0; i < maxPoints; i++) result[(i * step).round()],
  ];
}

/// Harga terakhir di atau sebelum [time]; titik pertama bila seri baru
/// dimulai sesudahnya. [points] urut naik dan tidak kosong. Dipakai seri
/// 24 jam portofolio dan pembandingnya.
double closeAt(List<PricePoint> points, DateTime time) {
  var low = 0;
  var high = points.length - 1;
  if (points.first.time.isAfter(time)) {
    return points.first.close;
  }
  while (low < high) {
    final mid = (low + high + 1) ~/ 2;
    if (points[mid].time.isAfter(time)) {
      high = mid - 1;
    } else {
      low = mid;
    }
  }
  return points[low].close;
}

// ======================= RIWAYAT NILAI HARIAN ======================

/// Awal rentang YTD: 31 Desember tahun lalu (penutupan akhir tahun).
DateTime ytdStart(DateTime now) => DateTime(now.year - 1, 12, 31);

/// Rentang grafik Beranda: 1D 1W 1M 3M YTD 1Y All.
enum PortfolioChartRange {
  day(null),
  week(7),
  month(30),
  quarter(90),
  ytd(null),
  year(365),
  all(null);

  const PortfolioChartRange(this.days);

  /// Panjang rentang dalam hari; `null` untuk 1D, YTD, dan All.
  final int? days;
}

/// Menggabungkan seri harian ([daily], urut lama ke baru) dengan titik
/// bulanan lama ([snapshots]) untuk hari sebelum [firstDay].
///
/// Titik terakhir seri harian yang jatuh pada [today] diganti [liveTotal]
/// (nilai pasar terkini); bila belum ada titik hari ini, ditambahkan.
List<DailyPoint> composeValueHistory({
  required List<DailyPoint> daily,
  required List<PortfolioSnapshot> snapshots,
  required DateTime? firstDay,
  required DateTime today,
  double? liveTotal,
}) {
  // Titik bulanan lama hanya untuk hari sebelum transaksi pertama.
  final firstKey = firstDay == null ? null : dayKeyOf(firstDay);
  final old =
      snapshots
          .where(
            // Catatan kosong (nilai 0) tidak membawa informasi.
            (s) =>
                s.totalValue > 0 &&
                (firstKey == null || dayKeyOf(s.recordedAt) < firstKey),
          )
          .toList()
        ..sort((a, b) => a.recordedAt.compareTo(b.recordedAt));
  final result = [
    for (final snapshot in old)
      DailyPoint(
        DateTime(
          snapshot.recordedAt.year,
          snapshot.recordedAt.month,
          snapshot.recordedAt.day,
        ),
        snapshot.totalValue,
        false,
      ),
  ];

  final points = [...daily];
  if (liveTotal != null && points.isNotEmpty) {
    final last = points.last;
    if (dayKeyOf(last.day) == dayKeyOf(today)) {
      points[points.length - 1] = DailyPoint(
        last.day,
        liveTotal,
        last.incomplete,
      );
    }
  }
  return [...result, ...points];
}

/// Titik yang masuk [range] dihitung dari [now]. All memuat semuanya.
List<DailyPoint> pointsInRange(
  List<DailyPoint> points,
  PortfolioChartRange range,
  DateTime now,
) {
  final days = range.days;
  final DateTime start;
  if (range == PortfolioChartRange.ytd) {
    start = ytdStart(now);
  } else if (days == null) {
    return points;
  } else {
    start = DateTime(now.year, now.month, now.day - days);
  }
  final boundary = dayKeyOf(start);
  return points.where((p) => dayKeyOf(p.day) >= boundary).toList();
}

// ================ PERUBAHAN NILAI HARIAN/BULANAN/TAHUNAN ============

/// Panjang satu baris tabel perubahan nilai.
enum ReturnPeriod { daily, monthly, yearly }

/// Satu baris tabel: hari, bulan, atau tahun ([period]), nilai akhir
/// periode ([value]), dan selisihnya dari nilai akhir periode sebelumnya
/// dalam rupiah ([change]) dan persen ([percent]). Setoran dan penarikan
/// ikut terhitung. `null` bila belum ada pembanding.
class PeriodReturnRow {
  const PeriodReturnRow({
    required this.period,
    required this.value,
    required this.change,
    required this.percent,
  });

  final DateTime period;
  final double value;
  final double? change;
  final double? percent;
}

/// Baris per [by] (hari, bulan, atau tahun) dari [points] (urut lama ke
/// baru), terbaru dulu.
///
/// Nilai = titik terakhir periode. Perubahan dihitung dari titik terakhir
/// periode sebelumnya; periode pertama tidak punya pembanding (`null`),
/// karena titik pertamanya adalah awal catatan, bukan perubahan. Persen =
/// perubahan dibagi nilai periode sebelumnya.
List<PeriodReturnRow> periodReturnRows(
  List<DailyPoint> points, {
  required ReturnPeriod by,
}) {
  if (points.isEmpty) {
    return const [];
  }
  DateTime periodOf(DateTime d) => switch (by) {
    ReturnPeriod.daily => DateTime(d.year, d.month, d.day),
    ReturnPeriod.monthly => DateTime(d.year, d.month),
    ReturnPeriod.yearly => DateTime(d.year),
  };

  final groups = <List<DailyPoint>>[];
  for (final point in points) {
    if (groups.isNotEmpty &&
        periodOf(groups.last.last.day) == periodOf(point.day)) {
      groups.last.add(point);
    } else {
      groups.add([point]);
    }
  }

  final rows = <PeriodReturnRow>[];
  for (var i = 0; i < groups.length; i++) {
    final end = groups[i].last;
    final start = i > 0 ? groups[i - 1].last : null;
    final change = start == null ? null : end.valueIdr - start.valueIdr;
    rows.add(
      PeriodReturnRow(
        period: periodOf(end.day),
        value: end.valueIdr,
        change: change,
        percent: change == null || start!.valueIdr <= 0
            ? null
            : change / start.valueIdr * 100,
      ),
    );
  }
  return rows.reversed.toList(growable: false);
}
