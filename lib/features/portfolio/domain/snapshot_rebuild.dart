import 'package:sararia_portfolio/features/portfolio/domain/models.dart';

/// Satu catatan bulanan lama (`asset_snapshots`), dalam rupiah.
class SnapshotPoint {
  const SnapshotPoint({
    required this.at,
    required this.valueIdr,
    this.costIdr,
    this.fxRate,
  });

  final DateTime at;
  final double valueIdr;

  /// Total modal per tanggal itu; `null` bila dulu tidak diisi.
  final double? costIdr;

  /// Kurs yang dulu dipakai (1 mata uang asing = [fxRate] rupiah).
  final double? fxRate;
}

/// Cara aset dinilai, menentukan cara riwayatnya dibangun.
enum RebuildKind {
  /// Kas: setoran dan tarikan, tanpa harga.
  cash,

  /// Harga dari pasar (saham, kripto, ETF bersimbol).
  market,

  /// Harga dicatat sendiri (reksa dana, emas, lainnya).
  manual,
}

/// Alasan riwayat satu aset tidak bisa dibangun otomatis.
enum RebuildProblem {
  /// Catatan bulanan tidak pernah berisi modal, atau modal akhirnya nol.
  missingCost,

  /// Harga penutupan atau kurs pada tanggal catatan tidak tersedia.
  missingPrices,

  /// Hasil hitungan tidak cocok dengan jumlah yang dipegang.
  inconsistent,

  /// Aset harga manual dalam mata uang asing; belum didukung.
  unsupportedCurrency,
}

/// Rencana pengganti transaksi "Saldo awal" satu aset.
class RebuildPlan {
  const RebuildPlan._({
    this.txs = const [],
    this.manualPrices = const [],
    this.becomesFund = false,
    this.problem,
  });

  const RebuildPlan.failed(RebuildProblem problem) : this._(problem: problem);

  /// Transaksi pengganti, urut waktu.
  final List<Tx> txs;

  /// Harga manual per catatan bulanan (aset [RebuildKind.manual]), IDR.
  final List<ManualPrice> manualPrices;

  /// Kas yang nilainya tumbuh (mis. RDPU): lebih tepat dicatat sebagai
  /// reksa dana supaya imbal hasilnya terhitung.
  final bool becomesFund;
  final RebuildProblem? problem;

  bool get isOk => problem == null;
}

/// Selisih di bawah ini (rupiah) dianggap tidak ada aliran dana.
const _flowDust = 1.0;

/// NAV awal satuan buatan untuk aset tanpa jumlah unit nyata.
const _startNav = 1000.0;

/// Membangun ulang transaksi satu aset dari catatan bulanan lama.
///
/// [opening] adalah transaksi "Saldo awal" hasil migrasi: jumlah dan
/// modalnya adalah posisi saat migrasi, dan `createdAt`-nya waktu migrasi.
/// Kenaikan modal antarbulan menjadi beli, penurunan menjadi jual (porsi
/// modal rata-rata). [finalValueIdr] adalah nilai aset saat migrasi, untuk
/// harga manual terakhir.
///
/// Aset pasar butuh [closeAt] (harga penutupan per lembar/unit dalam mata
/// uang [opening]) dan, bila bukan rupiah, [fxAt] (rupiah per unit mata uang
/// itu) pada tanggal catatan.
RebuildPlan rebuildFromSnapshots({
  required Tx opening,
  required RebuildKind kind,
  required List<SnapshotPoint> snapshots,
  double lotFactor = 1,
  double? finalValueIdr,
  double? Function(DateTime day)? closeAt,
  double? Function(DateTime day)? fxAt,
}) {
  final finalCostIdr = (opening.amount + opening.fee) * opening.fxRateToIdr;
  final points = _withCarriedCost(snapshots);
  if (finalCostIdr <= 0 || points.isEmpty) {
    // Tanpa modal, riwayat disusun dari nilai tiap catatan saja.
    if (kind == RebuildKind.cash && snapshots.isNotEmpty) {
      return _cash(opening, _valuesOnly(snapshots));
    }
    if (kind == RebuildKind.market &&
        finalCostIdr <= 0 &&
        snapshots.isNotEmpty) {
      return _marketFromValues(
        opening,
        snapshots,
        lotFactor: lotFactor,
        closeAt: closeAt,
        fxAt: fxAt,
      );
    }
  }
  if (finalCostIdr <= 0) {
    return const RebuildPlan.failed(RebuildProblem.missingCost);
  }
  if (points.isEmpty) {
    // Catatan lama tanpa modal: tak ada yang bisa disusun, "Saldo awal"
    // dibiarkan.
    return const RebuildPlan._();
  }
  final end = opening.createdAt.isAfter(points.last.at)
      ? opening.createdAt
      : points.last.at;
  final finalPoint = (
    at: end,
    cost: finalCostIdr,
    value: finalValueIdr ?? points.last.value,
    fx: points.last.fx,
  );

  switch (kind) {
    case RebuildKind.cash:
      // Dana yang tumbuh (mis. RDPU) nilainya tidak pernah jauh di bawah
      // modal. Kas biasa yang saldonya turun sementara modal lama tak
      // diperbarui (mis. kas toko) tetap kas, bukan dana yang rugi.
      final all = [...points, finalPoint];
      final grows =
          all.any((p) => p.value - p.cost > _flowDust) &&
          all.every((p) => p.value >= p.cost * 0.99);
      if (grows) {
        return _manual(opening, points, finalPoint, becomesFund: true);
      }
      return _cash(opening, points);
    case RebuildKind.manual:
      if (opening.priceCurrency != 'IDR') {
        return const RebuildPlan.failed(RebuildProblem.unsupportedCurrency);
      }
      return _manual(opening, points, finalPoint, becomesFund: false);
    case RebuildKind.market:
      return _market(
        opening,
        [...points, finalPoint],
        lotFactor: lotFactor,
        closeAt: closeAt,
        fxAt: fxAt,
      );
  }
}

typedef _Point = ({DateTime at, double cost, double value, double? fx});

/// Catatan urut waktu dengan modal kosong diisi modal sebelumnya; catatan
/// sebelum modal pertama dibuang.
List<_Point> _withCarriedCost(List<SnapshotPoint> snapshots) {
  final sorted = [...snapshots]..sort((a, b) => a.at.compareTo(b.at));
  final result = <_Point>[];
  double? cost;
  for (final s in sorted) {
    // Modal 0 di catatan lama berarti dulu tidak diisi.
    final recorded = s.costIdr;
    cost = recorded != null && recorded > 0 ? recorded : cost;
    if (cost == null) {
      continue;
    }
    result.add((at: s.at, cost: cost, value: s.valueIdr, fx: s.fxRate));
  }
  return result;
}

/// Catatan urut waktu dengan modal disamakan dengan nilai (untuk kas).
List<_Point> _valuesOnly(List<SnapshotPoint> snapshots) => [
  for (final s in [...snapshots]..sort((a, b) => a.at.compareTo(b.at)))
    (at: s.at, cost: s.valueIdr, value: s.valueIdr, fx: s.fxRate),
];

/// Harga pasar tanpa modal: jumlah tiap catatan = nilai ÷ harga penutupan
/// hari itu; perubahan jumlah menjadi beli/jual pada harga penutupan.
/// Jumlah akhir dicocokkan ke [opening].
RebuildPlan _marketFromValues(
  Tx opening,
  List<SnapshotPoint> snapshots, {
  required double lotFactor,
  required double? Function(DateTime day)? closeAt,
  required double? Function(DateTime day)? fxAt,
}) {
  final currency = opening.priceCurrency;
  final isLot = lotFactor != 1;
  final sorted = [...snapshots]..sort((a, b) => a.at.compareTo(b.at));
  final end = opening.createdAt.isAfter(sorted.last.at)
      ? opening.createdAt
      : sorted.last.at;
  final txs = <Tx>[];
  var qty = 0.0;

  /// Catat perubahan jumlah ke [held]. Selisih kecil pada aset pecahan
  /// hanya beda harga, bukan transaksi, kecuali [exact] (jumlah akhir).
  void trade(
    DateTime at,
    double held,
    double close,
    double fx, {
    bool exact = false,
  }) {
    final diff = held - qty;
    final noise = exact ? 1e-9 : (isLot ? 0.5 : qty * 0.02);
    if (diff.abs() <= noise) {
      return;
    }
    txs.add(
      _tx(
        opening,
        txs.length,
        diff > 0 ? TxType.buy : TxType.sell,
        at,
        quantity: diff.abs(),
        price: close,
        lot: lotFactor,
        currency: currency,
        fx: fx,
      ),
    );
    qty = held;
  }

  var close = 0.0;
  var fx = 1.0;
  for (final s in sorted) {
    final c = closeAt?.call(s.at);
    final f = currency == 'IDR' ? 1.0 : (fxAt?.call(s.at) ?? s.fxRate);
    if (c == null || c <= 0 || f == null || f <= 0) {
      return const RebuildPlan.failed(RebuildProblem.missingPrices);
    }
    close = c;
    fx = f;
    final held = s.valueIdr / (close * fx * lotFactor);
    trade(s.at, isLot ? held.roundToDouble() : held, close, fx);
  }
  // Jumlah akhir mengikuti yang dipegang saat migrasi; harga terakhir
  // yang diketahui dipakai bila penutupan hari itu belum ada.
  final endClose = closeAt?.call(end);
  final endFx = currency == 'IDR' ? 1.0 : fxAt?.call(end);
  trade(
    end,
    opening.quantity,
    endClose != null && endClose > 0 ? endClose : close,
    endFx != null && endFx > 0 ? endFx : fx,
    exact: true,
  );
  if (txs.isEmpty) {
    return const RebuildPlan.failed(RebuildProblem.inconsistent);
  }
  return RebuildPlan._(txs: txs);
}

Tx _tx(
  Tx opening,
  int index,
  TxType type,
  DateTime at, {
  required double quantity,
  required double price,
  required double lot,
  String currency = 'IDR',
  double fx = 1,
}) => Tx(
  id: '${opening.id}_$index',
  assetId: opening.assetId,
  type: type,
  quantity: quantity,
  pricePerUnit: price,
  priceCurrency: currency,
  fxRateToIdr: fx,
  amount: quantity * lot * price,
  occurredAt: at,
  createdAt: opening.createdAt,
  note: 'Dari catatan bulanan',
);

/// Kas: setoran dan tarikan sebesar perubahan saldo; saldo akhir mengikuti
/// [opening].
RebuildPlan _cash(Tx opening, List<_Point> points) {
  final txs = <Tx>[];
  var balance = 0.0;
  void move(DateTime at, double target) {
    final flow = target - balance;
    if (flow.abs() <= _flowDust) {
      return;
    }
    txs.add(
      _tx(
        opening,
        txs.length,
        flow > 0 ? TxType.buy : TxType.sell,
        at,
        quantity: flow.abs(),
        price: 1,
        lot: 1,
      ),
    );
    balance = target;
  }

  for (final p in points) {
    move(p.at, p.value);
  }
  final end = opening.createdAt.isAfter(points.last.at)
      ? opening.createdAt
      : points.last.at;
  move(end, opening.quantity);
  return RebuildPlan._(txs: txs);
}

/// Harga manual: unit buatan dengan NAV. Aliran dana dibeli/dijual pada NAV
/// bulan sebelumnya; nilai tiap catatan menjadi harga manual.
RebuildPlan _manual(
  Tx opening,
  List<_Point> points,
  _Point finalPoint, {
  required bool becomesFund,
}) {
  final steps = <({TxType type, DateTime at, double units, double nav})>[];
  final navs = <({DateTime at, double nav})>[];
  var units = 0.0;
  var cost = 0.0;
  var nav = _startNav;

  for (final p in [...points, finalPoint]) {
    final flow = p.cost - cost;
    if (flow > _flowDust) {
      final bought = flow / nav;
      steps.add((type: TxType.buy, at: p.at, units: bought, nav: nav));
      units += bought;
    } else if (flow < -_flowDust && units > 0 && cost > 0) {
      final sold = units * (-flow / cost);
      steps.add((type: TxType.sell, at: p.at, units: sold, nav: nav));
      units -= sold;
    }
    cost = p.cost;
    if (units > 0) {
      nav = p.value / units;
      navs.add((at: p.at, nav: nav));
    }
  }
  if (units <= 0 || steps.isEmpty) {
    return const RebuildPlan.failed(RebuildProblem.inconsistent);
  }

  // Aset yang dulu punya jumlah unit nyata (gram emas, unit reksa dana)
  // tetap berakhir di jumlah itu; harga menyesuaikan.
  final realUnits = !becomesFund && opening.quantity != 1;
  final scale = realUnits ? opening.quantity / units : 1.0;

  final txs = [
    for (final (i, s) in steps.indexed)
      _tx(
        opening,
        i,
        s.type,
        s.at,
        quantity: s.units * scale,
        price: s.nav / scale,
        lot: 1,
      ),
  ];
  final prices = [
    for (final n in navs) ManualPrice(n.at, n.nav / scale, 'IDR'),
  ];
  return RebuildPlan._(
    txs: txs,
    manualPrices: prices,
    becomesFund: becomesFund,
  );
}

/// Harga pasar: jumlah dibeli = aliran dana ÷ harga penutupan; harga beli
/// disesuaikan supaya modal persis. Jumlah akhir dicocokkan ke [opening].
RebuildPlan _market(
  Tx opening,
  List<_Point> points, {
  required double lotFactor,
  required double? Function(DateTime day)? closeAt,
  required double? Function(DateTime day)? fxAt,
}) {
  final currency = opening.priceCurrency;
  final isLot = lotFactor != 1;
  final steps =
      <({TxType type, DateTime at, double qty, double priceIdr, double fx})>[];
  var qty = 0.0;
  var cost = 0.0;

  for (final p in points) {
    final flow = p.cost - cost;
    if (flow.abs() <= _flowDust) {
      cost = p.cost;
      continue;
    }
    final close = closeAt?.call(p.at);
    final fx = currency == 'IDR' ? 1.0 : (fxAt?.call(p.at) ?? p.fx);
    if (close == null || close <= 0 || fx == null || fx <= 0) {
      return const RebuildPlan.failed(RebuildProblem.missingPrices);
    }
    final closeIdr = close * fx;
    if (flow > 0) {
      var bought = flow / (closeIdr * lotFactor);
      if (isLot) {
        bought = bought.roundToDouble().clamp(1, double.infinity);
      }
      steps.add((
        type: TxType.buy,
        at: p.at,
        qty: bought,
        priceIdr: flow / (bought * lotFactor),
        fx: fx,
      ));
      qty += bought;
    } else if (qty > 0 && cost > 0) {
      var sold = qty * (-flow / cost);
      if (isLot) {
        sold = sold.roundToDouble().clamp(0, qty);
      }
      if (sold > 0) {
        steps.add((
          type: TxType.sell,
          at: p.at,
          qty: sold,
          priceIdr: closeIdr,
          fx: fx,
        ));
        qty -= sold;
      }
    }
    cost = p.cost;
  }

  final target = opening.quantity;
  if (steps.isEmpty || qty <= 0 || target <= 0) {
    return const RebuildPlan.failed(RebuildProblem.inconsistent);
  }

  // Cocokkan jumlah akhir ke yang dipegang saat migrasi.
  var adjusted = steps;
  if ((qty - target).abs() > 1e-9) {
    if (isLot) {
      // Selisih lot ditimpakan ke pembelian terbesar; modalnya tetap.
      final diff = target - qty;
      var largest = -1;
      for (final (i, s) in steps.indexed) {
        if (s.type == TxType.buy &&
            (largest < 0 || s.qty > steps[largest].qty)) {
          largest = i;
        }
      }
      if (largest < 0 || steps[largest].qty + diff <= 0) {
        return const RebuildPlan.failed(RebuildProblem.inconsistent);
      }
      final s = steps[largest];
      final newQty = s.qty + diff;
      adjusted = [...steps]
        ..[largest] = (
          type: s.type,
          at: s.at,
          qty: newQty,
          priceIdr: s.priceIdr * s.qty / newQty,
          fx: s.fx,
        );
    } else {
      final k = target / qty;
      adjusted = [
        for (final s in steps)
          (
            type: s.type,
            at: s.at,
            qty: s.qty * k,
            priceIdr: s.priceIdr / k,
            fx: s.fx,
          ),
      ];
    }
  }

  final txs = [
    for (final (i, s) in adjusted.indexed)
      _tx(
        opening,
        i,
        s.type,
        s.at,
        quantity: s.qty,
        price: s.priceIdr / s.fx,
        lot: lotFactor,
        currency: currency,
        fx: s.fx,
      ),
  ];
  return RebuildPlan._(txs: txs);
}
