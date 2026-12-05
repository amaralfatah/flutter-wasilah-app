import 'package:sararia_portfolio/features/portfolio/domain/models.dart';

/// Selisih sekecil ini dianggap nol.
const positionDust = 1e-9;

/// Urutan kanonik: waktu, beli < dividen < jual, dibuat, id.
int compareTx(Tx a, Tx b) {
  var c = a.occurredAt.compareTo(b.occurredAt);
  if (c != 0) {
    return c;
  }
  c = a.type.order.compareTo(b.type.order);
  if (c != 0) {
    return c;
  }
  c = a.createdAt.compareTo(b.createdAt);
  if (c != 0) {
    return c;
  }
  return a.id.compareTo(b.id);
}

/// Pembukuan rata-rata bertahap; dipakai replay dan seri harian.
class Ledger {
  Ledger({this.lotFactor = 1, this.isCash = false, this.preferredCurrency});

  final double lotFactor;
  final bool isCash;

  /// Mata uang harga pasar aset (mis. USD untuk BTC). Harga rata-rata
  /// dinyatakan dalam ini bila kursnya diketahui dari transaksi; bila tidak,
  /// dalam mata uang beli/jual terakhir.
  final String? preferredCurrency;

  double quantity = 0;

  /// Modal tersisa per mata uang transaksi, dalam mata uang itu dan dalam IDR.
  /// Dipisah supaya transaksi IDR dan USD pada aset yang sama tidak
  /// dijumlahkan mentah.
  final Map<String, double> _costNative = {};
  final Map<String, double> _costIdrBy = {};

  /// Kurs terakhir tiap mata uang transaksi beli/jual.
  final Map<String, double> _fxBy = {};

  /// Mata uang beli/jual terakhir; harga rata-rata dinyatakan dalam ini.
  String? _priceCurrency;
  double _costIdr = 0;
  double _realized = 0;
  double _dividends = 0;
  double _bought = 0;
  double _sold = 0;
  DateTime? _firstBuy;
  double? _lastFx;
  double? _lastPrice;
  final List<TxIssue> _issues = [];

  void apply(Tx tx) {
    switch (tx.type) {
      case TxType.buy:
        _buy(tx);
      case TxType.sell:
        _sell(tx);
      case TxType.dividend:
        if (!isCash) {
          _dividends += (tx.amount - tx.fee) * tx.fxRateToIdr;
        }
    }
  }

  void _buy(Tx tx) {
    if (isCash) {
      quantity += tx.quantity;
      _costIdr = quantity;
      return;
    }
    final costNative = tx.amount + tx.fee;
    final costIdr = costNative * tx.fxRateToIdr;
    final currency = tx.priceCurrency;
    quantity += tx.quantity;
    _costNative[currency] = (_costNative[currency] ?? 0) + costNative;
    _costIdrBy[currency] = (_costIdrBy[currency] ?? 0) + costIdr;
    _costIdr += costIdr;
    _trackCurrency(tx);
    _bought += costIdr;
    _firstBuy ??= tx.occurredAt;
    _lastPrice = tx.pricePerUnit;
  }

  void _sell(Tx tx) {
    final requested = tx.quantity;
    var sold = requested;
    if (requested > quantity + positionDust) {
      _issues.add(
        TxIssue(
          txId: tx.id,
          kind: TxIssueKind.oversold,
          requested: requested,
          available: quantity,
        ),
      );
      sold = quantity;
    }
    if (sold <= 0) {
      return;
    }
    if (isCash) {
      quantity -= sold;
      if (quantity <= positionDust) {
        quantity = 0;
      }
      _costIdr = quantity;
      return;
    }
    final fraction = requested > 0 ? sold / requested : 0;
    final proceeds = (tx.amount - tx.fee) * tx.fxRateToIdr * fraction;
    final share = sold / quantity;
    final soldCost = _costIdr * share;
    _realized += proceeds - soldCost;
    _sold += proceeds;
    _lastPrice = tx.pricePerUnit;
    _trackCurrency(tx);
    quantity -= sold;
    if (quantity <= positionDust) {
      quantity = 0;
      _costIdr = 0;
      _costNative.clear();
      _costIdrBy.clear();
    } else {
      _costIdr -= soldCost;
      _costNative.updateAll((_, v) => v - v * share);
      _costIdrBy.updateAll((_, v) => v - v * share);
    }
  }

  void _trackCurrency(Tx tx) {
    // Kurs ikut harga beli/jual terakhir; dividen (bisa dalam rupiah) tidak
    // boleh menimpanya.
    _lastFx = tx.fxRateToIdr;
    _priceCurrency = tx.priceCurrency;
    _fxBy[tx.priceCurrency] = tx.fxRateToIdr;
  }

  /// Modal tersisa dalam [currency]. Bagian yang dibeli dengan mata uang lain
  /// dikonversi dari nilai IDR-nya dengan kurs terakhir [currency].
  double _costIn(String currency) {
    final fx = currency == 'IDR' ? 1.0 : (_fxBy[currency] ?? 0);
    final own = _costNative[currency] ?? 0;
    final otherIdr = _costIdr - (_costIdrBy[currency] ?? 0);
    if (otherIdr.abs() <= positionDust || fx <= 0) {
      return own;
    }
    return own + otherIdr / fx;
  }

  String get _avgCurrency {
    final preferred = preferredCurrency?.trim().toUpperCase();
    if (preferred != null &&
        preferred.isNotEmpty &&
        (preferred == 'IDR' || _fxBy.containsKey(preferred))) {
      return preferred;
    }
    return _priceCurrency ?? 'IDR';
  }

  Position get position {
    final qty = quantity <= positionDust ? 0.0 : quantity;
    final currency = isCash ? 'IDR' : _avgCurrency;
    return Position(
      quantity: qty,
      avgPrice: isCash
          ? (qty > 0 ? 1 : 0)
          : (qty > 0 ? _costIn(currency) / (qty * lotFactor) : 0),
      priceCurrency: currency,
      costBasisIdr: qty > 0 ? _costIdr : 0,
      realizedIdr: _realized,
      dividendsIdr: _dividends,
      totalBoughtIdr: _bought,
      totalSoldIdr: _sold,
      firstBuyAt: _firstBuy,
      lastFxRate: _lastFx,
      lastTxPrice: isCash ? 1 : _lastPrice,
      issues: List.unmodifiable(_issues),
    );
  }
}

/// Menghitung ulang posisi dari semua transaksi satu aset, dengan metode
/// modal rata-rata.
///
/// Jual yang melebihi jumlah dipegang dipotong sebesar yang dipegang dan
/// dicatat di `issues`. Kas ([isCash]): harga tetap 1, tanpa untung/rugi,
/// dividen diabaikan.
///
/// [preferredCurrency]: lihat [Ledger.preferredCurrency].
Position replay(
  List<Tx> txs, {
  double lotFactor = 1,
  bool isCash = false,
  String? preferredCurrency,
}) {
  final ledger = Ledger(
    lotFactor: lotFactor,
    isCash: isCash,
    preferredCurrency: preferredCurrency,
  );
  ([...txs]..sort(compareTx)).forEach(ledger.apply);
  return ledger.position;
}

/// Masalah pada linimasa [txs]; kosong bila semuanya sah.
List<TxIssue> validateTimeline(
  List<Tx> txs, {
  double lotFactor = 1,
  bool isCash = false,
}) => replay(txs, lotFactor: lotFactor, isCash: isCash).issues;
