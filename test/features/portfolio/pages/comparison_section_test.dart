import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sararia_portfolio/core/theme/app_theme.dart';
import 'package:sararia_portfolio/features/portfolio/presentation/widgets/comparison_chart.dart';
import 'package:sararia_portfolio/features/portfolio/presentation/widgets/comparison_section.dart';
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
  FutureOr<BenchmarkChartData?> Function(CompareRange range)? dataFor,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        benchmarkChartProvider.overrideWith(
          (ref, range) async => dataFor == null
              ? _data(range == CompareRange.day ? 1 : 2)
              : dataFor(range),
        ),
      ],
      child: MaterialApp(
        theme: AppTheme.light(),
        locale: const Locale('id'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const Scaffold(
          body: SingleChildScrollView(child: ComparisonSection()),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

List<ChartLine> _lines(WidgetTester tester) =>
    tester.widget<ComparisonChart>(find.byType(ComparisonChart)).lines;

void main() {
  testWidgets('shows the shared ranges, legend, chart and the note', (
    tester,
  ) async {
    await _pump(tester);

    for (final label in ['1D', '1W', '1M', '3M', 'YTD', '1Y', 'All']) {
      expect(find.text(label), findsOneWidget);
    }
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

    expect(find.textContaining('Dividen tidak ikut'), findsNothing);
    await tester.tap(find.byTooltip('Tentang angka ini'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Dividen tidak ikut'), findsOneWidget);
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();

    expect(
      find.bySemanticsLabel(RegExp('Return 1D: Portofolio saya')),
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

    await tester.tap(find.text('1M'));
    await tester.pumpAndSettle();
    expect(find.text('+16,00%'), findsOneWidget);
    expect(find.text('+24,00%'), findsOneWidget);
    expect(find.text('+4,00%'), findsNothing);

    await tester.tap(find.text('1D'));
    await tester.pumpAndSettle();
    expect(find.text('+8,00%'), findsOneWidget);
  });

  testWidgets('a range still loading never shows the previous numbers', (
    tester,
  ) async {
    final week = Completer<BenchmarkChartData?>();
    await _pump(
      tester,
      dataFor: (range) => range == CompareRange.day ? _data(1) : week.future,
    );
    expect(find.text('+8,00%'), findsOneWidget);
    final height = tester.getSize(find.byType(ComparisonSection)).height;

    await tester.tap(find.text('1W'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.textContaining('%'), findsNothing);
    expect(find.byType(ComparisonChart), findsNothing);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    // Tingginya tetap, supaya tab tidak bergeser dari jari.
    expect(tester.getSize(find.byType(ComparisonSection)).height, height);

    week.complete(_data(2));
    await tester.pumpAndSettle();
    expect(find.text('+16,00%'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });

  testWidgets('hides itself before the first purchase', (tester) async {
    await _pump(tester, dataFor: (_) => null);
    expect(find.text('Return kumulatif'), findsNothing);
    expect(find.byType(ComparisonChart), findsNothing);
  });

  testWidgets('long press scrubs the chart and updates the legend', (
    tester,
  ) async {
    await _pump(tester);
    final rect = tester.getRect(find.byType(CustomPaint).last);
    final gesture = await tester.startGesture(
      rect.center - const Offset(26, 0),
    );
    await tester.pump(kLongPressTimeout + const Duration(milliseconds: 50));
    await tester.pump();

    expect(find.text('3 Nov 26'), findsOneWidget);
    // Portofolio di hari ke-3: 2 * 2 = 4%.
    expect(find.text('+4,00%'), findsWidgets);
    expect(find.text('+8,00%'), findsNothing);

    await gesture.up();
    await tester.pumpAndSettle();
    expect(find.text('+8,00%'), findsOneWidget);
  });

  testWidgets(
    'ComparisonChart reports the scrubbed index and null on release',
    (tester) async {
      final reported = <int?>[];
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          locale: const Locale('id'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: ComparisonChart(
              lines: const [
                ChartLine(
                  key: 'a',
                  color: Colors.blue,
                  values: [0, 1, 2, 3, 4],
                ),
              ],
              days: [for (var i = 0; i < 5; i++) DateTime(2026, 8, 17 + i)],
              emptyLabel: 'kosong',
              onScrub: reported.add,
            ),
          ),
        ),
      );

      final rect = tester.getRect(find.byType(CustomPaint).last);
      final gesture = await tester.startGesture(
        rect.topLeft + const Offset(1, 100),
      );
      await tester.pump(kLongPressTimeout + const Duration(milliseconds: 50));
      expect(reported, [0]);
      expect(find.text('17 Agu 26'), findsOneWidget);
      await gesture.moveTo(rect.center);
      await tester.pump();
      expect(reported.last, 2);
      expect(find.text('19 Agu 26'), findsOneWidget);
      await gesture.up();
      await tester.pump();
      expect(reported.last, isNull);
      expect(find.text('19 Agu 26'), findsNothing);
    },
  );
}
