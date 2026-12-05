import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sararia_portfolio/core/storage/preferences_service.dart';
import 'package:sararia_portfolio/core/theme/app_theme.dart';
import 'package:sararia_portfolio/features/portfolio/data/portfolio_overview.dart';
import 'package:sararia_portfolio/features/portfolio/presentation/pages/returns_page.dart';
import 'package:sararia_portfolio/features/portfolio/providers/overview_providers.dart';
import 'package:sararia_portfolio/l10n/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> _pump(
  WidgetTester tester, {
  List<PeriodReturnRow> monthly = const [],
  List<PeriodReturnRow> yearly = const [],
}) async {
  SharedPreferences.setMockInitialValues({});
  final preferences = await SharedPreferences.getInstance();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(preferences),
        monthlyReturnsProvider.overrideWith((ref) async => monthly),
        yearlyReturnsProvider.overrideWith((ref) async => yearly),
      ],
      child: MaterialApp(
        theme: AppTheme.light(),
        locale: const Locale('id'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const ReturnsPage(),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('lists months newest first and switches to years', (
    tester,
  ) async {
    await _pump(
      tester,
      monthly: [
        PeriodReturnRow(
          period: DateTime(2026, 12),
          value: 125450000,
          amount: 1242000,
          percent: 1,
        ),
        PeriodReturnRow(
          period: DateTime(2026, 11),
          value: 124200000,
          amount: -2665000,
          percent: -2.1,
        ),
        PeriodReturnRow(
          period: DateTime(2026, 10),
          value: 100,
          amount: null,
          percent: null,
        ),
      ],
      yearly: [
        PeriodReturnRow(
          period: DateTime(2026),
          value: 125450000,
          amount: 9300000,
          percent: 8,
        ),
      ],
    );

    expect(find.text('Tanggal'), findsOneWidget);
    expect(find.text('Des 26'), findsOneWidget);
    expect(find.text('125.450.000'), findsOneWidget);
    expect(find.text('+1.242.000 (+1,00%)'), findsOneWidget);
    expect(find.text('-2.665.000 (-2,10%)'), findsOneWidget);
    expect(find.text('-'), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('Des 26')).dy,
      lessThan(tester.getTopLeft(find.text('Nov 26')).dy),
    );

    await tester.tap(find.text('Tahunan'));
    await tester.pumpAndSettle();

    expect(find.text('2026'), findsOneWidget);
    expect(find.text('+9.300.000 (+8,00%)'), findsOneWidget);
    expect(find.text('Des 26'), findsNothing);
  });

  testWidgets('explains when there is nothing to show yet', (tester) async {
    await _pump(tester);

    expect(
      find.text('Return muncul setelah Anda mencatat transaksi pertama.'),
      findsOneWidget,
    );
  });
}
