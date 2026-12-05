import 'package:flutter_test/flutter_test.dart';
import 'package:sararia_portfolio/features/market/data/fx_spike_filter.dart';
import 'package:sararia_portfolio/features/portfolio/domain/domain.dart';

List<DayPrice> _series(Map<int, double> closes) => [
  for (final e in closes.entries) DayPrice(e.key, e.value),
];

void main() {
  test('hanya simbol kurs yang disaring', () {
    expect(isFxSymbol('USDIDR=X'), isTrue);
    expect(isFxSymbol('BTC-USD'), isFalse);
    expect(isFxSymbol('^JKSE'), isFalse);
  });

  test('USDIDR=X Yahoo Nov-Des 2026: kurs 3% di bawah dibuang', () {
    final closes = _series({
      20261026: 18081,
      20261027: 18144,
      20261028: 18139.5,
      20261029: 18065.4,
      20261030: 18070.4,
      20261102: 18113.9,
      20261103: 17472.2,
      20261104: 17536.1,
      20261105: 17509.2,
      20261106: 17479.2,
      20261109: 18095.4,
      20261110: 18058.3,
      20261111: 18140,
      20261112: 17489.5,
      20261113: 17633.1,
      20261116: 18222.4,
      20261117: 17595.4,
      20261118: 17660,
      20261119: 17637.2,
      20261120: 18254,
      20261123: 18286,
      20261124: 18182,
      20261125: 18214,
      20261126: 18242.8,
      20261127: 17708,
      20261130: 18349.9,
      20261201: 18249,
      20261202: 17852.4,
      20261203: 18396,
    });

    final dropped = {
      for (final c in closes) c.day,
    }.difference({for (final c in withoutFxSpikes(closes)) c.day});

    expect(dropped, {
      20261103,
      20261104,
      20261105,
      20261106,
      20261112,
      20261113,
      20261117,
      20261118,
      20261119,
      20261127,
      20261202,
    });
  });

  test('kenaikan wajar Okt 2026 (+1,1% lalu bertahan) tidak dibuang', () {
    final closes = _series({
      20261013: 17866.5,
      20261014: 17823.7,
      20261015: 18020.1,
      20261018: 18056,
      20261019: 18041,
      20261020: 17985.4,
      20261021: 18008,
    });

    expect(withoutFxSpikes(closes), hasLength(closes.length));
  });

  test('lompatan di ujung riwayat tetap dipakai', () {
    final closes = _series({20261201: 18249, 20261202: 18396, 20261203: 18020});

    expect(withoutFxSpikes(closes), hasLength(3));
  });

  test('perubahan kurs yang bertahan tidak dibuang', () {
    final closes = _series({
      for (var d = 1; d <= 8; d++) 20260100 + d: 16000,
      for (var d = 9; d <= 16; d++) 20260100 + d: 16600,
    });

    expect(withoutFxSpikes(closes), hasLength(closes.length));
  });

  test('pergerakan harian wajar tidak dibuang', () {
    final closes = _series({
      for (var d = 1; d <= 20; d++) 20260100 + d: 16000 + (d.isEven ? 60 : -60),
    });

    expect(withoutFxSpikes(closes), hasLength(closes.length));
  });
}
