import 'package:sararia_portfolio/features/portfolio/domain/models.dart';
import 'package:sararia_portfolio/features/portfolio/domain/replay.dart';

/// Satu hari portofolio: nilai, modal bersih, dan total modal beli
/// (semuanya IDR).
///
/// `value` = nilai yang dipegang (portofolio: seluruhnya termasuk kas,
/// ditambah dividen kumulatif), `cost` = uang bersih yang masuk (saldo kas
/// ditambah beli dikurangi hasil jual aset non-kas), `bought` = modal beli
/// aset non-kas kumulatif.
class BenchPoint {
  const BenchPoint({
    required this.day,
    required this.value,
    required this.cost,
    required this.bought,
  });

  final DateTime day;
  final double value;
  final double cost;
  final double bought;
}

/// Satu titik return (persen) pada satu hari.
///
/// [amount] adalah untung/rugi IDR pada periode yang sama dengan [percent]:
/// perubahan (nilai - modal bersih) dari awal rentang sampai hari itu.
class ReturnPoint {
  const ReturnPoint(this.day, this.percent, {this.amount});
  final DateTime day;
  final double? percent;
  final double? amount;
}

/// Titik return portofolio sendiri: nilai seluruh portofolio (kas ikut,
/// karena kas adalah dana siap beli) + dividen kumulatif, uang bersih yang
/// masuk, dan modal beli kumulatif per hari dari [daily] (urut lama ke
/// baru, nilai seluruh portofolio termasuk kas).
List<BenchPoint> portfolioBenchPoints({
  required List<DailyPoint> daily,
  required Map<String, List<Tx>> txByAsset,
  required Map<String, double> lotFactors,
  required Set<String> cashAssetIds,
}) {
  final lists = <List<Tx>>[];
  final ledgers = <Ledger>[];
  final cash = <bool>[];
  final indexes = <int>[];
  for (final entry in txByAsset.entries) {
    if (entry.value.isEmpty) {
      continue;
    }
    final isCash = cashAssetIds.contains(entry.key);
    lists.add([...entry.value]..sort(compareTx));
    ledgers.add(Ledger(lotFactor: lotFactors[entry.key] ?? 1, isCash: isCash));
    cash.add(isCash);
    indexes.add(0);
  }
  final result = <BenchPoint>[];
  for (final point in daily) {
    final key = dayKeyOf(point.day);
    var dividends = 0.0;
    var net = 0.0;
    var bought = 0.0;
    for (var i = 0; i < ledgers.length; i++) {
      final txs = lists[i];
      while (indexes[i] < txs.length &&
          dayKeyOf(txs[indexes[i]].occurredAt) <= key) {
        ledgers[i].apply(txs[indexes[i]++]);
      }
      final position = ledgers[i].position;
      if (cash[i]) {
        // Saldo kas = uang bersih yang masuk lewat kas.
        net += position.quantity;
      } else {
        dividends += position.dividendsIdr;
        net += position.totalBoughtIdr - position.totalSoldIdr;
        bought += position.totalBoughtIdr;
      }
    }
    result.add(
      BenchPoint(
        day: point.day,
        value: point.valueIdr + dividends,
        cost: net,
        bought: bought,
      ),
    );
  }
  return result;
}

/// Return time-weighted (persen) dari [points]: return harian disambung,
/// jadi beli, jual, dan setoran tidak mengubah persen (tidak ada
/// "pengenceran" saat modal baru masuk). Sama dengan "Cumulative Portfolio
/// Return" di Stockbit.
///
/// Return harian = (nilai hari ini - nilai kemarin - arus modal) / (nilai
/// kemarin + arus beli); beli dianggap terjadi di awal hari, jual di akhir.
/// Tanpa [startDay]: dari titik pertama (hari transaksi pertama), datar 0
/// sampai pembelian pertama, dan hari pembelian sudah memuat selisih harga
/// beli dan penutupan. Dengan [startDay]: dari titik pertama pada atau
/// setelah hari itu (titik awal 0), juga bila [startDay] jatuh sebelum
/// transaksi pertama (YTD, 1Y): posisi pembuka dihitung dengan nilai pasar
/// hari pertama, jadi untung yang terbentuk sebelum dicatat tidak masuk
/// return periode itu. Kosong bila belum ada pembelian.
List<ReturnPoint> twrSeries(List<BenchPoint> points, {DateTime? startDay}) {
  if (!points.any((p) => p.bought > 0)) {
    return const [];
  }
  var from = 0;
  if (startDay != null) {
    final startKey = dayKeyOf(startDay);
    from = points.indexWhere((p) => dayKeyOf(p.day) >= startKey);
    if (from < 0) {
      return const [];
    }
  }
  // Tanpa [startDay] (All): hari pertama ikut dihitung terhadap keadaan
  // sebelum ada modal, supaya beli di hari pertama tidak kehilangan selisih
  // harganya.
  final sinceStart = startDay == null;
  final base = sinceStart
      ? BenchPoint(day: points.first.day, value: 0, cost: 0, bought: 0)
      : points[from];
  var growth = 1.0;
  final result = <ReturnPoint>[];
  if (!sinceStart) {
    result.add(ReturnPoint(base.day, 0, amount: 0));
  }
  for (var i = sinceStart ? 0 : from + 1; i < points.length; i++) {
    final prev = sinceStart && i == 0 ? base : points[i - 1];
    final p = points[i];
    final flow = p.cost - prev.cost;
    final denominator = prev.value + (flow > 0 ? flow : 0);
    if (denominator > 0) {
      growth *= 1 + (p.value - prev.value - flow) / denominator;
    }
    result.add(
      ReturnPoint(
        p.day,
        (growth - 1) * 100,
        amount: _windowAmount(base, p),
      ),
    );
  }
  return result;
}

/// Untung/rugi per hari dari awal rentang dengan persen terhadap modal:
/// `amount / (nilai awal rentang + uang bersih yang masuk sesudahnya)`.
/// Berbeda dengan [twrSeries], persen ini sejalan dengan angka rupiahnya
/// (untung Rp6 jt dari modal Rp100 jt = 6%), jadi cocok untuk Beranda.
/// Awal rentang sama dengan [twrSeries]: tanpa [startDay] dari keadaan
/// sebelum ada modal, dengan [startDay] dari titik pertama pada atau setelah
/// hari itu. Persen `null` bila modalnya nol atau kurang.
List<ReturnPoint> capitalReturnSeries(
  List<BenchPoint> points, {
  DateTime? startDay,
}) {
  if (!points.any((p) => p.bought > 0)) {
    return const [];
  }
  var from = 0;
  if (startDay != null) {
    final startKey = dayKeyOf(startDay);
    from = points.indexWhere((p) => dayKeyOf(p.day) >= startKey);
    if (from < 0) {
      return const [];
    }
  }
  final base = startDay == null
      ? BenchPoint(day: points.first.day, value: 0, cost: 0, bought: 0)
      : points[from];
  return [
    for (final p in points.skip(from))
      ReturnPoint(
        p.day,
        capitalPercent(_windowAmount(base, p), base, p),
        amount: _windowAmount(base, p),
      ),
  ];
}

/// [amount] dalam persen terhadap modal rentang [start]..[end]: nilai awal
/// ditambah uang bersih yang masuk sesudahnya (penarikan tidak mengurangi).
/// `null` bila modalnya nol atau kurang.
double? capitalPercent(double amount, BenchPoint start, BenchPoint end) {
  final inflow = end.cost - start.cost;
  final capital = start.value + (inflow > 0 ? inflow : 0);
  return capital > 0 ? amount / capital * 100 : null;
}

/// Return harga pembanding (persen) pada tiap hari [days], relatif terhadap
/// penutupan pada atau sebelum hari pertama, seperti garis IHSG di Stockbit.
/// [fxCloses] untuk pembanding berdenominasi USD. Hari sebelum data tersedia
/// bernilai `null`; bila hari pertama belum punya data, dasarnya penutupan
/// pertama yang ada dan [IndexReturns.incomplete] `true`.
IndexReturns indexReturns(
  List<DateTime> days,
  List<DayPrice> closes, {
  List<DayPrice>? fxCloses,
}) {
  final prices = _sorted(closes);
  final fxs = _sorted(fxCloses);
  final needsFx = fxCloses != null;
  if (days.isEmpty || prices.isEmpty || (needsFx && fxs.isEmpty)) {
    return IndexReturns(List.filled(days.length, null), incomplete: true);
  }
  double? valueOn(DateTime day) {
    final key = dayKeyOf(day);
    final price = _lastOnOrBefore(prices, key);
    if (price == null) return null;
    if (!needsFx) return price;
    final fx = _lastOnOrBefore(fxs, key) ?? fxs.first.close;
    return price * fx;
  }

  var base = valueOn(days.first);
  final incomplete = base == null;
  base ??= prices.first.close * (needsFx ? fxs.first.close : 1);
  return IndexReturns([
    for (final day in days)
      switch (valueOn(day)) {
        final v? => (v / base - 1) * 100,
        null => null,
      },
  ], incomplete: incomplete);
}

/// Hasil [indexReturns].
class IndexReturns {
  const IndexReturns(this.percents, {required this.incomplete});
  final List<double?> percents;
  final bool incomplete;
}

double? _lastOnOrBefore(List<DayPrice> sorted, int key) {
  double? result;
  for (final p in sorted) {
    if (p.day > key) break;
    result = p.close;
  }
  return result;
}

/// Untung/rugi IDR dalam jendela: perubahan nilai dikurangi arus modal.
double _windowAmount(BenchPoint start, BenchPoint end) =>
    end.value - start.value - (end.cost - start.cost);

List<DayPrice> _sorted(List<DayPrice>? list) {
  if (list == null || list.isEmpty) {
    return const [];
  }
  return [...list]..sort((a, b) => a.day.compareTo(b.day));
}
