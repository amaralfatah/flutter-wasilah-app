import 'package:sararia_portfolio/features/portfolio/domain/models.dart';
import 'package:sararia_portfolio/features/portfolio/domain/replay.dart';

/// Satu hari pada simulasi: nilai, modal bersih, dan total modal beli
/// (semuanya IDR, aset non-kas saja).
///
/// `value` = nilai yang dipegang (portofolio: ditambah dividen kumulatif),
/// `cost` = modal beli dikurangi hasil jual kumulatif, `bought` = modal beli
/// kumulatif.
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

  /// Return sejak awal: (nilai + hasil jual - modal beli) / modal beli.
  /// `null` bila belum ada pembelian.
  double? get sinceStartPercent =>
      bought <= 0 ? null : (value - cost) / bought * 100;
}

/// Hasil simulasi satu pembanding.
class BenchmarkSim {
  const BenchmarkSim({required this.points, required this.incomplete});

  /// Satu titik per hari dari hari transaksi pertama sampai `to`.
  final List<BenchPoint> points;

  /// `true` bila ada pembelian/penjualan sebelum data pembanding dimulai
  /// (dipakai harga pertama yang ada).
  final bool incomplete;

  /// Return sejak awal di titik terakhir; `null` bila belum ada pembelian.
  double? get sinceInceptionPercent =>
      points.isEmpty ? null : points.last.sinceStartPercent;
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

bool _isTrade(Tx tx) => tx.type != TxType.dividend;

/// Menyimulasikan membeli [closes] (pembanding) setiap kali portofolio
/// membeli aset non-kas, dan menjualnya sebanding porsi modal yang terjual.
///
/// - Beli: unit = modal IDR transaksi ((jumlah + fee) x kurs transaksi) /
///   (harga pembanding x kurs hari itu).
/// - Jual: unit terjual = unit x (modal terjual / modal non-kas saat itu,
///   menurut replay), jadi unit tidak pernah negatif. Hasil jual bertambah.
/// - Harga/kurs = penutupan pada atau sebelum hari itu. Bila belum ada,
///   dipakai penutupan pertama dan hasilnya `incomplete`.
///
/// [fxCloses] `null` untuk pembanding berdenominasi IDR (kurs 1). Hasil
/// `null` bila [closes] kosong, kurs yang dibutuhkan kosong, atau tak ada
/// transaksi beli non-kas.
BenchmarkSim? simulateBenchmark({
  required List<Tx> txs,
  required Set<String> cashAssetIds,
  required List<DayPrice>? closes,
  required DateTime to,
  List<DayPrice>? fxCloses,
  Map<String, double> lotFactors = const {},
}) {
  final needsFx = fxCloses != null;
  final prices = _sorted(closes);
  final fxs = _sorted(fxCloses);
  if (prices.isEmpty || (needsFx && fxs.isEmpty)) {
    return null;
  }
  final trades = [
    for (final tx in txs)
      if (_isTrade(tx) && !cashAssetIds.contains(tx.assetId)) tx,
  ]..sort(compareTx);
  if (trades.isEmpty || trades.every((tx) => tx.type != TxType.buy)) {
    return null;
  }

  final ledgers = <String, Ledger>{};
  final costByAsset = <String, double>{};
  var totalCost = 0.0;
  var units = 0.0;
  var bought = 0.0;
  var proceeds = 0.0;
  var incomplete = false;
  var priceIdx = 0;
  var fxIdx = 0;
  var txIdx = 0;

  final first = trades.first.occurredAt;
  final start = DateTime(first.year, first.month, first.day);
  final end = DateTime(to.year, to.month, to.day);
  final points = <BenchPoint>[];

  for (
    var day = start;
    !day.isAfter(end);
    day = DateTime(day.year, day.month, day.day + 1)
  ) {
    final key = dayKeyOf(day);
    while (priceIdx < prices.length && prices[priceIdx].day <= key) {
      priceIdx++;
    }
    while (fxIdx < fxs.length && fxs[fxIdx].day <= key) {
      fxIdx++;
    }
    final hasPrice = priceIdx > 0;
    final price = prices[hasPrice ? priceIdx - 1 : 0].close;
    final double fx;
    if (!needsFx) {
      fx = 1;
    } else {
      fx = fxs[fxIdx > 0 ? fxIdx - 1 : 0].close;
    }
    final fxMissing = needsFx && fxIdx == 0;
    final unitPrice = price * fx;

    while (txIdx < trades.length && dayKeyOf(trades[txIdx].occurredAt) <= key) {
      final tx = trades[txIdx++];
      final ledger = ledgers.putIfAbsent(
        tx.assetId,
        () => Ledger(lotFactor: lotFactors[tx.assetId] ?? 1),
      )..apply(tx);
      final newCost = ledger.position.costBasisIdr;
      final oldCost = costByAsset[tx.assetId] ?? 0;
      final costBefore = totalCost;
      costByAsset[tx.assetId] = newCost;
      totalCost += newCost - oldCost;
      if (!hasPrice || fxMissing) {
        incomplete = true;
      }
      if (unitPrice <= 0) {
        continue;
      }
      if (tx.type == TxType.buy) {
        final costIdr = (tx.amount + tx.fee) * tx.fxRateToIdr;
        bought += costIdr;
        units += costIdr / unitPrice;
      } else {
        final soldCost = oldCost - newCost;
        if (soldCost <= 0 || costBefore <= 0) {
          continue;
        }
        final fraction = (soldCost / costBefore).clamp(0.0, 1.0);
        final sold = units * fraction;
        units -= sold;
        if (units < 0) {
          units = 0;
        }
        proceeds += sold * unitPrice;
      }
    }

    if (units > 0 && (!hasPrice || fxMissing)) {
      incomplete = true;
    }
    points.add(
      BenchPoint(
        day: day,
        value: units * unitPrice,
        cost: bought - proceeds,
        bought: bought,
      ),
    );
  }
  return BenchmarkSim(points: points, incomplete: incomplete);
}

/// Titik return portofolio sendiri dengan metode yang sama dengan
/// [simulateBenchmark]: nilai non-kas + dividen kumulatif, modal bersih, dan
/// modal beli kumulatif per hari dari [daily] (urut lama ke baru, nilai
/// seluruh portofolio termasuk kas).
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
    var cashQty = 0.0;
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
        cashQty += position.quantity;
      } else {
        dividends += position.dividendsIdr;
        net += position.totalBoughtIdr - position.totalSoldIdr;
        bought += position.totalBoughtIdr;
      }
    }
    result.add(
      BenchPoint(
        day: point.day,
        value: point.valueIdr - cashQty + dividends,
        cost: net,
        bought: bought,
      ),
    );
  }
  return result;
}

/// Deret return (persen) dari [points].
///
/// Tanpa [startDay], atau bila [startDay] tidak lebih baru dari titik
/// pertama: return sejak awal di tiap hari. Selain itu: return periode
/// (Modified Dietz, seperti `periodReturn`) dari titik pertama pada atau
/// setelah [startDay] sampai tiap hari berikutnya; titik awal bernilai 0.
List<ReturnPoint> returnSeries(List<BenchPoint> points, {DateTime? startDay}) {
  if (points.isEmpty) {
    return const [];
  }
  final startKey = startDay == null ? null : dayKeyOf(startDay);
  if (startKey == null || startKey <= dayKeyOf(points.first.day)) {
    return [
      for (final p in points)
        ReturnPoint(p.day, p.sinceStartPercent, amount: p.value - p.cost),
    ];
  }
  final from = points.indexWhere((p) => dayKeyOf(p.day) >= startKey);
  if (from < 0) {
    return const [];
  }
  final base = points[from];
  return [
    for (final p in points.skip(from))
      ReturnPoint(
        p.day,
        _windowPercent(base, p),
        amount: _windowAmount(base, p),
      ),
  ];
}

/// Sama dengan `periodReturn(...).percentage` (Modified Dietz); domain murni
/// tidak mengimpor lapisan data, jadi rumusnya diulang di sini.
double? _windowPercent(BenchPoint start, BenchPoint end) {
  final flow = end.cost - start.cost;
  final amount = _windowAmount(start, end);
  final base = start.value + 0.5 * flow;
  return base <= 0 ? null : amount / base * 100;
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
