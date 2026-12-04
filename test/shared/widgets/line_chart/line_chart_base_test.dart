import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sararia_portfolio/core/theme/app_theme.dart';
import 'package:sararia_portfolio/features/market/data/models/price_series.dart';
import 'package:sararia_portfolio/features/market/presentation/widgets/price_line_chart.dart';
import 'package:sararia_portfolio/l10n/app_localizations.dart';
import 'package:sararia_portfolio/shared/widgets/line_chart/line_chart_base.dart';

Widget _host(Widget chart) => MaterialApp(
  theme: AppTheme.light(),
  locale: const Locale('id'),
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: Scaffold(body: chart),
);

final List<DateTime> _days = [
  for (var i = 0; i < 5; i++) DateTime(2026, 8, 17 + i),
];

void main() {
  testWidgets('Y axis labels come from the given formatter', (tester) async {
    await tester.pumpWidget(
      _host(
        LineChartBase(
          series: const [
            LineChartSeries(color: Colors.blue, values: [0, 10, 20, 30, 40]),
          ],
          times: _days,
          formatAxis: (v) => 'y${v.round()}',
        ),
      ),
    );
    expect(find.text('y0'), findsOneWidget);
    expect(find.text('y40'), findsOneWidget);
  });

  testWidgets('shows five X date labels', (tester) async {
    await tester.pumpWidget(
      _host(
        LineChartBase(
          series: const [
            LineChartSeries(color: Colors.blue, values: [0, 1, 2, 3, 4]),
          ],
          times: _days,
          formatAxis: (v) => '${v.round()}',
        ),
      ),
    );
    for (final label in ['17 Agu', '18 Agu', '19 Agu', '20 Agu', '21 Agu']) {
      expect(find.text(label), findsOneWidget);
    }
  });

  testWidgets('scrub reports the index, then null on release', (tester) async {
    final reported = <int?>[];
    await tester.pumpWidget(
      _host(
        LineChartBase(
          series: const [
            LineChartSeries(color: Colors.blue, values: [0, 1, 2, 3, 4]),
          ],
          times: _days,
          formatAxis: (v) => '${v.round()}',
          onScrub: reported.add,
        ),
      ),
    );
    final rect = tester.getRect(find.byType(CustomPaint).last);
    final gesture = await tester.startGesture(
      rect.topLeft + const Offset(1, 100),
    );
    await tester.pump(kLongPressTimeout + const Duration(milliseconds: 50));
    expect(reported, [0]);
    await gesture.moveTo(rect.center);
    await tester.pump();
    expect(reported.last, 2);
    await gesture.up();
    await tester.pump();
    expect(reported.last, isNull);
  });

  testWidgets('horizontal drag scrubs too', (tester) async {
    final reported = <int?>[];
    await tester.pumpWidget(
      _host(
        LineChartBase(
          series: const [
            LineChartSeries(color: Colors.blue, values: [0, 1, 2, 3, 4]),
          ],
          times: _days,
          formatAxis: (v) => '${v.round()}',
          onScrub: reported.add,
        ),
      ),
    );
    final rect = tester.getRect(find.byType(CustomPaint).last);
    final gesture = await tester.startGesture(rect.center);
    await gesture.moveBy(const Offset(40, 0));
    await tester.pump();
    expect(reported, isNotEmpty);
    await gesture.up();
    await tester.pump();
    expect(reported.last, isNull);
  });

  testWidgets('PriceLineChart reports point and index while scrubbing', (
    tester,
  ) async {
    final points = <PricePoint?>[];
    final indexes = <int?>[];
    await tester.pumpWidget(
      _host(
        PriceLineChart(
          points: [
            for (var i = 0; i < 5; i++)
              PricePoint(time: _days[i], close: 100.0 + i),
          ],
          referencePrice: 100,
          currency: 'IDR',
          onScrub: points.add,
          onScrubIndex: indexes.add,
        ),
      ),
    );
    final rect = tester.getRect(find.byType(CustomPaint).last);
    final gesture = await tester.startGesture(
      rect.topLeft + const Offset(1, 100),
    );
    await tester.pump(kLongPressTimeout + const Duration(milliseconds: 50));
    expect(indexes, [0]);
    expect(points.single?.close, 100);
    await gesture.up();
    await tester.pump();
    expect(indexes.last, isNull);
    expect(points.last, isNull);
  });
}
