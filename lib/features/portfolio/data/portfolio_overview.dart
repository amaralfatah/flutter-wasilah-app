import 'package:sararia_portfolio/features/market/data/models/market_quote.dart';
import 'package:sararia_portfolio/features/market/data/models/price_series.dart';
import 'package:sararia_portfolio/features/portfolio/data/market_valuation.dart';
import 'package:sararia_portfolio/features/portfolio/data/models/asset.dart';
import 'package:sararia_portfolio/features/portfolio/data/models/portfolio_position.dart';
import 'package:sararia_portfolio/features/portfolio/data/models/portfolio_return.dart';
import 'package:sararia_portfolio/features/portfolio/data/models/portfolio_snapshot.dart';
import 'package:sararia_portfolio/features/portfolio/domain/domain.dart';
import 'package:sararia_portfolio/features/portfolio/domain/replay.dart';

// Hitungan murni untuk Beranda: perubahan 24 jam, rincian untung/rugi,
// seri nilai, dan return bulanan/tahunan. Tanpa Riverpod dan tanpa UI.

// ======================= TOTAL UNTUNG/RUGI =========================

/// Rincian total untung/rugi (IDR) seluruh aset non-kas, termasuk aset yang
/// sudah terjual habis, plus [cash] dan [costHeld] supaya kotak Beranda
/// menjumlah ke nilai portofolio: kas + modal aset yang dipegang + untung/rugi
/// belum terealisasi = total nilai di header.
class TotalPnl {
  const TotalPnl({
    required this.unrealized,
    required this.realized,
    required this.dividends,
    required this.totalBought,
    this.cash = 0,
    this.costHeld = 0,
  });

  final double unrealized;
  final double realized;
  final double dividends;

  /// Total modal semua pembelian non-kas, termasuk aset yang sudah terjual;
  /// penyebut persen.
  final double totalBought;

  /// Nilai saat ini seluruh aset kas; tidak ikut untung/rugi.
  final double cash;

  /// Modal aset non-kas yang masih dipegang (modal tersisa, bukan semua
  /// pembelian).
  final double costHeld;

  double get total => unrealized + realized + dividends;

  /// Total untung/rugi ÷ modal beli; `null` bila belum pernah beli.
  double? get percent => totalBought <= 0 ? null : total / totalBought * 100;

  /// Baris rincian yang bernilai bukan nol, urut Belum terealisasi,
  /// Terealisasi, Dividen.
  List<({PnlPart part, double amount})> get parts => [
    for (final entry in [
      (part: PnlPart.unrealized, amount: unrealized),
      (part: PnlPart.realized, amount: realized),
      (part: PnlPart.dividends, amount: dividends),
    ])
      if (entry.amount.abs() >= 0.5) entry,
  ];
}

enum PnlPart { unrealized, realized, dividends }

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
  var bought = 0.0;
  var costHeld = 0.0;
  var any = false;
  final cash = positions
      .where((p) => p.category == AssetCategory.cash)
      .fold<double>(0, (sum, p) => sum + p.currentValue);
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
      costHeld += position.costBasisIdr;
    }
    realized += position.realizedIdr;
    dividends += position.dividendsIdr;
    bought += position.totalBoughtIdr;
  }
  if (!any) {
    return null;
  }
  return TotalPnl(
    unrealized: unrealized,
    realized: realized,
    dividends: dividends,
    totalBought: bought,
    cash: cash,
    costHeld: costHeld,
  );
}

// ======================= PERUBAHAN 24 JAM ==========================

typedef DayChange = ({double amount, double? percent});

/// Perubahan nilai 24 jam: harga sekarang dibanding penutupan sebelumnya,
/// dikali jumlah yang dipegang sekarang. Hanya aset yang dinilai pasar yang
/// berubah; aset lain dianggap datar. Persen dibagi nilai kemarin aset
/// non-kas (kas tidak ikut). `null` bila tak ada aset yang punya acuan
/// penutupan sebelumnya.
DayChange? dayChangeOf(
  List<PortfolioPosition> positions,
  Map<String, MarketQuote> quotes,
) {
  var amount = 0.0;
  var base = 0.0;
  var counted = false;
  for (final position in positions) {
    if (position.category == AssetCategory.cash) {
      continue;
    }
    final current = position.currentValue;
    final symbol = marketValuationSymbolOf(position);
    final quote = symbol == null ? null : quotes[symbol];
    final previous = quote?.previousClose;
    if (symbol == null ||
        quote == null ||
        previous == null ||
        !position.isMarketValued) {
      base += current;
      continue;
    }
    final currency = quote.currency.trim().toUpperCase();
    final rate = rateToIdrFrom(currency, quotes);
    if (rate == null) {
      base += current;
      continue;
    }
    final previousRate = currency == 'IDR' || currency.isEmpty
        ? 1.0
        : (quotes[fxSymbolOf(currency)]?.previousClose ?? rate);
    final previousValue = marketValueIdr(
      quantity: position.quantity ?? 0,
      symbol: symbol,
      price: previous,
      rateToIdr: previousRate,
    );
    counted = true;
    amount += current - previousValue;
    base += previousValue;
  }
  if (!counted) {
    return null;
  }
  return (amount: amount, percent: base > 0 ? amount / base * 100 : null);
}

// ======================= SERI INTRADAY (24H) =======================

/// Satu aset berharga pasar pada seri intraday: titik harganya dan `units`
/// (nilai IDR per 1 satuan harga).
typedef IntradayHolding = ({List<PricePoint> points, double units});

/// Nilai portofolio per titik waktu hari ini: tiap aset pasar = `units` x
/// harga terakhir sampai titik itu, ditambah `flatValue` (aset lain, datar).
/// Dikecilkan jadi paling banyak [maxPoints] titik.
List<PricePoint> intradayPortfolioSeries({
  required List<IntradayHolding> holdings,
  required double flatValue,
  int maxPoints = 240,
}) {
  final usable = holdings.where((h) => h.points.isNotEmpty).toList();
  if (usable.isEmpty) {
    return const [];
  }
  final times = <DateTime>{
    for (final holding in usable)
      for (final point in holding.points) point.time,
  }.toList()..sort();

  final cursors = List<int>.filled(usable.length, 0);
  final result = <PricePoint>[];
  for (final time in times) {
    var total = flatValue;
    for (var i = 0; i < usable.length; i++) {
      final points = usable[i].points;
      while (cursors[i] + 1 < points.length &&
          !points[cursors[i] + 1].time.isAfter(time)) {
        cursors[i]++;
      }
      total += points[cursors[i]].close * usable[i].units;
    }
    result.add(PricePoint(time: time, close: total));
  }
  if (result.length <= maxPoints) {
    return result;
  }
  final step = (result.length - 1) / (maxPoints - 1);
  return [
    for (var i = 0; i < maxPoints; i++) result[(i * step).round()],
  ];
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

// ======================= RETURN BULANAN/TAHUNAN ====================

/// Satu titik riwayat: nilai total yang ditampilkan ([total]) plus angka
/// untuk menghitung return ([perfValue], [perfCost]; `null` bila tak ada).
class PerformancePoint {
  const PerformancePoint({
    required this.day,
    required this.total,
    required this.perfValue,
    required this.perfCost,
  });

  final DateTime day;
  final double total;
  final double? perfValue;
  final double? perfCost;
}

/// Angka return per hari untuk [daily] (urut lama ke baru): nilai aset
/// non-kas ditambah dividen kumulatif, dan modal bersih (beli dikurangi
/// hasil jual kumulatif). Dengan begitu setoran kas tidak terbaca untung,
/// jual dengan untung tidak terbaca rugi, dan dividen ikut return.
List<PerformancePoint> performancePoints({
  required List<DailyPoint> daily,
  required Map<String, List<Tx>> txByAsset,
  required Map<String, double> lotFactors,
  required Set<String> cashAssetIds,
}) {
  final txLists = <List<Tx>>[];
  final ledgers = <Ledger>[];
  final cash = <bool>[];
  final indexes = <int>[];
  for (final entry in txByAsset.entries) {
    if (entry.value.isEmpty) {
      continue;
    }
    final isCash = cashAssetIds.contains(entry.key);
    txLists.add([...entry.value]..sort(compareTx));
    ledgers.add(Ledger(lotFactor: lotFactors[entry.key] ?? 1, isCash: isCash));
    cash.add(isCash);
    indexes.add(0);
  }

  final result = <PerformancePoint>[];
  for (final point in daily) {
    final key = dayKeyOf(point.day);
    var cashQty = 0.0;
    var dividends = 0.0;
    var net = 0.0;
    for (var i = 0; i < ledgers.length; i++) {
      final txs = txLists[i];
      while (indexes[i] < txs.length &&
          dayKeyOf(txs[indexes[i]].occurredAt) <= key) {
        ledgers[i].apply(txs[indexes[i]++]);
      }
      final position = ledgers[i].position;
      if (cash[i]) {
        cashQty += position.quantity;
      } else {
        dividends += position.dividendsIdr;
        net += position.totalBoughtIdr - position.totalSoldIdr;
      }
    }
    result.add(
      PerformancePoint(
        day: point.day,
        total: point.valueIdr,
        perfValue: point.valueIdr - cashQty + dividends,
        perfCost: net,
      ),
    );
  }
  return result;
}

/// Satu baris return: bulan atau tahun ([period]), nilai akhir periode, serta
/// untung/rugi periode itu dalam rupiah ([amount]) dan persen ([percent]);
/// `null` bila belum bisa dihitung.
class PeriodReturnRow {
  const PeriodReturnRow({
    required this.period,
    required this.value,
    required this.amount,
    required this.percent,
  });

  final DateTime period;
  final double value;
  final double? amount;
  final double? percent;
}

/// Baris return per bulan atau [yearly] per tahun, terbaru dulu.
///
/// Nilai = titik terakhir periode. Return dihitung [periodReturn] dari titik
/// terakhir periode sebelumnya; periode pertama dari titik pertamanya
/// sendiri (`null` bila hanya ada satu titik).
List<PeriodReturnRow> periodReturnRows(
  List<PerformancePoint> points, {
  required bool yearly,
}) {
  if (points.isEmpty) {
    return const [];
  }
  int keyOf(DateTime d) => yearly ? d.year : d.year * 12 + d.month - 1;

  final groups = <List<PerformancePoint>>[];
  for (final point in points) {
    if (groups.isNotEmpty && keyOf(groups.last.last.day) == keyOf(point.day)) {
      groups.last.add(point);
    } else {
      groups.add([point]);
    }
  }

  final rows = <PeriodReturnRow>[];
  for (var i = 0; i < groups.length; i++) {
    final end = groups[i].last;
    final start = i > 0
        ? groups[i - 1].last
        : (groups[i].length > 1 ? groups[i].first : null);
    double? amount;
    double? percent;
    if (start != null &&
        start.perfValue != null &&
        start.perfCost != null &&
        end.perfValue != null &&
        end.perfCost != null) {
      final result = periodReturn(
        valueStart: start.perfValue!,
        costStart: start.perfCost!,
        valueEnd: end.perfValue!,
        costEnd: end.perfCost!,
      );
      amount = result.amount;
      percent = result.percentage;
    }
    rows.add(
      PeriodReturnRow(
        period: yearly
            ? DateTime(end.day.year)
            : DateTime(end.day.year, end.day.month),
        value: end.total,
        amount: amount,
        percent: percent,
      ),
    );
  }
  return rows.reversed.toList(growable: false);
}

/// Titik return untuk bulan-bulan sebelum transaksi pertama: dari titik
/// bulanan lama (nilai dan modal tercatat).
List<PerformancePoint> snapshotPerformancePoints(
  List<PortfolioSnapshot> snapshots, {
  DateTime? before,
}) {
  final beforeKey = before == null ? null : dayKeyOf(before);
  final old =
      snapshots
          .where(
            (s) => beforeKey == null || dayKeyOf(s.recordedAt) < beforeKey,
          )
          .toList()
        ..sort((a, b) => a.recordedAt.compareTo(b.recordedAt));
  return [
    for (final snapshot in old)
      PerformancePoint(
        day: DateTime(
          snapshot.recordedAt.year,
          snapshot.recordedAt.month,
          snapshot.recordedAt.day,
        ),
        total: snapshot.totalValue,
        perfValue: snapshot.totalCost == null ? null : snapshot.totalValue,
        perfCost: snapshot.totalCost,
      ),
  ];
}
