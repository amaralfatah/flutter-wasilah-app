import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:sararia_portfolio/core/router/route_names.dart';
import 'package:sararia_portfolio/core/storage/preferences_service.dart';
import 'package:sararia_portfolio/core/theme/app_theme.dart';
import 'package:sararia_portfolio/features/market/data/models/price_series.dart';
import 'package:sararia_portfolio/features/portfolio/data/models/asset.dart';
import 'package:sararia_portfolio/features/portfolio/data/models/holding.dart';
import 'package:sararia_portfolio/features/portfolio/data/models/portfolio_position.dart';
import 'package:sararia_portfolio/features/portfolio/data/models/portfolio_summary.dart';
import 'package:sararia_portfolio/features/portfolio/data/portfolio_overview.dart';
import 'package:sararia_portfolio/features/portfolio/domain/domain.dart';
import 'package:sararia_portfolio/features/portfolio/presentation/pages/dashboard_page.dart';
import 'package:sararia_portfolio/features/portfolio/presentation/widgets/comparison_legend_box.dart';
import 'package:sararia_portfolio/features/portfolio/providers/benchmark_providers.dart';
import 'package:sararia_portfolio/features/portfolio/providers/hide_balance_provider.dart';
import 'package:sararia_portfolio/features/portfolio/providers/overview_providers.dart';
import 'package:sararia_portfolio/features/portfolio/providers/portfolio_providers.dart';
import 'package:sararia_portfolio/l10n/app_localizations.dart';
import 'package:sararia_portfolio/shared/widgets/balance_visibility_tap.dart';
import 'package:sararia_portfolio/shared/widgets/period_tabs.dart';
import 'package:shared_preferences/shared_preferences.dart';

PortfolioPosition _position(
  String id,
  String code,
  double value, {
  double cost = 0,
  AssetCategory category = AssetCategory.stock,
}) => PortfolioPosition(
  asset: Asset(id: id, name: 'Nama $code', code: code, category: category),
  holding: Holding(
    assetId: id,
    currentValue: value,
    lastUpdatedAt: DateTime(2026, 12),
    totalCost: cost,
    quantity: 1,
  ),
  allocationPercentage: 10,
);

PortfolioSummary _summary(List<PortfolioPosition> positions) =>
    PortfolioSummary.fromPositions(positions, const []);

const _pnl = TotalPnl(
  unrealized: 11200000,
  realized: 2750000,
  dividends: 1500000,
);

// Titik pertama = nilai 24 jam lalu untuk 1D: 55 jt - 1,23 jt.
final _chart = PortfolioChartData(
  points: [
    PricePoint(time: DateTime(2026, 12, 5, 1), close: 53770000),
    PricePoint(time: DateTime(2026, 12, 5, 12), close: 54000000),
    PricePoint(time: DateTime(2026, 12, 6, 1), close: 55000000),
  ],
  incomplete: false,
);

Future<SharedPreferences> _pump(
  WidgetTester tester, {
  required PortfolioSummary summary,
  List<Tx>? transactions,
  TotalPnl? pnl = _pnl,
  PortfolioChartData? chart,
  BenchmarkChartData? comparison,
  RangeReturn? rangeReturn = const RangeReturn(
    amount: -500000,
    percent: -0.9,
    series: [],
    points: [],
  ),
}) async {
  SharedPreferences.setMockInitialValues({});
  final preferences = await SharedPreferences.getInstance();
  final router = GoRouter(
    routes: [
      GoRoute(path: '/', builder: (_, _) => const DashboardPage()),
      GoRoute(
        path: RouteNames.transactionNew,
        builder: (_, _) => const Scaffold(body: Text('form transaksi')),
      ),
      GoRoute(
        path: RouteNames.portfolio,
        builder: (_, _) => const Scaffold(body: Text('tab portofolio')),
      ),
    ],
  );
  addTearDown(router.dispose);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(preferences),
        portfolioSummaryProvider.overrideWith((ref) async => summary),
        allTransactionsProvider.overrideWith(
          (ref) async => transactions ?? [_anyTx],
        ),
        totalPnlProvider.overrideWith((ref) async => pnl),
        benchmarkChartProvider.overrideWith((ref, range) async => comparison),
        returnsProvider.overrideWith((ref, by) async => const []),
        portfolioRangeReturnProvider.overrideWith(
          (ref, range) async => rangeReturn,
        ),
        portfolioChartProvider.overrideWith(
          (ref, range) async => chart ?? _chart,
        ),
        marketPricesUpdatingProvider.overrideWithValue(false),
      ],
      child: MaterialApp.router(
        theme: AppTheme.light(),
        locale: const Locale('id'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        routerConfig: router,
      ),
    ),
  );
  await tester.pumpAndSettle();
  return preferences;
}

final _anyTx = Tx(
  id: 't',
  assetId: 'a',
  type: TxType.buy,
  quantity: 1,
  pricePerUnit: 1,
  amount: 1,
  occurredAt: DateTime(2026),
  createdAt: DateTime(2026),
);

void main() {
  final summary = _summary([
    _position('a', 'BBCA', 45200000, cost: 40000000),
    _position('b', 'BBRI', 9800000, cost: 10000000),
  ]);

  testWidgets('shows value, range change, ranges and the return table', (
    tester,
  ) async {
    await _pump(tester, summary: summary);

    expect(find.text('Nilai portofolio'), findsOneWidget);
    // Di bawah judul dan di tengah cincin alokasi.
    expect(find.text('Rp55.000.000'), findsNWidgets(2));
    // Rentang awal grafik 1D (tab paling kiri); tabel di bawahnya tetap
    // mulai dari 1 bulan.
    // 1D = 24 jam terakhir, dihitung dari titik pertama grafik.
    expect(find.text('+Rp1.230.000 (+2,29%)'), findsOneWidget);
    expect(find.text('24 jam terakhir'), findsOneWidget);
    expect(find.text('Hari ini'), findsNothing);
    expect(find.text('1 bulan terakhir'), findsOneWidget);
    for (final label in ['1D', '1W', '1M', '3M', 'YTD', '1Y', 'All']) {
      expect(find.text(label), findsOneWidget);
    }
    expect(find.text('Perubahan nilai portofolio'), findsOneWidget);
    // Kartu target dan terbaik/terburuk sudah tidak ada di Beranda.
    expect(find.text('Target alokasi'), findsNothing);
    expect(find.text('Belum ada target alokasi'), findsNothing);
    expect(find.textContaining('Terbaik'), findsNothing);
  });

  testWidgets('change line follows the selected range', (tester) async {
    await _pump(tester, summary: summary);

    final labels = {
      '1D': '24 jam terakhir',
      '1W': '1 minggu terakhir',
      '1M': '1 bulan terakhir',
      '3M': '3 bulan terakhir',
      'YTD': 'Sejak awal tahun',
      '1Y': '1 tahun terakhir',
      'All': 'Sepanjang waktu',
    };
    for (final entry in labels.entries) {
      await tester.tap(find.text(entry.key));
      await tester.pumpAndSettle();
      // Tabel return di bawahnya juga menulis rentang awalnya.
      expect(find.text(entry.value), findsWidgets, reason: entry.key);
      expect(
        find.text(
          entry.key == '1D' ? '+Rp1.230.000 (+2,29%)' : '-Rp500.000 (-0,90%)',
        ),
        findsOneWidget,
        reason: entry.key,
      );
    }
  });

  testWidgets('YTD axis starts at 1 Jan, not the Dec 31 baseline', (
    tester,
  ) async {
    await _pump(
      tester,
      summary: summary,
      chart: PortfolioChartData(
        points: [
          PricePoint(time: DateTime(2025, 12, 31), close: 50000000),
          for (var month = 2; month <= 5; month++)
            PricePoint(time: DateTime(2026, month, 3), close: 52000000),
        ],
        incomplete: false,
      ),
    );
    await tester.tap(find.text('YTD'));
    await tester.pumpAndSettle();

    expect(find.text('1 Jan'), findsOneWidget);
    expect(find.text('31 Des'), findsNothing);
  });

  testWidgets('hides the cumulative return without a purchase', (
    tester,
  ) async {
    await _pump(tester, summary: summary);
    expect(find.text('Return kumulatif'), findsNothing);
  });

  testWidgets('shows the cumulative return inline', (tester) async {
    await _pump(
      tester,
      summary: summary,
      comparison: BenchmarkChartData(
        days: [DateTime(2026, 12), DateTime(2026, 12, 2)],
        portfolio: const [0, 14],
        benchmarks: {
          for (final b in Benchmark.values) b: const [0, 1],
        },
        rows: const [
          ComparisonRow(benchmark: null, percent: 14),
          ComparisonRow(benchmark: Benchmark.ihsg, percent: 6.2),
          ComparisonRow(benchmark: Benchmark.sp500, percent: -2.5),
          ComparisonRow(benchmark: Benchmark.bitcoin, percent: null),
        ],
      ),
    );
    expect(find.text('Return kumulatif'), findsOneWidget);
    expect(find.byType(ComparisonLegendBox), findsNWidgets(4));
    expect(find.text('+14,00%'), findsOneWidget);
    // Pembanding tanpa data tampil "-".
    expect(
      find.descendant(
        of: find.byType(ComparisonLegendBox),
        matching: find.text('-'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('both charts share one range', (tester) async {
    await _pump(
      tester,
      summary: summary,
      comparison: BenchmarkChartData(
        days: [DateTime(2026, 12), DateTime(2026, 12, 2)],
        portfolio: const [0, 14],
        benchmarks: {
          for (final b in Benchmark.values) b: const [0, 1],
        },
        rows: const [ComparisonRow(benchmark: null, percent: 14)],
      ),
    );
    List<PortfolioChartRange> selected() => tester
        .widgetList<PeriodTabs<PortfolioChartRange>>(
          find.byType(PeriodTabs<PortfolioChartRange>),
        )
        .map((tabs) => tabs.selected)
        .toList();
    expect(selected(), List.filled(2, PortfolioChartRange.day));

    // Dari grafik atas.
    await tester.tap(find.text('1W').first);
    await tester.pumpAndSettle();
    expect(selected(), List.filled(2, PortfolioChartRange.week));
    expect(find.text('1 minggu terakhir'), findsOneWidget);

    // Dari grafik bawah.
    await tester.ensureVisible(find.text('3M').last);
    await tester.pumpAndSettle();
    final before = tester.getTopLeft(find.text('3M').last);
    await tester.tap(find.text('3M').last);
    // Tab tetap di bawah jari, juga selagi grafik atas dimuat.
    await tester.pump();
    expect(tester.getTopLeft(find.text('3M').last), before);
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(find.text('3M').last), before);
    expect(selected(), List.filled(2, PortfolioChartRange.quarter));
    expect(find.text('3 bulan terakhir'), findsOneWidget);
  });

  testWidgets('shows the allocation by asset and by category', (tester) async {
    await _pump(tester, summary: summary);

    expect(find.text('Alokasi portofolio'), findsOneWidget);
    expect(find.text('2 aset'), findsOneWidget);
    expect(find.text('82,18%'), findsOneWidget);

    await tester.ensureVisible(find.text('Kategori'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Kategori'));
    await tester.pumpAndSettle();
    expect(find.text('1 kategori'), findsOneWidget);
    expect(find.text('100,00%'), findsOneWidget);
  });

  testWidgets('the app bar has a single share button and the gear', (
    tester,
  ) async {
    await _pump(tester, summary: summary);

    expect(find.byTooltip('Bagikan'), findsOneWidget);
    expect(find.byTooltip('Setelan'), findsOneWidget);
  });

  testWidgets('tapping the total hides only the total and persists', (
    tester,
  ) async {
    final preferences = await _pump(tester, summary: summary);

    await tester.tap(find.byType(BalanceVisibilityTap));
    await tester.pumpAndSettle();

    expect(find.text('Rp55.000.000'), findsNothing);
    // Hanya total: di bawah judul dan di tengah cincin alokasi.
    expect(find.textContaining(maskedBalance), findsNWidgets(2));
    // Angka lain tetap tampil: perubahan, nilai aset, dan sumbu grafik.
    expect(find.text('+Rp1.230.000 (+2,29%)'), findsOneWidget);
    expect(find.text('Rp45.200.000'), findsOneWidget);
    expect(find.text('Rp9.800.000'), findsOneWidget);
    expect(find.textContaining(RegExp(r'^5\d(,\d+)? jt$')), findsWidgets);
    expect(preferences.getBool('hide_balance'), isTrue);

    await tester.tap(find.byType(BalanceVisibilityTap));
    await tester.pumpAndSettle();

    expect(find.text('Rp55.000.000'), findsNWidgets(2));
    expect(preferences.getBool('hide_balance'), isFalse);
  });

  testWidgets('hides the incomplete-data caption when data is complete', (
    tester,
  ) async {
    await _pump(tester, summary: summary);
    expect(find.text('Data belum lengkap'), findsNothing);
  });

  testWidgets('shows a caption when the chart data is incomplete', (
    tester,
  ) async {
    await _pump(
      tester,
      summary: summary,
      chart: PortfolioChartData(points: _chart.points, incomplete: true),
    );
    expect(find.text('Data belum lengkap'), findsOneWidget);
  });

  testWidgets('allocation merges cash into one row that expands', (
    tester,
  ) async {
    await _pump(
      tester,
      summary: _summary([
        _position('a', 'BBCA', 30000000),
        _position('b', 'BBRI', 10000000),
        _position('k', 'JAGO', 6000000, category: AssetCategory.cash),
        _position('r', 'RDPU', 4000000, category: AssetCategory.cash),
      ]),
    );

    expect(find.text('3 aset'), findsOneWidget);
    // Di bawah judul Nilai portofolio dan di tengah cincin.
    expect(find.text('Rp50.000.000'), findsNWidgets(2));
    expect(find.text('60,00%'), findsOneWidget);
    expect(find.text('Kas'), findsOneWidget);
    // BBRI dan baris Kas sama-sama 10 juta dari 50 juta.
    expect(find.text('20,00%'), findsNWidgets(2));
    expect(find.text('JAGO'), findsNothing);

    await tester.ensureVisible(find.text('Kas'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Kas'));
    await tester.pumpAndSettle();
    expect(find.text('JAGO'), findsOneWidget);
    expect(find.text('RDPU'), findsOneWidget);
  });

  testWidgets('a category row expands to its assets', (tester) async {
    await _pump(tester, summary: summary);
    await tester.ensureVisible(find.text('Kategori'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Kategori'));
    await tester.pumpAndSettle();
    expect(find.text('BBCA'), findsNothing);

    await tester.ensureVisible(find.byIcon(Icons.keyboard_arrow_down).last);
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.keyboard_arrow_down).last);
    await tester.pumpAndSettle();
    expect(find.text('BBCA'), findsOneWidget);
    expect(find.text('BBRI'), findsOneWidget);
  });

  testWidgets('has no breakdown and no asset table', (tester) async {
    await _pump(tester, summary: summary);
    expect(find.text('Rincian'), findsNothing);
    expect(find.text('Lihat semua'), findsNothing);
    expect(find.text('Harga rata-rata'), findsNothing);
  });

  testWidgets('empty state offers to add the first transaction', (
    tester,
  ) async {
    await _pump(
      tester,
      summary: _summary(const []),
      transactions: const [],
      pnl: null,
    );

    expect(find.text('Portofolio masih kosong'), findsOneWidget);
    expect(find.text('Nilai portofolio'), findsNothing);

    await tester.tap(find.text('Tambah transaksi'));
    await tester.pumpAndSettle();
    expect(find.text('form transaksi'), findsOneWidget);
  });

  testWidgets('keeps showing totals once everything has been sold', (
    tester,
  ) async {
    await _pump(
      tester,
      summary: _summary(const []),
      transactions: [_anyTx],
    );

    expect(find.text('Nilai portofolio'), findsOneWidget);
    expect(find.text('Alokasi portofolio'), findsNothing);
  });
}
