import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_wasilah_app/core/utils/currency_formatter.dart';
import 'package:flutter_wasilah_app/core/utils/decimal_input_formatter.dart';
import 'package:flutter_wasilah_app/core/utils/rupiah_input_formatter.dart';
import 'package:flutter_wasilah_app/core/utils/validators.dart';
import 'package:flutter_wasilah_app/features/portfolio/presentation/widgets/update_asset_value/currency_picker.dart';
import 'package:flutter_wasilah_app/shared/widgets/app_text_field.dart';

/// Mata uang total dibayar/diterima di sheet beli dan jual: IDR dan USD,
/// atau mata uang aset dan IDR bila aset memakai mata uang lain. Paling
/// banyak satu mata uang asing, jadi cukup satu kurs.
List<String> tradeCurrencies(String assetCurrency) =>
    assetCurrency == 'IDR' || assetCurrency == 'USD'
    ? updateValueCurrencies
    : [assetCurrency, 'IDR'];

/// Satu-satunya mata uang asing di [tradeCurrencies].
String tradeForeignCurrency(String assetCurrency) =>
    assetCurrency == 'IDR' ? 'USD' : assetCurrency;

/// IDR diketik bulat berpemisah ribuan; mata uang lain disalin apa adanya
/// dari broker (`19.8782376`), jadi titik tunggal dibaca desimal.
double? parseTradeAmount(String text, String currency) =>
    currency == 'IDR' ? parseCurrencyInput(text) : parseLooseDecimal(text);

/// Teks field untuk [amount] dalam [currency], kebalikan [parseTradeAmount].
String formatTradeAmount(double amount, String currency) => currency == 'IDR'
    ? formatNumber(amount.roundToDouble())
    : amount.toStringAsFixed(2);

/// Field total dibayar/diterima dengan pilihan mata uang di ujungnya.
class TradeAmountField extends StatelessWidget {
  const TradeAmountField({
    required this.label,
    required this.helperText,
    required this.controller,
    required this.currency,
    required this.currencies,
    required this.onCurrencyChanged,
    required this.validator,
    required this.onChanged,
    super.key,
  });

  final String label;
  final String? helperText;
  final TextEditingController controller;
  final String currency;
  final List<String> currencies;
  final ValueChanged<String>? onCurrencyChanged;
  final String? Function(String?) validator;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final isIdr = currency == 'IDR';
    return AppTextField(
      label: label,
      helperText: helperText,
      controller: controller,
      keyboardType: isIdr
          ? TextInputType.number
          : const TextInputType.numberWithOptions(decimal: true),
      inputFormatters: isIdr
          ? const [RupiahInputFormatter()]
          : [FilteringTextInputFormatter.allow(RegExp('[0-9.,]'))],
      validator: validator,
      onChanged: onChanged,
      suffixIcon: CurrencyPicker(
        value: currency,
        currencies: currencies,
        onChanged: onCurrencyChanged,
      ),
    );
  }
}
