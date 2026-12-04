import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:sararia_portfolio/features/portfolio/data/models/asset.dart';
import 'package:sararia_portfolio/features/portfolio/data/models/holding.dart';
import 'package:sararia_portfolio/features/portfolio/data/models/portfolio_position.dart';
import 'package:sararia_portfolio/features/portfolio/data/models/portfolio_return.dart';
import 'package:sararia_portfolio/features/portfolio/data/models/portfolio_snapshot.dart';
import 'package:sararia_portfolio/features/portfolio/data/models/portfolio_summary.dart';
import 'package:sararia_portfolio/features/portfolio/data/models/time_weighted_return.dart';
import 'package:sararia_portfolio/features/share/data/share_card_formatters.dart';
import 'package:sararia_portfolio/features/share/data/share_card_models.dart';
import 'package:sararia_portfolio/l10n/app_localizations_en.dart';
import 'package:sararia_portfolio/l10n/app_localizations_id.dart';

void main() {
  const idLocale = Locale('id');
  const enLocale = Locale('en');

  PortfolioPosition makePosition({
    required String id,
    required String code,
    required String name,
    required AssetCategory category,
    required double currentValue,
    double? totalCost,
    double? quantity,
    double? avgBuyPrice,
  }) {
    return PortfolioPosition(
      asset: Asset(id: id, name: name, code: code, category: category),
      holding: Holding(
        assetId: id,
        currentValue: currentValue,
        totalCost: totalCost,
        quantity: quantity,
        avgBuyPrice: avgBuyPrice,
        lastUpdatedAt: DateTime(2026, 12, 3),
      ),
      allocationPercentage: 0,
    );
  }

  group('largestRemainderPercentages', () {
    test('sums to exact 100 for integer digits', () {
      final result = largestRemainderPercentages([77.2, 41.6, 29.7]);
      expect(result, [52, 28, 20]);
      expect(result.reduce((a, b) => a + b), 100);
    });

    test('sums to exact 100.0 for 1 decimal digit', () {
      final result = largestRemainderPercentages(
        [39.2, 38, 30.1, 24, 11.5, 5.7],
        digits: 1,
      );
      expect(result, [26.4, 25.6, 20.3, 16.2, 7.7, 3.8]);
      final sum = (result.reduce((a, b) => a + b) * 10).round() / 10;
      expect(sum, 100.0);
    });
  });

  group('share_card_formatters', () {
    test('formats signed return percentages with zero-sign guard', () {
      expect(formatShareReturnPercent(62.5, idLocale), '+62,5%');
      expect(formatShareReturnPercent(62.5, enLocale), '+62.5%');
      expect(
        formatShareReturnPercent(-8.6, idLocale),
        '${shareMinusSign}8,6%',
      );
      expect(formatShareReturnPercent(-0.04, idLocale), '0,0%');
      expect(formatShareReturnPercent(0.04, enLocale), '0.0%');
    });

    test('formats compact IDR for ID and EN locales', () {
      expect(
        formatShareCompactIdr(57_100_000, idLocale, signed: true),
        '+Rp57,1 jt',
      );
      expect(
        formatShareCompactIdr(57_100_000, enLocale, signed: true),
        '+Rp57.1M',
      );
      expect(formatShareCompactIdr(130_000_000, idLocale), 'Rp130 jt');
      expect(formatShareCompactIdr(130_000_000, enLocale), 'Rp130M');
      expect(
        formatShareCompactIdr(130_000_000, idLocale, fixed: true),
        'Rp130,0 jt',
      );
      expect(
        formatShareCompactIdr(-11_200_000, idLocale, signed: true),
        '${shareMinusSign}Rp11,2 jt',
      );
      expect(formatShareCompactIdr(1_250_000_000, idLocale), 'Rp1,3 M');
      expect(formatShareCompactIdr(1_250_000_000, enLocale), 'Rp1.3B');
    });

    test('formats footer date, month-year, and duration', () {
      final date = DateTime(2026, 12, 3);
      expect(formatShareFooterDate(date, idLocale), '3 Des 2026');
      expect(formatShareFooterDate(date, enLocale), 'Dec 3, 2026');
      expect(formatShareMonthYear(DateTime(2023, 3), idLocale), 'Mar 2023');
      expect(formatShareMonthYear(DateTime(2025, 10), idLocale), 'Okt 2025');
      expect(formatShareMonthYear(DateTime(2025, 10), enLocale), 'Oct 2025');

      expect(
        formatShareDuration(
          DateTime(2023, 3, 3),
          DateTime(2026, 12, 3),
          AppLocalizationsId(),
        ),
        '3 thn 9 bln',
      );
      expect(
        formatShareDuration(
          DateTime(2023, 3, 3),
          DateTime(2026, 12, 3),
          AppLocalizationsEn(),
        ),
        '3y 9m',
      );
    });
  });

  group('share_card_models builders', () {
    test(
      'series memakai return sederhana per snapshot dan berujung di live',
      () {
        final history = [
          PortfolioSnapshot(
            id: '1',
            totalValue: 100_000_000,
            totalCost: 100_000_000,
            recordedAt: DateTime(2025),
          ),
          PortfolioSnapshot(
            id: '2',
            totalValue: 160_000_000,
            totalCost: 150_000_000,
            recordedAt: DateTime(2025, 2),
          ),
          PortfolioSnapshot(
            id: '3',
            totalValue: 999,
            recordedAt: DateTime(2025, 3),
          ),
        ];

        final series = buildPortfolioReturnSeries(history, liveReturnPct: 28);
        expect(series.length, 3);
        expect(series[0], 0);
        expect(series[1], closeTo(6.6666667, 1e-6));
        expect(series.last, 28);
        expect(
          buildPortfolioReturnSeries(const [], liveReturnPct: 5),
          [0, 5],
        );
      },
    );

    test(
      'kartu performa sama dengan angka Beranda (TWR != return sederhana)',
      () {
        final positions = [
          makePosition(
            id: '1',
            code: 'CASH',
            name: 'Kas',
            category: AssetCategory.cash,
            currentValue: 20_000_000,
            totalCost: 20_000_000,
          ),
          makePosition(
            id: '2',
            code: 'BMRI',
            name: 'Bank Mandiri',
            category: AssetCategory.stock,
            currentValue: 60_000_000,
            totalCost: 40_000_000,
          ),
          makePosition(
            id: '3',
            code: 'OLD',
            name: 'Arsip',
            category: AssetCategory.stock,
            currentValue: 0,
            totalCost: 5_000_000,
          ),
        ];
        // Histori dengan top-up modal: TWR berbeda dari return sederhana.
        final history = [
          PortfolioSnapshot(
            id: '1',
            totalValue: 50_000_000,
            totalCost: 50_000_000,
            recordedAt: DateTime(2026),
          ),
          PortfolioSnapshot(
            id: '2',
            totalValue: 90_000_000,
            totalCost: 60_000_000,
            recordedAt: DateTime(2026, 6),
          ),
        ];
        final summary = PortfolioSummary.fromPositions(positions, const []);
        final data = buildPerformanceShareData(
          summary: summary,
          history: history,
          now: DateTime(2026, 12, 3),
        );

        final expected = totalPortfolioReturn(activePositionsOf(positions))!;
        expect(expected.percentage, closeTo(33.3333333, 1e-6));
        expect(
          timeWeightedReturn(history)!.cumulative,
          isNot(closeTo(expected.percentage!, 1)),
        );
        expect(data.returnPercentage, closeTo(expected.percentage!, 1e-9));
        expect(data.profitLoss, 20_000_000);
        expect(data.totalValue, 80_000_000);
        expect(data.activeAssetCount, 2);
        // Modal tanpa kas.
        expect(data.totalCost, 40_000_000);
        expect(data.series.last, closeTo(data.returnPercentage, 1e-9));
      },
    );

    test('allocation by asset keeps identical weights across small/large', () {
      final positions = [
        makePosition(
          id: '1',
          code: 'BMRI',
          name: 'Bank Mandiri',
          category: AssetCategory.stock,
          currentValue: 39_200_000,
          totalCost: 27_760_000,
          quantity: 5422,
          avgBuyPrice: 5120,
        ),
        makePosition(
          id: '2',
          code: 'BBCA',
          name: 'Bank BCA',
          category: AssetCategory.stock,
          currentValue: 38_000_000,
        ),
        makePosition(
          id: '3',
          code: 'BTC',
          name: 'Bitcoin',
          category: AssetCategory.crypto,
          currentValue: 30_100_000,
        ),
        makePosition(
          id: '4',
          code: 'EMAS',
          name: 'Emas Antam',
          category: AssetCategory.preciousMetal,
          currentValue: 24_000_000,
        ),
        makePosition(
          id: '5',
          code: 'ETH',
          name: 'Ethereum',
          category: AssetCategory.crypto,
          currentValue: 11_500_000,
        ),
        makePosition(
          id: '6',
          code: 'PERAK',
          name: 'Perak',
          category: AssetCategory.preciousMetal,
          currentValue: 5_700_000,
        ),
      ];

      final now = DateTime(2026, 12, 3);
      final small = buildAssetAllocationShareData(
        positions: positions,
        size: ShareCardSize.small,
        now: now,
      );
      final large = buildAssetAllocationShareData(
        positions: positions,
        size: ShareCardSize.large,
        now: now,
      );
      final holding = buildHoldingShareData(
        position: positions.first,
        allPositions: positions,
        history: const [],
        now: now,
      );

      expect(small.slices.length, 5);
      expect(small.slices.last.isOthers, isTrue);
      expect(small.slices.last.othersCount, 2);
      expect(small.slices.last.percentage, 11.5);

      expect(large.slices.length, 6);
      expect(large.slices.last.isOthers, isFalse);

      // Porsi BMRI identik di Small, Large, dan kartu Return Satu Aset.
      expect(small.slices.first.percentage, 26.4);
      expect(large.slices.first.percentage, 26.4);
      expect(holding.weightPercentage, 26.4);
    });

    test('allocation by asset merges all cash into one slice', () {
      final positions = [
        makePosition(
          id: '1',
          code: 'BBCA',
          name: 'Bank BCA',
          category: AssetCategory.stock,
          currentValue: 50_000_000,
        ),
        makePosition(
          id: '2',
          code: 'RDN',
          name: 'RDN Stockbit',
          category: AssetCategory.cash,
          currentValue: 20_000_000,
        ),
        makePosition(
          id: '3',
          code: 'TAB',
          name: 'Tabungan',
          category: AssetCategory.cash,
          currentValue: 30_000_000,
        ),
      ];
      final now = DateTime(2026, 12, 4);

      final data = buildAssetAllocationShareData(
        positions: positions,
        size: ShareCardSize.large,
        now: now,
      );
      final holding = buildHoldingShareData(
        position: positions.first,
        allPositions: positions,
        history: const [],
        now: now,
      );

      expect(data.totalCount, 2);
      expect(data.slices.length, 2);
      final cash = data.slices.singleWhere((slice) => slice.isCashGroup);
      expect(cash.amount, 50_000_000);
      expect(cash.percentage, 50);
      expect(data.slices.where((s) => s.label == 'RDN'), isEmpty);
      expect(holding.weightPercentage, 50);
    });

    test('buildPerformanceShareData identifies top non-cash gainer', () {
      final positions = [
        makePosition(
          id: '1',
          code: 'CASH',
          name: 'Kas',
          category: AssetCategory.cash,
          currentValue: 20_000_000,
          totalCost: 10_000_000,
        ),
        makePosition(
          id: '2',
          code: 'BMRI',
          name: 'Bank Mandiri',
          category: AssetCategory.stock,
          currentValue: 40_000_000,
          totalCost: 30_000_000,
        ),
        makePosition(
          id: '3',
          code: 'BTC',
          name: 'Bitcoin',
          category: AssetCategory.crypto,
          currentValue: 60_000_000,
          totalCost: 30_000_000,
        ),
      ];
      final summary = PortfolioSummary.fromPositions(positions, const []);
      final data = buildPerformanceShareData(
        summary: summary,
        history: const [],
        now: DateTime(2026, 12, 3),
      );
      expect(data.activeAssetCount, 3);
      expect(data.topGainerCode, 'BTC');
    });
  });
}
