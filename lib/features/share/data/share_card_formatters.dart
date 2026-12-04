import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';
import 'package:sararia_portfolio/l10n/app_localizations.dart';

const _shortMonthsId = <String>[
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'Mei',
  'Jun',
  'Jul',
  'Agu',
  'Sep',
  'Okt',
  'Nov',
  'Des',
];

const _shortMonthsEn = <String>[
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

/// Unicode minus (`−`, U+2212) agar sejajar dengan tanda `+` pada tipografi
/// angka tabular.
const shareMinusSign = '\u2212';

bool _isEnglish(Locale locale) => locale.languageCode == 'en';

String _intlLocale(Locale locale) => _isEnglish(locale) ? 'en_US' : 'id_ID';

double _round1(double value) => (value.abs() * 10).round() / 10;

double _round2(double value) => (value.abs() * 100).round() / 100;

/// Tanda mengikuti angka setelah dibulatkan 2 desimal, sehingga `-0.004`
/// tampil `0,00` tanpa tanda minus.
String shareSignOf(double value) {
  if (_round2(value) == 0) {
    return '';
  }
  return value > 0 ? '+' : shareMinusSign;
}

/// Apakah angka bernilai negatif setelah dibulatkan 2 desimal.
bool isShareNegative(double value) => _round2(value) != 0 && value < 0;

String formatShareDecimal(double value, int digits, Locale locale) {
  final pattern = digits <= 0 ? '#,##0' : '#,##0.${'0' * digits}';
  return NumberFormat(pattern, _intlLocale(locale)).format(value.abs());
}

/// Persentase bertanda untuk angka hero return, 2 desimal seperti Beranda,
/// mis. `+62,50%` / `−8.60%`.
String formatShareReturnPercent(double value, Locale locale) {
  final rounded = _round2(value);
  return '${shareSignOf(value)}${formatShareDecimal(rounded, 2, locale)}%';
}

/// Persentase tanpa tanda untuk legenda donat dan porsi alokasi.
String formatShareWeightPercent(double value, int digits, Locale locale) {
  return '${formatShareDecimal(value, digits, locale)}%';
}

/// Nominal IDR ringkas mengikuti gaya kartu share v7:
/// - ID: `Rp57,1 jt`, `Rp130 jt`, `Rp1,2 M`, `Rp850 rb`
/// - EN: `Rp57.1M`, `Rp130M`, `Rp1.2B`, `Rp850K`
///
/// Bila [fixed] `true`, selalu tampilkan 1 desimal pada satuan ringkas agar
/// kolom angka di legenda donat sejajar rapi.
String formatShareCompactIdr(
  double value,
  Locale locale, {
  bool signed = false,
  bool fixed = false,
}) {
  final en = _isEnglish(locale);
  final abs = value.abs();

  final (double divisor, String suffix) = abs >= 1e12
      ? (1e12, en ? 'T' : ' T')
      : abs >= 1e9
      ? (1e9, en ? 'B' : ' M')
      : abs >= 1e6
      ? (1e6, en ? 'M' : ' jt')
      : abs >= 1e3
      ? (1e3, en ? 'K' : ' rb')
      : (1.0, '');

  if (divisor == 1.0) {
    final rounded = value.round();
    final sign = !signed || rounded == 0
        ? ''
        : rounded > 0
        ? '+'
        : shareMinusSign;
    return '${sign}Rp${formatShareDecimal(rounded.toDouble(), 0, locale)}';
  }

  final scaled = value / divisor;
  final rounded = _round1(scaled);
  final sign = !signed || rounded == 0
      ? ''
      : scaled > 0
      ? '+'
      : shareMinusSign;
  final showDecimal = fixed || (rounded % 1 != 0);
  final digits = showDecimal ? 1 : 0;
  return '${sign}Rp${formatShareDecimal(rounded, digits, locale)}$suffix';
}

/// Harga per unit untuk kartu Return Satu Aset (`Rp5.120`, `Rp5,120`, atau
/// `$7,230.50` untuk mata uang non-IDR).
String formatShareUnitPrice(double value, String currency, Locale locale) {
  if (currency.toUpperCase() == 'IDR') {
    final digits = value.abs() < 1 ? 2 : 0;
    return 'Rp${formatShareDecimal(value, digits, locale)}';
  }
  return NumberFormat.simpleCurrency(
    locale: _intlLocale(locale),
    name: currency,
    decimalDigits: value.abs() >= 1000 ? 0 : 2,
  ).format(value);
}

/// Tanggal di footer kartu: `3 Des 2026` (ID) atau `Dec 3, 2026` (EN).
String formatShareFooterDate(DateTime date, Locale locale) {
  final months = _isEnglish(locale) ? _shortMonthsEn : _shortMonthsId;
  final month = months[date.month - 1];
  if (_isEnglish(locale)) {
    return '$month ${date.day}, ${date.year}';
  }
  return '${date.day} $month ${date.year}';
}

/// Bulan & tahun ringkas: `Mar 2023`, `Okt 2025` (ID) atau `Oct 2025` (EN).
String formatShareMonthYear(DateTime date, Locale locale) {
  final months = _isEnglish(locale) ? _shortMonthsEn : _shortMonthsId;
  return '${months[date.month - 1]} ${date.year}';
}

/// Lama berinvestasi dari [start] ke [now]: `3 thn 9 bln` / `3y 9m`.
String formatShareDuration(
  DateTime start,
  DateTime now,
  AppLocalizations l10n,
) {
  var totalMonths = (now.year - start.year) * 12 + (now.month - start.month);
  if (now.day < start.day) {
    totalMonths -= 1;
  }
  if (totalMonths < 1) {
    return l10n.shareDurationUnderMonth;
  }
  final years = totalMonths ~/ 12;
  final months = totalMonths % 12;
  if (years == 0) {
    return l10n.shareDurationMonths(months);
  }
  if (months == 0) {
    return l10n.shareDurationYears(years);
  }
  return l10n.shareDurationYearsMonths(years, months);
}
