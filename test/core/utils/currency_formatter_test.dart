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

  group('formatCompactCurrency', () {
    test('formats large values into juta', () {
      expect(formatCompactCurrency(128400000), 'Rp128,4 juta');
    });
  });

  group('formatCompactNumber', () {
    test('uses rb, jt, M and T with one decimal', () {
      expect(formatCompactNumber(45200000), '45,2 jt');
      expect(formatCompactNumber(125400000), '125,4 jt');
      expect(formatCompactNumber(820000), '820,0 rb');
      expect(formatCompactNumber(1300000000), '1,3 M');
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
