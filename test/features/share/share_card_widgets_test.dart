import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sararia_portfolio/core/theme/app_theme.dart';
import 'package:sararia_portfolio/features/portfolio/data/models/asset.dart';
import 'package:sararia_portfolio/features/portfolio/data/models/holding.dart';
import 'package:sararia_portfolio/features/portfolio/data/models/portfolio_position.dart';
import 'package:sararia_portfolio/features/portfolio/data/models/portfolio_summary.dart';
import 'package:sararia_portfolio/features/portfolio/data/portfolio_overview.dart';
import 'package:sararia_portfolio/features/portfolio/domain/domain.dart';
import 'package:sararia_portfolio/features/portfolio/providers/benchmark_providers.dart';
import 'package:sararia_portfolio/features/portfolio/providers/portfolio_providers.dart';
import 'package:sararia_portfolio/features/share/data/share_card_models.dart';
import 'package:sararia_portfolio/features/share/data/share_image_exporter.dart';
import 'package:sararia_portfolio/features/share/presentation/sheets/share_card_sheet.dart';
import 'package:sararia_portfolio/features/share/presentation/widgets/holding_share_card.dart';
import 'package:sararia_portfolio/features/share/presentation/widgets/performance_share_card.dart';
import 'package:sararia_portfolio/features/share/presentation/widgets/share_donut_card.dart';
import 'package:sararia_portfolio/l10n/app_localizations.dart';
import 'package:share_plus/share_plus.dart';

Widget _wrapApp(
  Widget child, {
  Locale locale = const Locale('id'),
  List<Override> overrides = const [],
}) {
  return ProviderScope(
    overrides: overrides,
    child: MaterialApp(
      locale: locale,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(body: Center(child: child)),
    ),
  );
}

void main() {
  final asOf = DateTime(2026, 12, 3);

  final samplePositions = [
    PortfolioPosition(
      asset: const Asset(
        id: '1',
        name: 'Bank Mandiri',
        code: 'BMRI',
        category: AssetCategory.stock,
      ),
      holding: Holding(
        assetId: '1',
        currentValue: 39_200_000,
        totalCost: 27_760_000,
        quantity: 5422,
        avgBuyPrice: 5120,
        lastUpdatedAt: asOf,
      ),
      allocationPercentage: 26.4,
    ),
    PortfolioPosition(
      asset: const Asset(
        id: '2',
        name: 'Bitcoin',
        code: 'BTC',
        category: AssetCategory.crypto,
      ),
      holding: Holding(
        assetId: '2',
        currentValue: 30_100_000,
        totalCost: 18_000_000,
        lastUpdatedAt: asOf,
      ),
      allocationPercentage: 20.3,
    ),
    PortfolioPosition(
      asset: const Asset(
        id: '3',
        name: 'Emas Antam',
        code: 'EMAS',
        category: AssetCategory.preciousMetal,
      ),
      holding: Holding(
        assetId: '3',
        currentValue: 24_000_000,
        totalCost: 20_000_000,
        lastUpdatedAt: asOf,
      ),
      allocationPercentage: 16.2,
    ),
  ];

  testWidgets('renders all 4 share cards across sizes, themes, and nominal', (
    tester,
  ) async {
    final perfData = PerformanceShareData(
      returnPercentage: 62.5,
      series: const [0, 12, 28, 22, 45, 62.5],
      activeAssetCount: 6,
      totalValue: 148_500_000,
      totalCost: 91_400_000,
      profitLoss: 57_100_000,
      startedAt: DateTime(2023, 3),
      topGainerCode: 'BTC',
      asOf: asOf,
    );

    final holdData = HoldingShareData(
      code: 'BMRI',
      name: 'Bank Mandiri',
      category: AssetCategory.stock,
      returnPercentage: -12.4,
      series: const [0, -3, -8, -12.4],
      currentValue: 24_300_000,
      totalCost: 27_740_000,
      profitLoss: -3_440_000,
      weightPercentage: 26.4,
      avgBuyPrice: 5120,
      currentUnitPrice: 4485,
      firstBoughtAt: DateTime(2025, 10),
      asOf: asOf,
    );

    final catAlloc = buildCategoryAllocationShareData(
      positions: samplePositions,
      now: asOf,
    );
    final assetAlloc = buildAssetAllocationShareData(
      positions: samplePositions,
      size: ShareCardSize.large,
      now: asOf,
    );

    for (final size in ShareCardSize.values) {
      for (final theme in ShareCardThemeMode.values) {
        for (final showNominal in [false, true]) {
          await tester.pumpWidget(
            _wrapApp(
              SingleChildScrollView(
                child: Column(
                  children: [
                    SizedBox(
                      width: 340,
                      child: PerformanceShareCard(
                        data: perfData,
                        size: size,
                        themeMode: theme,
                        showNominal: showNominal,
                      ),
                    ),
                    SizedBox(
                      width: 340,
                      child: HoldingShareCard(
                        data: holdData,
                        size: size,
                        themeMode: theme,
                        showNominal: showNominal,
                      ),
                    ),
                    SizedBox(
                      width: 340,
                      child: ShareDonutCard(
                        title: 'Alokasi per kategori',
                        data: catAlloc,
                        digits: 0,
                        centerLabel: 'kategori',
                        isAssetMode: false,
                        size: size,
                        themeMode: theme,
                        showNominal: showNominal,
                      ),
                    ),
                    SizedBox(
                      width: 340,
                      child: ShareDonutCard(
                        title: 'Alokasi per aset',
                        data: assetAlloc,
                        digits: 1,
                        centerLabel: 'aset',
                        isAssetMode: true,
                        size: size,
                        themeMode: theme,
                        showNominal: showNominal,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
          await tester.pump();
          expect(tester.takeException(), isNull);
        }
      }
    }

    expect(find.text('+62,50%'), findsOneWidget);
    expect(find.text('Sararia Portfolio'), findsNWidgets(4));
  });

  testWidgets('portfolio share sheet switches tabs, size, and nominal', (
    tester,
  ) async {
    final summary = PortfolioSummary.fromPositions(samplePositions, const []);
    final allTime = RangeReturn(
      amount: 27_540_000,
      percent: 41.88,
      series: [
        ReturnPoint(DateTime(2025), 0),
        ReturnPoint(DateTime(2026, 12), 41.88),
      ],
      points: const [],
    );

    String? savedName;
    var savedByteCount = 0;
    final fakeExporter = ShareImageExporter(
      shareFile: ({required filePath, sharePositionOrigin}) async =>
          const ShareResult('ok', ShareResultStatus.success),
      saveImageBytes: ({required bytes, required name}) async {
        savedName = name;
        savedByteCount = bytes.length;
      },
    );

    await tester.pumpWidget(
      _wrapApp(
        Builder(
          builder: (context) => ElevatedButton(
            onPressed: () => showPortfolioShareSheet(
              context,
              exporter: fakeExporter,
            ),
            child: const Text('Open'),
          ),
        ),
        overrides: [
          portfolioSummaryProvider.overrideWith((ref) async => summary),
          portfolioRangeReturnProvider(
            PortfolioChartRange.all,
          ).overrideWith((ref) async => allTime),
        ],
      ),
    );

    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();

    expect(find.text('Performa portofolio'), findsOneWidget);

    // Ganti ke ukuran Besar lalu nyalakan nominal.
    await tester.ensureVisible(find.text('Besar'));
    await tester.tap(find.text('Besar'));
    await tester.pumpAndSettle();
    expect(find.text('Lama investasi'), findsOneWidget);

    await tester.ensureVisible(find.byType(Switch));
    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    expect(find.text('Modal'), findsOneWidget);

    // Pindah ke tab Kategori dan Aset.
    await tester.ensureVisible(find.text('Kategori'));
    await tester.tap(find.text('Kategori'));
    await tester.pumpAndSettle();
    expect(find.text('Alokasi per kategori'), findsOneWidget);

    await tester.ensureVisible(find.text('Aset'));
    await tester.tap(find.text('Aset'));
    await tester.pumpAndSettle();
    expect(find.text('Alokasi per aset'), findsOneWidget);

    // Tombol Simpan dan Bagikan tampil berdampingan; Simpan mengekspor PNG.
    expect(find.text('Simpan'), findsOneWidget);
    expect(find.text('Bagikan'), findsOneWidget);
    await tester.ensureVisible(find.text('Simpan'));
    await tester.tap(find.text('Simpan'));
    await tester.pump();
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 200)),
    );
    await tester.pumpAndSettle();
    expect(savedName, 'sararia_allocation_asset_large');
    expect(savedByteCount, greaterThan(0));
    expect(find.text('Kartu disimpan ke galeri.'), findsOneWidget);
  });

  testWidgets(
    'category allocation card handles all 7 categories without overflow',
    (
      tester,
    ) async {
      final allCategoryPositions = [
        for (var i = 0; i < AssetCategory.values.length; i++)
          PortfolioPosition(
            asset: Asset(
              id: '$i',
              name: 'Asset $i',
              code: 'A$i',
              category: AssetCategory.values[i],
            ),
            holding: Holding(
              assetId: '$i',
              currentValue: (7 - i) * 10_000_000,
              lastUpdatedAt: asOf,
            ),
            allocationPercentage: 0,
          ),
      ];

      for (final size in ShareCardSize.values) {
        final data = buildCategoryAllocationShareData(
          positions: allCategoryPositions,
          size: size,
          now: asOf,
        );
        expect(data.totalCount, AssetCategory.values.length);
        expect(data.slices.length, size == ShareCardSize.small ? 5 : 6);
        expect(data.slices.last.isOthers, isTrue);

        await tester.pumpWidget(
          _wrapApp(
            SizedBox(
              width: 353,
              child: ShareDonutCard(
                title: 'Alokasi per kategori',
                data: data,
                digits: 0,
                centerLabel: 'kategori',
                isAssetMode: false,
                size: size,
                themeMode: ShareCardThemeMode.dark,
                showNominal: true,
              ),
            ),
          ),
        );
        await tester.pump();
        expect(tester.takeException(), isNull);
      }
    },
  );
}
