import 'package:flutter_test/flutter_test.dart';
import 'package:sararia_portfolio/core/utils/currency_formatter.dart';

void main() {
  group('formatCurrency', () {
    test('formats rupiah with thousands separators', () {
      expect(formatCurrency(1000000), 'Rp1.000.000');
      expect(formatCurrency(42400000), 'Rp42.400.000');
      expect(formatCurrency(0), 'Rp0');
    });
  });

  group('formatAxisCompact', () {
    test('uses the same units as formatCompactNumber', () {
      expect(formatAxisCompact(120000000), '120 jt');
      expect(formatAxisCompact(97500000), '97,5 jt');
      expect(formatAxisCompact(95000000), '95 jt');
      expect(formatAxisCompact(1200000000), '1,2 M');
      expect(formatAxisCompact(1250000000), '1,25 M');
      expect(formatAxisCompact(2500000000000), '2,5 T');
      expect(formatAxisCompact(820000), '820 rb');
    });

    test('keeps small values whole and handles negatives', () {
      expect(formatAxisCompact(0), '0');
      expect(formatAxisCompact(500), '500');
      expect(formatAxisCompact(-2500000), '-2,5 jt');
    });

    test('promotes to the next unit when rounding reaches 1.000', () {
      expect(formatAxisCompact(999960000), '1 M');
    });

    test('uses no English or word units', () {
      for (final v in [5e3, 5e6, 5e9, 5e12]) {
        expect(
          formatAxisCompact(v),
          isNot(matches(RegExp(r'[KB]$|juta|miliar'))),
        );
      }
    });
  });

  group('formatCompactNumber', () {
    test('uses rb, jt, M and T with one decimal', () {
      expect(formatCompactNumber(45200000), '45,2 jt');
      expect(formatCompactNumber(125400000), '125,4 jt');
      expect(formatCompactNumber(820000), '820,0 rb');
      expect(formatCompactNumber(1300000000), '1,3 M');
      expect(formatCompactNumber(1250000000), '1,3 M');
      expect(formatCompactNumber(2500000000000), '2,5 T');
    });

    test('keeps small values whole and handles negatives', () {
      expect(formatCompactNumber(950), '950');
      expect(formatCompactNumber(0), '0');
      expect(formatCompactNumber(-45200000), '-45,2 jt');
    });

    test('promotes to the next unit when rounding reaches 1.000', () {
      expect(formatCompactNumber(999960000), '1,0 M');
    });

    test('signed variant adds plus for gains only', () {
      expect(formatSignedCompactNumber(3100000), '+3,1 jt');
      expect(formatSignedCompactNumber(-3100000), '-3,1 jt');
    });
  });
}
