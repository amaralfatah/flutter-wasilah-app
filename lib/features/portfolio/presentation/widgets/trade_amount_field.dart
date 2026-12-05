import 'package:sararia_portfolio/features/portfolio/presentation/widgets/currency_picker.dart';

/// Mata uang total dibayar/diterima di sheet beli dan jual: IDR dan USD,
/// atau mata uang aset dan IDR bila aset memakai mata uang lain. Paling
/// banyak satu mata uang asing, jadi cukup satu kurs.
List<String> tradeCurrencies(String assetCurrency) =>
    assetCurrency == 'IDR' || assetCurrency == 'USD'
    ? updateValueCurrencies
    : [assetCurrency, 'IDR'];
