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
  totalBought: 110000000,
  cash: 20000000,
  costHeld: 90000000,
);

final _chart = PortfolioChartData(
  points: [
    for (var i = 0; i < 5; i++)
      PricePoint(time: DateTime(2026, 12, 1 + i), close: 1000000.0 + i * 1000),
  ],
  incomplete: false,
);

Future<SharedPreferences> _pump(
  WidgetTester tester, {
  required PortfolioSummary summary,
  List<Tx>? transactions,
  TotalPnl? pnl = _pnl,
  DayChange? dayChange = (amount: 1230000, percent: 0.99),
  PortfolioChartData? chart,
  List<ComparisonRow>? comparison,
  RangeReturn? rangeReturn = const RangeReturn(
    amount: -500000,
    percent: -0.9,
    series: [],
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
        path: RouteNames.returns,
        builder: (_, _) => const Scaffold(body: Text('halaman return')),
      ),
      GoRoute(
        path: RouteNames.compare,
        builder: (_, _) => const Scaffold(body: Text('halaman perbandingan')),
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
        benchmarkComparisonProvider.overrideWith((ref) async => comparison),
        dayChangeProvider.overrideWithValue(dayChange),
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

  testWidgets('shows value, range change, ranges and the returns link', (
    tester,
  ) async {
    await _pump(tester, summary: summary);

    expect(find.text('Nilai portofolio'), findsOneWidget);
    expect(find.text('Rp55.000.000'), findsOneWidget);
    // Rentang awal 1M: untung/rugi disesuaikan arus modal, bukan 24 jam.
    expect(find.text('-Rp500.000 (-0,90%)'), findsOneWidget);
    expect(find.text('1 bulan terakhir'), findsOneWidget);
    expect(find.text('24 jam'), findsNothing);
    for (final label in ['1D', '1W', '1M', '3M', 'YTD', '1Y', 'All']) {
      expect(find.text(label), findsOneWidget);
    }
    expect(find.text('Lihat return'), findsOneWidget);
    // Kartu target dan terbaik/terburuk sudah tidak ada di Beranda.
    expect(find.text('Target alokasi'), findsNothing);
    expect(find.text('Belum ada target alokasi'), findsNothing);
    expect(find.textContaining('Terbaik'), findsNothing);
  });

  testWidgets('change line follows the selected range', (tester) async {
    await _pump(tester, summary: summary);

    final labels = {
      '1D': 'Hari ini',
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
      expect(find.text(entry.value), findsOneWidget, reason: entry.key);
      expect(
        find.text(
          entry.key == '1D' ? '+Rp1.230.000 (+0,99%)' : '-Rp500.000 (-0,90%)',
        ),
        findsOneWidget,
        reason: entry.key,
      );
    }
  });

  testWidgets('hides the market comparison card without a purchase', (
    tester,
  ) async {
    await _pump(tester, summary: summary);
    expect(find.textContaining('Dibanding pasar'), findsNothing);
  });

  testWidgets('shows the market comparison card with four rows', (
    tester,
  ) async {
    await _pump(
      tester,
      summary: summary,
      comparison: const [
        ComparisonRow(benchmark: null, percent: 14),
        ComparisonRow(benchmark: Benchmark.ihsg, percent: 6.2),
        ComparisonRow(benchmark: Benchmark.sp500, percent: -2.5),
        ComparisonRow(benchmark: Benchmark.bitcoin, percent: null),
      ],
    );
    expect(find.text('Dibanding pasar · sejak awal'), findsOneWidget);
    expect(find.text('Portofolio saya'), findsOneWidget);
    expect(find.text('IHSG'), findsOneWidget);
    expect(find.text('S&P 500'), findsOneWidget);
    expect(find.text('Bitcoin'), findsOneWidget);
    expect(find.text('+14,00%'), findsWidgets);
    expect(find.text('+6,20%'), findsOneWidget);
    expect(find.text('-2,50%'), findsOneWidget);
    // Pembanding tanpa data tampil "-".
    expect(
      find.descendant(
        of: find.byType(ComparisonLegendBox),
        matching: find.text('-'),
      ),
      findsOneWidget,
    );
    await tester.ensureVisible(find.text('IHSG'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('IHSG'));
    await tester.pumpAndSettle();
    expect(find.text('halaman perbandingan'), findsOneWidget);
  });

  testWidgets('the app bar has a single share button and the gear', (
    tester,
  ) async {
    await _pump(tester, summary: summary);

    expect(find.byTooltip('Bagikan'), findsOneWidget);
    expect(find.byIcon(Icons.settings_outlined), findsOneWidget);
  });

  testWidgets('the returns link opens the returns page', (tester) async {
    await _pump(tester, summary: summary);

    await tester.tap(find.text('Lihat return'));
    await tester.pumpAndSettle();

    expect(find.text('halaman return'), findsOneWidget);
  });

  testWidgets('eye button hides balances, keeps percentages, and persists', (
    tester,
  ) async {
    final preferences = await _pump(tester, summary: summary);

    await tester.tap(find.byTooltip('Sembunyikan saldo'));
    await tester.pumpAndSettle();

    expect(find.text('Rp55.000.000'), findsNothing);
    expect(find.text(maskedBalance), findsWidgets);
    expect(find.textContaining('-0,90%'), findsOneWidget);
    expect(preferences.getBool('hide_balance'), isTrue);

    await tester.tap(find.byTooltip('Tampilkan saldo'));
    await tester.pumpAndSettle();

    expect(find.text('Rp55.000.000'), findsOneWidget);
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

  group('breakdown card', () {
    testWidgets('shows all rows of the breakdown section', (
      tester,
    ) async {
      await _pump(tester, summary: summary);

      expect(find.text('Kas'), findsOneWidget);
      expect(find.text('Rp20.000.000'), findsOneWidget);
      // Nilai aset = modal 90 jt + belum terealisasi 11,2 jt.
      expect(find.text('Nilai aset'), findsOneWidget);
      expect(find.text('Rp101.200.000'), findsOneWidget);
      expect(find.text('Modal Rp90.000.000'), findsOneWidget);
      expect(find.text('Belum terealisasi'), findsOneWidget);
      expect(find.text('+Rp11.200.000'), findsOneWidget);
      // Total untung/rugi = 11,2 jt + 2,75 jt + 1,5 jt (All time).
      expect(find.text('Total untung/rugi'), findsOneWidget);
      expect(find.text('+Rp15.450.000'), findsOneWidget);
      expect(find.text('Terealisasi'), findsOneWidget);
      expect(find.text('+Rp2.750.000'), findsOneWidget);
      expect(find.text('Rincian'), findsWidgets);
      // Total = Kas + Nilai aset = nilai portofolio.
      expect(find.text('Rp121.200.000'), findsOneWidget);
      expect(find.text('Dividen'), findsOneWidget);
      expect(find.text('+Rp1.500.000'), findsOneWidget);
    });

    testWidgets('hides zero rows but always keeps the unrealized row', (
      tester,
    ) async {
      await _pump(
        tester,
        summary: summary,
        pnl: const TotalPnl(
          unrealized: 5000000,
          realized: 0,
          dividends: 0,
          totalBought: 50000000,
          costHeld: 50000000,
        ),
      );

      expect(find.text('Kas'), findsNothing);
      expect(find.text('Modal Rp50.000.000'), findsOneWidget);
      expect(find.text('Belum terealisasi'), findsOneWidget);
      expect(find.text('Terealisasi'), findsNothing);
      expect(find.text('Dividen'), findsNothing);
      expect(find.text('Rp0'), findsNothing);
      // Belum terealisasi dan Total untung/rugi sama.
      expect(find.text('+Rp5.000.000'), findsNWidgets(2));
      // Header, Nilai aset, dan Total sama: tanpa kas semuanya nilai aset.
      expect(find.text('Rp55.000.000'), findsNWidgets(3));
    });

    testWidgets('shows the unrealized row when it differs from the total', (
      tester,
    ) async {
      await _pump(
        tester,
        summary: summary,
        pnl: const TotalPnl(
          unrealized: 5000000,
          realized: 1000000,
          dividends: 0,
          totalBought: 50000000,
        ),
      );

      expect(find.text('Belum terealisasi'), findsOneWidget);
      expect(find.text('Terealisasi'), findsOneWidget);
      expect(find.text('Dividen'), findsNothing);
      expect(find.text('+Rp6.000.000'), findsOneWidget);
    });

    testWidgets('masks money in the breakdown when hidden', (
      tester,
    ) async {
      await _pump(tester, summary: summary);
      await tester.tap(find.byTooltip('Sembunyikan saldo'));
      await tester.pumpAndSettle();

      expect(find.textContaining('Rp90.000.000'), findsNothing);
      expect(find.text('Rp101.200.000'), findsNothing);
      expect(find.text('Rp20.000.000'), findsNothing);
      expect(find.text('Rp121.200.000'), findsNothing);
      expect(find.text('+Rp11.200.000'), findsNothing);
      expect(find.textContaining('12,44'), findsNothing);
    });

    testWidgets('shows only the title and link without purchases', (
      tester,
    ) async {
      await _pump(
        tester,
        summary: summary,
        pnl: const TotalPnl(
          unrealized: 0,
          realized: 0,
          dividends: 0,
          totalBought: 0,
        ),
      );

      expect(find.text('Lihat return'), findsOneWidget);
      expect(find.text('Nilai aset'), findsNothing);
      expect(find.text('Dividen'), findsNothing);
    });
  });

  testWidgets('lists the top assets and links to the Portofolio tab', (
    tester,
  ) async {
    final many = _summary([
      for (var i = 0; i < 7; i++)
        _position('id$i', 'KODE$i', 1000000.0 * (10 - i), cost: 1000000),
    ]);
    await _pump(tester, summary: many);

    await tester.scrollUntilVisible(
      find.text('Lihat semua'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Aset'), findsOneWidget);
    expect(find.text('KODE0'), findsOneWidget);
    expect(find.text('KODE6'), findsNothing);

    await tester.tap(find.text('Lihat semua'));
    await tester.pumpAndSettle();
    expect(find.text('tab portofolio'), findsOneWidget);
  });

  testWidgets('empty state offers to add the first transaction', (
    tester,
  ) async {
    await _pump(
      tester,
      summary: _summary(const []),
      transactions: const [],
      pnl: null,
      dayChange: null,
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
    expect(find.text('Rincian'), findsWidgets);
  });
}
