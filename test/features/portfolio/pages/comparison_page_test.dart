import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sararia_portfolio/core/theme/app_theme.dart';
import 'package:sararia_portfolio/features/portfolio/presentation/pages/comparison_page.dart';
import 'package:sararia_portfolio/features/portfolio/presentation/widgets/comparison_chart.dart';
import 'package:sararia_portfolio/features/portfolio/providers/benchmark_providers.dart';
import 'package:sararia_portfolio/l10n/app_localizations.dart';

BenchmarkChartData _data(double scale) {
  final days = [for (var i = 0; i < 5; i++) DateTime(2026, 11, 1 + i)];
  List<double?> line(double k) => [for (var i = 0; i < 5; i++) i * k * scale];
  return BenchmarkChartData(
    days: days,
    portfolio: line(2),
    benchmarks: {
      Benchmark.ihsg: line(1),
      Benchmark.sp500: line(3),
      Benchmark.bitcoin: List<double?>.filled(5, null),
    },
    rows: [
      ComparisonRow(benchmark: null, percent: 8 * scale),
      ComparisonRow(benchmark: Benchmark.ihsg, percent: 4 * scale),
      ComparisonRow(benchmark: Benchmark.sp500, percent: 12 * scale),
      const ComparisonRow(benchmark: Benchmark.bitcoin, percent: null),
    ],
  );
}

Future<void> _pump(
  WidgetTester tester, {
  BenchmarkChartData? Function(CompareRange range)? dataFor,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        benchmarkChartProvider.overrideWith(
          (ref, range) async => dataFor == null
              ? _data(range == CompareRange.all ? 1 : 2)
              : dataFor(range),
        ),
      ],
      child: MaterialApp(
        theme: AppTheme.light(),
        locale: const Locale('id'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const ComparisonPage(),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

List<ChartLine> _lines(WidgetTester tester) =>
    tester.widget<ComparisonChart>(find.byType(ComparisonChart)).lines;

void main() {
  testWidgets('shows ranges without 24H/7D, legend, chart and the note', (
    tester,
  ) async {
    await _pump(tester);

    expect(find.text('Perbandingan'), findsOneWidget);
    for (final label in ['30D', '90D', '1Y', 'ALL']) {
      expect(find.text(label), findsOneWidget);
    }
    expect(find.text('24H'), findsNothing);
    expect(find.text('7D'), findsNothing);
    expect(find.byType(FilterChip), findsNothing);
    expect(find.text('Return kumulatif'), findsOneWidget);
    expect(find.text('Portofolio saya'), findsOneWidget);
    expect(find.text('+8,00%'), findsOneWidget);
    expect(find.text('+4,00%'), findsOneWidget);
    expect(find.text('+12,00%'), findsOneWidget);
    expect(find.text('-'), findsOneWidget);
    // Label tanggal di sumbu X: 1 Nov sampai 5 Nov.
    expect(find.text('1 Nov'), findsOneWidget);
    expect(find.text('5 Nov'), findsOneWidget);

    expect(
      find.bySemanticsLabel(RegExp('Return ALL: Portofolio saya')),
      findsOneWidget,
    );
  });

  testWidgets('legend toggles benchmark lines; portfolio line stays', (
    tester,
  ) async {
    await _pump(tester);
    expect(_lines(tester).map((l) => l.key), [
      'portfolio',
      Benchmark.ihsg,
      Benchmark.sp500,
      Benchmark.bitcoin,
    ]);

    await tester.tap(find.text('S&P 500').first);
    await tester.pumpAndSettle();
    expect(_lines(tester).map((l) => l.key), [
      'portfolio',
      Benchmark.ihsg,
      Benchmark.bitcoin,
    ]);

    await tester.tap(find.text('S&P 500').first);
    await tester.pumpAndSettle();
    expect(_lines(tester).length, 4);
  });

  testWidgets('switching range reloads the legend', (tester) async {
    await _pump(tester);
    expect(find.text('+8,00%'), findsOneWidget);

    await tester.tap(find.text('30D'));
    await tester.pumpAndSettle();
    expect(find.text('+16,00%'), findsOneWidget);
    expect(find.text('+24,00%'), findsOneWidget);
    expect(find.text('+4,00%'), findsNothing);

    await tester.tap(find.text('ALL'));
    await tester.pumpAndSettle();
    expect(find.text('+8,00%'), findsOneWidget);
  });

  testWidgets('shows an empty message before the first purchase', (
    tester,
  ) async {
    await _pump(tester, dataFor: (_) => null);
    expect(find.textContaining('pembelian pertama'), findsOneWidget);
    expect(find.byType(ComparisonChart), findsNothing);
  });
}
