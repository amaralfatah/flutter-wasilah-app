import 'package:sararia_portfolio/features/portfolio/domain/models.dart';
import 'package:sararia_portfolio/features/portfolio/domain/replay.dart';

class _AssetCursor {
  _AssetCursor({
    required this.txs,
    required this.ledger,
    required this.lot,
    required this.market,
    required this.manual,
    required this.fx,
    required this.hasSymbol,
    required this.hasFxSymbol,
    required this.isCash,
  });

  final List<Tx> txs;
  final Ledger ledger;
  final double lot;
  final List<DayPrice> market;
  final List<ManualPrice> manual;
  final List<DayPrice> fx;
  final bool hasSymbol;
  final bool hasFxSymbol;
  final bool isCash;

  int txIdx = 0;
  int marketIdx = 0;
  int manualIdx = 0;
  int fxIdx = 0;
  Tx? lastPriced;
}

/// Nilai portofolio (IDR) per hari kalender dari [from] sampai [to],
/// keduanya termasuk.
///
/// Jumlah = posisi di akhir hari itu. Harga: close pasar <= hari, lalu
/// yang lebih baru antara harga manual terakhir <= hari dan harga beli/jual
/// terakhir <= hari (harga manual menang bila waktunya sama).
/// Kurs: close fx <= hari, lalu kurs transaksi terakhir (1 untuk IDR).
/// `incomplete` bila ada aset yang dipegang dinilai dengan cadangan.
List<DailyPoint> dailyValueSeries({
  required Map<String, List<Tx>> txByAsset,
  required Map<String, double> lotFactors,
  required Map<String, String?> symbolByAsset,
  required Map<String, List<DayPrice>> marketCloses,
  required Map<String, List<ManualPrice>> manualPrices,
  required Map<String, String?> fxSymbolByAsset,
  required Map<String, List<DayPrice>> fxCloses,
  required Set<String> cashAssetIds,
  required DateTime from,
  required DateTime to,
}) {
  final cursors = <_AssetCursor>[];
  for (final entry in txByAsset.entries) {
    if (entry.value.isEmpty) {
      continue;
    }
    final id = entry.key;
    final isCash = cashAssetIds.contains(id);
    final lot = lotFactors[id] ?? 1;
    final symbol = symbolByAsset[id];
    final fxSymbol = fxSymbolByAsset[id];
    cursors.add(
      _AssetCursor(
        txs: [...entry.value]..sort(compareTx),
        ledger: Ledger(lotFactor: lot, isCash: isCash),
        lot: lot,
        market: _sortedCloses(symbol == null ? null : marketCloses[symbol]),
        manual: [...?manualPrices[id]]
          ..sort((a, b) => a.recordedAt.compareTo(b.recordedAt)),
        fx: _sortedCloses(fxSymbol == null ? null : fxCloses[fxSymbol]),
        hasSymbol: symbol != null,
        hasFxSymbol: fxSymbol != null,
        isCash: isCash,
      ),
    );
  }

  final start = DateTime(from.year, from.month, from.day);
  final end = DateTime(to.year, to.month, to.day);
  final points = <DailyPoint>[];
  for (
    var day = start;
    !day.isAfter(end);
    day = DateTime(day.year, day.month, day.day + 1)
  ) {
    final key = dayKeyOf(day);
    var total = 0.0;
    var incomplete = false;
    for (final c in cursors) {
      while (c.txIdx < c.txs.length &&
          dayKeyOf(c.txs[c.txIdx].occurredAt) <= key) {
        final tx = c.txs[c.txIdx++];
        c.ledger.apply(tx);
        if (tx.type != TxType.dividend) {
          c.lastPriced = tx;
        }
      }
      final qty = c.ledger.position.quantity;
      if (qty <= 0) {
        continue;
      }
      if (c.isCash) {
        total += qty;
        continue;
      }
      while (c.marketIdx < c.market.length &&
          c.market[c.marketIdx].day <= key) {
        c.marketIdx++;
      }
      while (c.manualIdx < c.manual.length &&
          dayKeyOf(c.manual[c.manualIdx].recordedAt) <= key) {
        c.manualIdx++;
      }
      while (c.fxIdx < c.fx.length && c.fx[c.fxIdx].day <= key) {
        c.fxIdx++;
      }

      final last = c.lastPriced;
      double price;
      double? priceFx; // kurs bila harga sudah dalam IDR atau dari transaksi
      if (c.marketIdx > 0) {
        price = c.market[c.marketIdx - 1].close;
      } else if (c.manualIdx > 0 &&
          (last == null ||
              !c.manual[c.manualIdx - 1].recordedAt.isBefore(
                last.occurredAt,
              ))) {
        // Harga manual dipakai hanya bila lebih baru dari beli/jual terakhir.
        final m = c.manual[c.manualIdx - 1];
        price = m.price;
        if (m.currency.trim().toUpperCase() == 'IDR') {
          priceFx = 1;
        }
        if (c.hasSymbol) {
          incomplete = true;
        }
      } else {
        // Harga transaksi dalam mata uang transaksinya, jadi kursnya ikut.
        price = last?.pricePerUnit ?? 0;
        priceFx = last?.fxRateToIdr;
        incomplete = true;
      }

      double fx;
      if (priceFx != null) {
        fx = priceFx;
      } else if (c.fxIdx > 0) {
        fx = c.fx[c.fxIdx - 1].close;
      } else {
        fx = last?.fxRateToIdr ?? 1;
        if (c.hasFxSymbol) {
          incomplete = true;
        }
      }
      total += qty * c.lot * price * fx;
    }
    points.add(DailyPoint(day, total, incomplete));
  }
  return points;
}

List<DayPrice> _sortedCloses(List<DayPrice>? list) {
  if (list == null || list.isEmpty) {
    return const [];
  }
  for (var i = 1; i < list.length; i++) {
    if (list[i - 1].day > list[i].day) {
      return [...list]..sort((a, b) => a.day.compareTo(b.day));
    }
  }
  return list;
}
