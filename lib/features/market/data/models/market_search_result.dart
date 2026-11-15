import 'package:flutter/foundation.dart';
import 'package:flutter_wasilah_app/features/portfolio/data/models/asset.dart';

/// Satu hasil pencarian aset dari Yahoo Finance, sudah dipetakan ke isian
/// form aset (nama, kode, kategori, simbol pasar).
@immutable
class MarketSearchResult {
  const MarketSearchResult({
    required this.symbol,
    required this.name,
    required this.code,
    required this.category,
    this.exchange,
  });

  /// Simbol Yahoo, mis. `BBCA.JK`, `BTC-USD`.
  final String symbol;
  final String name;

  /// Kode yang biasa dipakai user, mis. `BBCA`, `BTC`.
  final String code;
  final AssetCategory category;

  /// Nama bursa untuk ditampilkan, mis. `Jakarta`, `NASDAQ`.
  final String? exchange;

  @override
  bool operator ==(Object other) =>
      other is MarketSearchResult &&
      other.symbol == symbol &&
      other.name == name &&
      other.code == code &&
      other.category == category &&
      other.exchange == exchange;

  @override
  int get hashCode => Object.hash(symbol, name, code, category, exchange);
}
