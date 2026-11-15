import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_wasilah_app/features/market/data/models/market_search_result.dart';
import 'package:flutter_wasilah_app/features/market/presentation/pages/asset_search_page.dart';
import 'package:flutter_wasilah_app/features/market/providers/market_providers.dart';
import 'package:flutter_wasilah_app/features/portfolio/data/models/asset.dart';
import 'package:flutter_wasilah_app/features/portfolio/presentation/pages/asset_form_page.dart';
import 'package:flutter_wasilah_app/features/portfolio/providers/portfolio_providers.dart';
import 'package:flutter_wasilah_app/l10n/app_localizations.dart';
import 'package:flutter_wasilah_app/shared/widgets/labeled_field.dart';

import '../../../helpers/mock_portfolio_repository.dart';

void main() {
  testWidgets('asset form only asks for master data', (tester) async {
    final repository = MockPortfolioRepository(simulatedDelay: Duration.zero);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          portfolioRepositoryProvider.overrideWithValue(repository),
          assetRepositoryProvider.overrideWithValue(repository),
        ],
        child: const MaterialApp(
          locale: Locale('id'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: AssetFormPage(),
        ),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.widgetWithText(LabeledField, 'Nama aset'), findsOneWidget);
    // Nilai, tanggal, dan mata uang harga beli milik portofolio, bukan
    // master aset: diisi lewat update nilai.
    expect(find.text('Tanggal pencatatan'), findsNothing);
    expect(find.text('Mata uang harga beli'), findsNothing);
    expect(find.byType(TextFormField), findsNWidgets(3));
  });

  testWidgets('picking a search result fills the master data fields', (
    tester,
  ) async {
    final repository = MockPortfolioRepository(simulatedDelay: Duration.zero);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          portfolioRepositoryProvider.overrideWithValue(repository),
          assetRepositoryProvider.overrideWithValue(repository),
          marketSearchProvider.overrideWith(
            (ref, query) async => const [
              MarketSearchResult(
                symbol: 'BTC-USD',
                name: 'Bitcoin',
                code: 'BTC',
                category: AssetCategory.crypto,
                exchange: 'CCC',
              ),
            ],
          ),
        ],
        child: const MaterialApp(
          locale: Locale('id'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: AssetFormPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Cari saham, ETF, atau kripto'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'bitcoin');
    await tester.pump(AssetSearchPage.debounce);
    await tester.pumpAndSettle();

    await tester.tap(find.text('BTC-USD'));
    await tester.pumpAndSettle();

    expect(find.byType(AssetSearchPage), findsNothing);
    expect(find.widgetWithText(TextFormField, 'Bitcoin'), findsOneWidget);
    expect(find.widgetWithText(TextFormField, 'BTC'), findsOneWidget);
    expect(find.widgetWithText(TextFormField, 'BTC-USD'), findsOneWidget);
    expect(find.text('Kripto'), findsOneWidget);
  });
}
