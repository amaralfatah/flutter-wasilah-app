import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sararia_portfolio/core/storage/preferences_service.dart';
import 'package:sararia_portfolio/core/theme/app_theme.dart';
import 'package:sararia_portfolio/features/portfolio/presentation/widgets/target_progress_card.dart';
import 'package:sararia_portfolio/features/portfolio/providers/portfolio_providers.dart';
import 'package:sararia_portfolio/features/target/presentation/pages/target_page.dart';
import 'package:sararia_portfolio/features/target/presentation/widgets/category_donut_chart.dart';
import 'package:sararia_portfolio/features/target/presentation/widgets/target_allocation_item.dart';
import 'package:sararia_portfolio/l10n/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../helpers/mock_portfolio_repository.dart';

void main() {
  testWidgets(
    'orders target progress, allocation donut, rebalancing summary, then list',
    (tester) async {
      tester.view.physicalSize = const Size(1200, 6000);
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.reset);
      SharedPreferences.setMockInitialValues({});
      final preferences = await SharedPreferences.getInstance();
      final repository = MockPortfolioRepository(simulatedDelay: Duration.zero);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(preferences),
            portfolioRepositoryProvider.overrideWithValue(repository),
            assetRepositoryProvider.overrideWithValue(repository),
          ],
          child: MaterialApp(
            theme: AppTheme.light(),
            locale: const Locale('id'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: const TargetPage(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      double top(Finder finder) => tester.getTopLeft(finder.first).dy;

      final progress = top(find.byType(TargetProgressCard));
      final donut = top(find.byType(CategoryDonutChart));
      final summary = top(find.text('Perlu ditambah'));
      final list = top(find.byType(TargetAllocationItem));

      expect(progress, lessThan(donut));
      expect(donut, lessThan(summary));
      expect(summary, lessThan(list));
      expect(find.byType(LinearProgressIndicator), findsWidgets);
    },
  );
}
