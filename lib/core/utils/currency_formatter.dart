import 'dart:math' as math;

import 'package:intl/intl.dart';

String formatCurrency(double value) {
  final rounded = value.round();
  final digits = rounded.abs().toString();
  final buffer = StringBuffer();

  for (var index = 0; index < digits.length; index++) {
    final reverseIndex = digits.length - index;
    buffer.write(digits[index]);
    if (reverseIndex > 1 && reverseIndex % 3 == 1) {
      buffer.write('.');
    }
  }

  final prefix = rounded.isNegative ? '-Rp' : 'Rp';
  return '$prefix$buffer';
}

/// Nominal tanpa simbol `Rp` untuk kolom tabel, misalnya `12.802.174`.
String formatNumber(double value) {
  return formatCurrency(value).replaceFirst('Rp', '');
}

/// Seperti [formatNumber], dengan tanda `+` untuk nilai positif.
String formatSignedNumber(double value) {
  return value > 0 ? '+${formatNumber(value)}' : formatNumber(value);
}

/// Seperti [formatCurrency], dengan tanda `+` untuk nilai positif.
String formatSignedCurrency(double value) {
  return value > 0 ? '+${formatCurrency(value)}' : formatCurrency(value);
}

const _compactUnits = [(1e12, 'T'), (1e9, 'M'), (1e6, 'jt'), (1e3, 'rb')];

/// Inti semua nominal ringkas: satu gaya satuan Indonesia (`rb` ribu, `jt`
/// juta, `M` miliar, `T` triliun). [decimals] menentukan jumlah desimal dari
/// nilai yang sudah diskalakan; [fixed] menampilkan desimal nol juga. Di bawah
/// seribu tampil penuh.
String _formatCompact(
  double value,
  int Function(double scaled) decimals, {
  bool fixed = false,
}) {
  final abs = value.abs();
  for (var i = 0; i < _compactUnits.length; i++) {
    final divisor = _compactUnits[i].$1;
    if (abs < divisor) {
      continue;
    }
    var unitIndex = i;
    var scaled = abs / divisor;
    var digits = decimals(scaled);
    var rounded = _roundTo(scaled, digits);
    if (rounded >= 1000 && i > 0) {
      // 999,96 jt dibulatkan menjadi 1.000 jt; naikkan ke satuan berikutnya.
      unitIndex = i - 1;
      scaled = abs / _compactUnits[unitIndex].$1;
      digits = decimals(scaled);
      rounded = _roundTo(scaled, digits);
    }
    final pattern =
        '#,##0${digits > 0 ? '.${(fixed ? '0' : '#') * digits}' : ''}';
    final text = NumberFormat(pattern, 'id_ID').format(rounded);
    final unit = _compactUnits[unitIndex].$2;
    return '${value < 0 ? '-' : ''}$text $unit';
  }
  return formatNumber(value);
}

double _roundTo(double value, int digits) {
  final factor = math.pow(10, digits).toDouble();
  return (value * factor).round() / factor;
}

/// Nominal ringkas untuk tabel: `45,2 jt`, `1,3 M`, `820,0 rb`. Satuannya rb
/// (ribu), jt (juta), M (miliar), T (triliun); di bawah seribu tampil penuh.
/// Selalu satu desimal.
String formatCompactNumber(double value) =>
    _formatCompact(value, (_) => 1, fixed: true);

/// Seperti [formatCompactNumber], dengan tanda `+` untuk nilai positif.
String formatSignedCompactNumber(double value) {
  return value > 0
      ? '+${formatCompactNumber(value)}'
      : formatCompactNumber(value);
}

/// Label sumbu chart nominal ringkas, satuan sama dengan
/// [formatCompactNumber] (`120 jt`, `97,5 jt`, `1,2 M`), tanpa nol desimal
/// berlebih: tiga digit atau lebih tanpa desimal, dua digit satu desimal,
/// satu digit dua desimal.
String formatAxisCompact(double value) {
  return _formatCompact(
    value,
    (scaled) => scaled >= 100
        ? 0
        : scaled >= 10
        ? 1
        : 2,
  );
}

/// Jumlah unit (lot, lembar, koin, gram). Bilangan bulat tampil dengan
/// pemisah ribuan (`1.000`); pecahan mempertahankan desimal signifikan
/// tanpa nol berlebih (`0,5`, `1,25`) — penting untuk kripto/gram.
String formatQuantity(double value) {
  if (value == value.roundToDouble()) {
    return formatNumber(value);
  }
  return NumberFormat('#,##0.########', 'id_ID').format(value);
}

/// Harga pasar (Yahoo Finance) dalam mata uang aslinya, tanpa konversi
/// kurs. `IDR` tanpa simbol seperti Stockbit (`4.070`); mata uang lain
/// pakai simbolnya (`$4,070.12`).
String formatPrice(double value, String currency) {
  if (currency == 'IDR') {
    return value.abs() < 1
        ? NumberFormat('#,##0.00', 'id_ID').format(value)
        : formatNumber(value);
  }

  return NumberFormat.simpleCurrency(
    name: currency,
    decimalDigits: 2,
  ).format(value);
}

/// Seperti [formatPrice] tapi tanpa desimal — untuk label sumbu Y chart,
/// di mana tick sudah dibulatkan `niceTicks` dan `$4,070.00` cuma bikin
/// sesak. IDR sudah bulat lewat [formatPrice].
String formatAxisPrice(double value, String currency) {
  if (currency == 'IDR') {
    return formatPrice(value, currency);
  }
  return NumberFormat.simpleCurrency(
    name: currency,
    decimalDigits: 0,
  ).format(value);
}

/// Harga avg beli per unit. IDR tanpa simbol seperti [formatPrice], tapi
/// pecahannya dipertahankan (`4.070,5`) karena rata-rata sering tak bulat.
String formatAvgPrice(double value, String currency) {
  if (currency == 'IDR') {
    return NumberFormat('#,##0.##', 'id_ID').format(value);
  }

  return NumberFormat.simpleCurrency(
    name: currency,
    decimalDigits: 2,
  ).format(value);
}

/// Seperti [formatPrice], dengan tanda `+` untuk nilai positif.
String formatSignedPrice(double value, String currency) {
  return value > 0
      ? '+${formatPrice(value, currency)}'
      : formatPrice(value, currency);
}
