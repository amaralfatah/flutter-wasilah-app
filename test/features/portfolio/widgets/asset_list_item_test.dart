import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sararia_portfolio/core/storage/preferences_service.dart';
import 'package:sararia_portfolio/core/theme/app_theme.dart';
import 'package:sararia_portfolio/features/portfolio/data/models/asset.dart';
import 'package:sararia_portfolio/features/portfolio/data/models/holding.dart';
import 'package:sararia_portfolio/features/portfolio/data/models/portfolio_position.dart';
import 'package:sararia_portfolio/features/portfolio/presentation/widgets/asset_list_item.dart';
import 'package:sararia_portfolio/features/portfolio/providers/hide_balance_provider.dart';
import 'package:sararia_portfolio/l10n/app_localizations.dart';
import 'package:sararia_portfolio/shared/widgets/app_list_card.dart';
import 'package:shared_preferences/shared_preferences.dart';

PortfolioPosition _asset(double value) => PortfolioPosition(
  asset: const Asset(
    id: 'a',
    name: 'Bitcoin',
    code: 'BTC',
    category: AssetCategory.crypto,
  ),
  holding: Holding(
    assetId: 'a',
    currentValue: value,
    lastUpdatedAt: DateTime(2026, 7, 17),
  ),
  allocationPercentage: 12.5,
);

Future<void> _pumpRow(
  WidgetTester tester, {
  required double value,
  required double screenWidth,
  double textScale = 1.0,
}) async {
  tester.view.physicalSize = Size(screenWidth * 3, 2400);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);

  SharedPreferences.setMockInitialValues({});
  final preferences = await SharedPreferences.getInstance();

  await tester.pumpWidget(
    ProviderScope(
      overrides: [sharedPreferencesProvider.overrideWithValue(preferences)],
      child: MaterialApp(
        theme: AppTheme.light(),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: MediaQuery(
          data: MediaQueryData(textScaler: TextScaler.linear(textScale)),
          child: Scaffold(
            body: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: AppListCard(
                children: [AssetListItem(asset: _asset(value), onTap: () {})],
              ),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  group('AssetListItem', () {
    // Regresi: dulu nominal panjang menyisakan lebar nyaris nol untuk nama
    // aset, membuat teks membungkus per huruf dan tinggi baris meledak
    // sampai 724dp.
    testWidgets('tinggi baris tidak terpengaruh besarnya nominal', (
      tester,
    ) async {
      final heights = <double>[];

      for (final value in <double>[50000, 2500000, 123456789]) {
        await _pumpRow(tester, value: value, screenWidth: 360);
        heights.add(tester.getRect(find.byType(AssetListItem)).height);
      }

      expect(heights.toSet(), hasLength(1));
      expect(heights.first, lessThan(100));
    });

    testWidgets('kode aset tetap mendapat ruang baca', (tester) async {
      await _pumpRow(tester, value: 123456789, screenWidth: 360);

      // Kode aset pendek, jadi lebar teksnya tidak mewakili ruang yang
      // tersedia. Ukur jarak judul ke kolom nominal sebagai proksi slot.
      final titleLeft = tester.getRect(find.text('BTC')).left;
      final valueLeft = tester.getRect(find.text('123.456.789').first).left;
      expect(valueLeft - titleLeft, greaterThan(48));
    });

    testWidgets('tidak meluber di layar sempit dan skala teks besar', (
      tester,
    ) async {
      await _pumpRow(tester, value: 999999999999, screenWidth: 320);
      expect(tester.takeException(), isNull);

      await _pumpRow(tester, value: 45000000, screenWidth: 360, textScale: 2);
      expect(tester.takeException(), isNull);
    });

    testWidgets(
      'ketuk nominal membuka baris, bukan menyembunyikan angka',
      (tester) async {
        SharedPreferences.setMockInitialValues({});
        final preferences = await SharedPreferences.getInstance();
        var rowTapped = false;

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              sharedPreferencesProvider.overrideWithValue(preferences),
            ],
            child: MaterialApp(
              theme: AppTheme.light(),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: Scaffold(
                body: AppListCard(
                  children: [
                    AssetListItem(
                      asset: _asset(2500000),
                      onTap: () => rowTapped = true,
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('2.500.000'));
        await tester.pumpAndSettle();

        expect(rowTapped, isTrue);
        expect(find.text('2.500.000'), findsOneWidget);
        expect(find.text(maskedBalance), findsNothing);
      },
    );

    testWidgets('titik di baris tersembunyi digambar lewat BalanceText', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({'hide_balance': true});
      final preferences = await SharedPreferences.getInstance();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [sharedPreferencesProvider.overrideWithValue(preferences)],
          child: MaterialApp(
            theme: AppTheme.dark(),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: AppListCard(
                children: [AssetListItem(asset: _asset(2500000))],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final masked = tester.widgetList<Text>(find.text(maskedBalance));
      expect(masked, isNotEmpty);
      // Text biasa akan ikut warna sel (putih, hijau, atau merah).
      expect(masked.where((text) => text.data != null), isEmpty);
    });

    testWidgets('shows average buy price under the code, without quantity '
        'or name', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      final preferences = await SharedPreferences.getInstance();
      final position = PortfolioPosition(
        asset: const Asset(
          id: 'a',
          name: 'Bitcoin',
          code: 'BTC',
          category: AssetCategory.crypto,
        ),
        holding: Holding(
          assetId: 'a',
          currentValue: 2500000,
          lastUpdatedAt: DateTime(2026, 7, 17),
          totalCost: 2000000,
          quantity: 0.5,
          avgBuyPrice: 4000000,
        ),
        allocationPercentage: 12.5,
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [sharedPreferencesProvider.overrideWithValue(preferences)],
          child: MaterialApp(
            theme: AppTheme.light(),
            locale: const Locale('id'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: AppListCard(children: [AssetListItem(asset: position)]),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final codeRect = tester.getRect(find.text('BTC'));
      final avgFinder = find.text('Rp4 jt');
      expect(avgFinder, findsOneWidget);
      expect(find.textContaining('Rata-rata'), findsNothing);
      expect(tester.getRect(avgFinder).top, greaterThan(codeRect.bottom));
      expect(tester.getRect(avgFinder).left, codeRect.left);
      expect(find.text('0,5'), findsNothing);
      expect(find.text('Bitcoin'), findsNothing);
      expect(find.text('12,50%'), findsOneWidget);
    });
  });
}
