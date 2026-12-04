import 'package:flutter/services.dart';
import 'package:sararia_portfolio/core/utils/decimal_input_formatter.dart';
import 'package:sararia_portfolio/features/portfolio/data/market_valuation.dart';
import 'package:sararia_portfolio/features/portfolio/data/models/asset.dart';

/// Aset yang jumlahnya dicatat dalam lot (saham IDX, `.JK`).
bool isLotAsset(Asset asset) => lotToShareFactor(asset.marketSymbol) != 1;

/// Harga dan kurs: rupiah diketik berformat Indonesia (`9.250`, `1.543,21`),
/// mata uang lain disalin apa adanya dari broker (`19.8782376`).
double? parsePriceInput(String text, String currency) =>
    currency == 'IDR' ? parseDecimalInput(text) : parseLooseDecimal(text);

/// Teks field untuk [value], kebalikan [parsePriceInput].
String formatPriceInput(double value, String currency) {
  if (currency == 'IDR') {
    return formatQuantityInput(value);
  }
  final text = value.toStringAsFixed(8);
  return text.replaceFirst(RegExp(r'\.?0+$'), '');
}

/// Teks field jumlah untuk [value] (`1.000`, `0,5`).
String formatQuantityInput(double value) {
  final text = value.toStringAsFixed(8).replaceFirst(RegExp(r'\.?0+$'), '');
  final parts = text.split('.');
  final integer = parts.first.replaceAllMapped(
    RegExp(r'\B(?=(\d{3})+(?!\d))'),
    (_) => '.',
  );
  return parts.length > 1 ? '$integer,${parts[1]}' : integer;
}

List<TextInputFormatter> priceFormatters(String currency) => currency == 'IDR'
    ? const [DecimalInputFormatter()]
    : [FilteringTextInputFormatter.allow(RegExp('[0-9.,]'))];

const decimalKeyboard = TextInputType.numberWithOptions(decimal: true);
