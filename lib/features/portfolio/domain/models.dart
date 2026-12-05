// Semua field kelas di sini final, jadi == dan hashCode aman. Lib ini sengaja
// bebas dependensi, tanpa @immutable dari meta.
// ignore_for_file: avoid_equals_and_hash_code_on_mutable_classes
// ignore_for_file: avoid_positional_boolean_parameters

/// Jenis transaksi. `dividend` mencakup dividen, bunga, dan kupon.
enum TxType {
  buy,
  sell,
  dividend;

  /// Nilai yang disimpan di database.
  String get dbValue => name;

  static TxType fromDb(String value) => TxType.values.firstWhere(
    (t) => t.name == value,
    orElse: () =>
        throw ArgumentError.value(value, 'value', 'TxType tak dikenal'),
  );

  /// Urutan pada timestamp yang sama: beli, dividen, lalu jual.
  int get order => index;
}

/// Satu transaksi. Tidak berubah setelah dibuat.
class Tx {
  const Tx({
    required this.id,
    required this.assetId,
    required this.type,
    required this.quantity,
    required this.pricePerUnit,
    required this.amount,
    required this.occurredAt,
    required this.createdAt,
    this.priceCurrency = 'IDR',
    this.fxRateToIdr = 1,
    this.fee = 0,
    this.note,
    this.fundsTxId,
  });

  final String id;
  final String assetId;
  final TxType type;

  /// Dalam satuan aset (lot untuk saham IDX). 0 untuk dividen.
  final double quantity;

  /// Per lembar/unit, dalam [priceCurrency]. 0 untuk dividen.
  final double pricePerUnit;
  final String priceCurrency;
  final double fxRateToIdr;

  /// Biaya (beli/jual) atau pajak (dividen), dalam [priceCurrency].
  final double fee;

  /// Nilai kotor dalam [priceCurrency]: jumlah × faktor lot × harga.
  final double amount;
  final DateTime occurredAt;
  final String? note;
  final DateTime createdAt;

  /// Untuk tarik/setor kas yang dibuat otomatis dari beli/jual "Bayar dari
  /// kas": id transaksi beli/jual itu. `null` untuk transaksi biasa.
  final String? fundsTxId;

  @override
  bool operator ==(Object other) =>
      other is Tx &&
      other.fundsTxId == fundsTxId &&
      other.id == id &&
      other.assetId == assetId &&
      other.type == type &&
      other.quantity == quantity &&
      other.pricePerUnit == pricePerUnit &&
      other.priceCurrency == priceCurrency &&
      other.fxRateToIdr == fxRateToIdr &&
      other.fee == fee &&
      other.amount == amount &&
      other.occurredAt == occurredAt &&
      other.note == note &&
      other.createdAt == createdAt;

  @override
  int get hashCode => Object.hash(
    id,
    assetId,
    type,
    quantity,
    pricePerUnit,
    priceCurrency,
    fxRateToIdr,
    fee,
    amount,
    occurredAt,
    note,
    createdAt,
    fundsTxId,
  );

  @override
  String toString() => 'Tx($id, $assetId, ${type.name}, qty $quantity)';
}

enum TxIssueKind {
  /// Jual (atau tarik kas) melebihi yang dipegang pada saat itu.
  oversold,
}

/// Masalah pada linimasa transaksi. Tanpa teks UI; tampilan menyusun
/// kalimatnya sendiri.
class TxIssue {
  const TxIssue({
    required this.txId,
    required this.kind,
    required this.requested,
    required this.available,
  });

  final String txId;
  final TxIssueKind kind;

  /// Jumlah yang diminta transaksi.
  final double requested;

  /// Jumlah yang tersedia saat transaksi terjadi.
  final double available;

  @override
  bool operator ==(Object other) =>
      other is TxIssue &&
      other.txId == txId &&
      other.kind == kind &&
      other.requested == requested &&
      other.available == available;

  @override
  int get hashCode => Object.hash(txId, kind, requested, available);

  @override
  String toString() => 'TxIssue($txId, ${kind.name}, $requested/$available)';
}

/// Hasil menghitung ulang semua transaksi satu aset.
class Position {
  const Position({
    required this.quantity,
    required this.avgPrice,
    required this.costBasisIdr,
    required this.realizedIdr,
    required this.dividendsIdr,
    required this.totalBoughtIdr,
    required this.totalSoldIdr,
    required this.firstBuyAt,
    required this.lastFxRate,
    required this.lastTxPrice,
    required this.issues,
    this.priceCurrency = 'IDR',
  });

  static const empty = Position(
    quantity: 0,
    avgPrice: 0,
    costBasisIdr: 0,
    realizedIdr: 0,
    dividendsIdr: 0,
    totalBoughtIdr: 0,
    totalSoldIdr: 0,
    firstBuyAt: null,
    lastFxRate: null,
    lastTxPrice: null,
    issues: [],
  );

  /// Jumlah dipegang, dalam satuan aset (lot untuk saham IDX).
  final double quantity;

  /// Harga rata-rata per lembar/unit dalam [priceCurrency]. 0 bila habis.
  final double avgPrice;

  /// Mata uang [avgPrice]: mata uang harga pasar bila diketahui, selain itu
  /// mata uang beli/jual terakhir; IDR untuk kas atau tanpa transaksi.
  final String priceCurrency;

  /// Modal tersisa dalam IDR (kurs saat transaksi).
  final double costBasisIdr;
  final double realizedIdr;
  final double dividendsIdr;

  /// Total modal semua pembelian (termasuk fee), IDR. 0 untuk kas.
  final double totalBoughtIdr;

  /// Total hasil semua penjualan (setelah fee), IDR.
  final double totalSoldIdr;
  final DateTime? firstBuyAt;

  /// Kurs beli/jual terakhir (urutan replay), pasangan [lastTxPrice].
  final double? lastFxRate;

  /// Harga per unit pada beli/jual terakhir.
  final double? lastTxPrice;
  final List<TxIssue> issues;

  bool get isEmpty => quantity == 0;
}

/// Untung belum terealisasi: nilai pasar dikurangi modal tersisa.
double unrealizedIdr(Position p, double marketValueIdr) =>
    marketValueIdr - p.costBasisIdr;

/// Terealisasi + belum terealisasi + dividen.
double totalPnlIdr(Position p, double marketValueIdr) =>
    p.realizedIdr + unrealizedIdr(p, marketValueIdr) + p.dividendsIdr;

/// Total untung/rugi ÷ total modal beli; `null` bila belum pernah beli.
double? totalPnlPercent(Position p, double marketValueIdr) =>
    p.totalBoughtIdr == 0
    ? null
    : totalPnlIdr(p, marketValueIdr) / p.totalBoughtIdr * 100;

/// Selisih dua nilai; persen `null` bila nilai awal bukan positif.
({double amount, double? percent}) changeBetween(double from, double to) {
  final amount = to - from;
  return (amount: amount, percent: from > 0 ? amount / from * 100 : null);
}

/// Harga penutupan harian. [day] berformat yyyymmdd.
class DayPrice {
  const DayPrice(this.day, this.close);
  final int day;
  final double close;
}

/// Harga penutupan terakhir pada atau sebelum hari itu, paling lama sepekan
/// ke belakang (akhir pekan dan libur bursa).
double? closeOn(List<DayPrice> closes, DateTime day) {
  final key = dayKeyOf(day);
  final floor = dayKeyOf(day.subtract(const Duration(days: 7)));
  DayPrice? best;
  for (final c in closes) {
    if (c.day <= key && c.day >= floor) {
      best = c;
    }
  }
  return best?.close;
}

/// Harga yang dicatat sendiri untuk aset tanpa harga pasar.
class ManualPrice {
  const ManualPrice(this.recordedAt, this.price, this.currency, {this.id});

  /// Id baris di database; `null` untuk nilai yang belum disimpan.
  final String? id;
  final DateTime recordedAt;
  final double price;
  final String currency;
}

/// Nilai portofolio (IDR) pada satu hari.
class DailyPoint {
  const DailyPoint(this.day, this.valueIdr, this.incomplete);
  final DateTime day;
  final double valueIdr;

  /// `true` bila ada aset yang dinilai dengan harga/kurs cadangan.
  final bool incomplete;
}

/// Id tarik/setor kas pasangan beli/jual [tradeId] ("Bayar dari kas").
String cashLegIdOf(String tradeId) => '${tradeId}_cash';

/// Tanggal lokal [d] sebagai yyyymmdd.
int dayKeyOf(DateTime d) {
  final l = d.toLocal();
  return l.year * 10000 + l.month * 100 + l.day;
}

/// Tengah malam lokal untuk yyyymmdd [key].
DateTime dateOfDayKey(int key) =>
    DateTime(key ~/ 10000, (key ~/ 100) % 100, key % 100);
