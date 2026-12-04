import 'package:flutter_test/flutter_test.dart';
import 'package:sararia_portfolio/features/portfolio/data/models/portfolio_snapshot.dart';
import 'package:sararia_portfolio/features/portfolio/presentation/utils/history_period.dart';

PortfolioSnapshot _s(int y, int m, [int d = 1]) => PortfolioSnapshot(
  id: '$y-$m',
  totalValue: 1,
  recordedAt: DateTime(y, m, d),
);

String _ids(List<PortfolioSnapshot> l) => l.map((e) => e.id).join(',');

void main() {
  final history = [
    for (var m = 1; m <= 12; m++) _s(2025, m, 28),
    for (var m = 1; m <= 3; m++) _s(2026, m, 5),
  ];

  test('1 bulan pada 31 Maret memuat Februari sebagai acuan', () {
    final r = snapshotsInPeriod(history, DateTime(2026, 3, 31), months: 1);
    expect(_ids(r), '2026-2,2026-3');
  });

  test('3 bulan pada Januari melewati pergantian tahun', () {
    final r = snapshotsInPeriod(history, DateTime(2026, 1, 31), months: 3);
    expect(_ids(r), '2025-10,2025-11,2025-12,2026-1,2026-2,2026-3');
  });

  test('tanggal 29 Februari kabisat', () {
    final h = [_s(2024, 1, 31), _s(2024, 2, 29)];
    final r = snapshotsInPeriod(h, DateTime(2024, 2, 29), months: 1);
    expect(_ids(r), '2024-1,2024-2');
  });

  test('YTD memuat Desember tahun lalu bila ada', () {
    final r = snapshotsInPeriod(
      history,
      DateTime(2026, 3, 31),
      yearToDate: true,
    );
    expect(_ids(r), '2025-12,2026-1,2026-2,2026-3');
  });

  test('tanpa periode: semua histori', () {
    expect(snapshotsInPeriod(history, DateTime(2026, 3, 31)).length, 15);
  });
}
