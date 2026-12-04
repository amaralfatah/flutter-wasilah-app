import 'dart:math' as math;

import 'package:sararia_portfolio/features/portfolio/data/models/asset.dart';
import 'package:sararia_portfolio/features/portfolio/data/models/asset_snapshot.dart';
import 'package:sararia_portfolio/features/portfolio/data/models/portfolio_position.dart';
import 'package:sararia_portfolio/features/portfolio/data/models/portfolio_return.dart';
import 'package:sararia_portfolio/features/portfolio/data/models/portfolio_snapshot.dart';
import 'package:sararia_portfolio/features/portfolio/data/models/portfolio_summary.dart';
import 'package:sararia_portfolio/features/portfolio/data/models/value_snapshot.dart';

enum ShareCardKind {
  performance,
  holding,
  allocationByCategory,
  allocationByAsset,
}

enum ShareCardSize {
  small(16 / 10),
  // Mengikuti kartu share Binance Futures (file asli 934×1280 ≈ 0,73).
  large(73 / 100);

  const ShareCardSize(this.aspectRatio);

  final double aspectRatio;
}

enum ShareCardThemeMode { dark, light }

/// Data siap render untuk kartu **Performa Portofolio**.
class PerformanceShareData {
  const PerformanceShareData({
    required this.returnPercentage,
    required this.series,
    required this.activeAssetCount,
    required this.totalValue,
    required this.asOf,
    this.totalCost,
    this.profitLoss,
    this.startedAt,
    this.topGainerCode,
  });

  final double returnPercentage;
  final List<double> series;
  final int activeAssetCount;
  final double totalValue;
  final double? totalCost;
  final double? profitLoss;
  final DateTime? startedAt;
  final String? topGainerCode;
  final DateTime asOf;
}

/// Data siap render untuk kartu **Return Satu Aset**.
class HoldingShareData {
  const HoldingShareData({
    required this.code,
    required this.name,
    required this.category,
    required this.returnPercentage,
    required this.series,
    required this.currentValue,
    required this.weightPercentage,
    required this.asOf,
    this.profitLoss,
    this.totalCost,
    this.avgBuyPrice,
    this.currentUnitPrice,
    this.priceCurrency = 'IDR',
    this.firstBoughtAt,
  });

  final String code;
  final String name;
  final AssetCategory category;
  final double returnPercentage;
  final List<double> series;
  final double currentValue;
  final double weightPercentage;
  final double? profitLoss;
  final double? totalCost;
  final double? avgBuyPrice;
  final double? currentUnitPrice;
  final String priceCurrency;
  final DateTime? firstBoughtAt;
  final DateTime asOf;
}

/// Satu irisan pada kartu donat alokasi (kategori atau aset).
class AllocationSlice {
  const AllocationSlice({
    required this.label,
    required this.amount,
    required this.percentage,
    this.subtitle,
    this.category,
    this.colorCategory,
    this.shade = 0,
    this.isOthers = false,
    this.othersCount = 0,
    this.isCashGroup = false,
  });

  final String label;
  final String? subtitle;
  final double amount;
  final double percentage;

  /// Kategori irisan pada kartu Alokasi per Kategori (label & warna).
  final AssetCategory? category;

  /// Kategori asal warna irisan pada kartu Alokasi per Aset, tanpa mengubah
  /// labelnya: aset selalu memakai rona kategorinya agar warna kedua kartu
  /// konsisten.
  final AssetCategory? colorCategory;

  /// Urutan aset di dalam kategori yang sama (0 = terbesar); dipakai untuk
  /// gradasi terang-gelap supaya aset sekategori tetap bisa dibedakan.
  final int shade;
  final bool isOthers;
  final int othersCount;

  /// Irisan gabungan semua aset kas; labelnya "Kas" sesuai bahasa aplikasi.
  final bool isCashGroup;
}

/// Satu baris alokasi per aset: aset non-kas tampil sendiri-sendiri,
/// sedangkan semua aset kas digabung menjadi satu baris (`position` null).
typedef _AssetAllocationEntry = ({PortfolioPosition? position, double amount});

/// Aset aktif (nilai > 0) untuk alokasi per aset, dengan kas digabung jadi
/// satu. Dipakai kartu Alokasi per Aset dan Porsi di kartu Return Satu Aset
/// agar persennya identik.
List<_AssetAllocationEntry> _assetAllocationEntries(
  List<PortfolioPosition> positions,
) {
  final entries = <_AssetAllocationEntry>[];
  var cashTotal = 0.0;
  var hasCash = false;
  for (final position in positions) {
    if (position.currentValue <= 0) {
      continue;
    }
    if (position.category == AssetCategory.cash) {
      cashTotal += position.currentValue;
      hasCash = true;
    } else {
      entries.add((position: position, amount: position.currentValue));
    }
  }
  if (hasCash) {
    entries.add((position: null, amount: cashTotal));
  }
  return entries;
}

/// Data siap render untuk kartu **Alokasi per Kategori** atau **Alokasi per
/// Aset**.
class AllocationShareData {
  const AllocationShareData({
    required this.totalCount,
    required this.slices,
    required this.asOf,
  });

  final int totalCount;
  final List<AllocationSlice> slices;
  final DateTime asOf;
}

/// Pembulatan persentase dengan metode sisa terbesar (*Largest Remainder*),
/// agar totalnya selalu tepat 100 pada ketelitian [digits] desimal.
List<double> largestRemainderPercentages(
  List<double> amounts, {
  int digits = 0,
}) {
  if (amounts.isEmpty) {
    return const [];
  }
  final total = amounts.fold<double>(0, (sum, value) => sum + value);
  if (total <= 0) {
    return List<double>.filled(amounts.length, 0);
  }

  final factor = math.pow(10, digits).toInt();
  final raw = [for (final amount in amounts) (amount / total) * 100 * factor];
  final floored = [for (final value in raw) value.floor()];
  var remainder = (100 * factor) - floored.fold<int>(0, (a, b) => a + b);

  final order = List<int>.generate(amounts.length, (i) => i)
    ..sort((a, b) => (raw[b] - floored[b]).compareTo(raw[a] - floored[a]));

  for (final index in order) {
    if (remainder <= 0) {
      break;
    }
    floored[index] += 1;
    remainder -= 1;
  }

  return [for (final value in floored) value / factor];
}

/// Deret kurva return sederhana (dalam persen) portofolio dari histori
/// snapshot: `(nilai - modal) / modal * 100`. Snapshot tanpa modal (atau
/// modal <= 0) dilewati. Titik live [liveReturnPct] ditambahkan di ujung bila
/// berbeda dari titik terakhir, sehingga ujung kurva sama dengan angka utama
/// di kartu. Kurang dari 2 titik jatuh ke `[0, liveReturnPct]`.
List<double> buildPortfolioReturnSeries(
  List<ValueSnapshot> history, {
  required double liveReturnPct,
}) {
  final sorted = [...history]
    ..sort((a, b) => a.recordedAt.compareTo(b.recordedAt));

  final points = <double>[];
  for (final snapshot in sorted) {
    final cost = snapshot.totalCost;
    if (cost != null && cost > 0) {
      points.add(((snapshot.totalValue - cost) / cost) * 100);
    }
  }

  if (points.isNotEmpty && (points.last - liveReturnPct).abs() > 0.05) {
    points.add(liveReturnPct);
  }
  if (points.length < 2) {
    return [0, liveReturnPct];
  }
  return points;
}

/// Deret kurva return (dalam persen) untuk satu aset dari histori snapshot-nya.
List<double> buildHoldingReturnSeries(
  List<AssetSnapshot> history, {
  double? liveReturnPct,
}) {
  final sorted = [...history]
    ..sort((a, b) => a.recordedAt.compareTo(b.recordedAt));

  final points = <double>[];
  for (final snapshot in sorted) {
    final cost = snapshot.totalCost;
    if (cost != null && cost > 0) {
      points.add(((snapshot.totalValue - cost) / cost) * 100);
    }
  }

  if (points.isEmpty && sorted.length >= 2) {
    final firstValue = sorted.first.totalValue;
    if (firstValue > 0) {
      for (final snapshot in sorted) {
        points.add(((snapshot.totalValue - firstValue) / firstValue) * 100);
      }
    }
  }

  if (liveReturnPct != null) {
    if (points.isEmpty) {
      return [0, liveReturnPct];
    }
    if ((points.last - liveReturnPct).abs() > 0.05) {
      return [...points, liveReturnPct];
    }
  }

  if (points.length == 1) {
    return [0, points.first];
  }
  return points;
}

PerformanceShareData buildPerformanceShareData({
  required PortfolioSummary summary,
  required List<PortfolioSnapshot> history,
  required DateTime now,
}) {
  // Sama persis dengan kartu ringkasan Beranda: aset aktif, nilai total,
  // dan return dihitung lewat fungsi yang sama (bukan TWR).
  final active = activePositionsOf(summary.positions);
  final totalValue = summary.totalValue;
  final portfolioReturn = totalPortfolioReturn(active);
  final returnPct = portfolioReturn?.percentage ?? 0.0;
  final profitLoss = portfolioReturn?.amount;
  // Modal yang ditampilkan: tanpa kas, seperti di Beranda.
  final totalCost = investedCapitalOf(active);

  final series = buildPortfolioReturnSeries(history, liveReturnPct: returnPct);

  DateTime? startedAt;
  if (history.isNotEmpty) {
    startedAt = history
        .map((item) => item.recordedAt)
        .reduce((a, b) => a.isBefore(b) ? a : b);
  } else if (active.isNotEmpty) {
    final validDates = active
        .map((position) => position.lastUpdatedAt)
        .where((date) => date.millisecondsSinceEpoch > 0)
        .toList(growable: false);
    if (validDates.isNotEmpty) {
      startedAt = validDates.reduce((a, b) => a.isBefore(b) ? a : b);
    }
  }

  // Aset non-kas dengan persentase return tertinggi.
  PortfolioPosition? topGainer;
  for (final position in active) {
    if (position.category == AssetCategory.cash) {
      continue;
    }
    final pct = position.profitLossPercentage;
    if (pct == null) {
      continue;
    }
    if (topGainer == null || pct > (topGainer.profitLossPercentage ?? -1e18)) {
      topGainer = position;
    }
  }

  return PerformanceShareData(
    returnPercentage: returnPct,
    series: series,
    activeAssetCount: active.length,
    totalValue: totalValue,
    totalCost: totalCost,
    profitLoss: profitLoss,
    startedAt: startedAt,
    topGainerCode: topGainer?.code,
    asOf: now,
  );
}

HoldingShareData buildHoldingShareData({
  required PortfolioPosition position,
  required List<PortfolioPosition> allPositions,
  required List<AssetSnapshot> history,
  required DateTime now,
  double? liveUnitPrice,
  String? livePriceCurrency,
  double? usdToIdrRate,
}) {
  final entries = _assetAllocationEntries(allPositions);
  final weights = largestRemainderPercentages(
    [for (final entry in entries) entry.amount],
    digits: 1,
  );
  final positionIndex = entries.indexWhere(
    (entry) => entry.position?.id == position.id,
  );
  final weightPct = positionIndex >= 0
      ? weights[positionIndex]
      : position.allocationPercentage;

  final returnPct = position.profitLossPercentage ?? 0.0;
  final series = buildHoldingReturnSeries(history, liveReturnPct: returnPct);

  DateTime? firstBoughtAt;
  if (history.isNotEmpty) {
    firstBoughtAt = history
        .map((item) => item.recordedAt)
        .reduce((a, b) => a.isBefore(b) ? a : b);
  } else if (position.lastUpdatedAt.millisecondsSinceEpoch > 0) {
    firstBoughtAt = position.lastUpdatedAt;
  }

  // Samakan mata uang harga rata-rata dan harga kini.
  final currency = position.effectivePriceCurrency.toUpperCase();
  final quantity = position.quantity;
  final avgBuyPrice = position.avgBuyPrice;
  double? currentUnitPrice;
  if (liveUnitPrice != null &&
      livePriceCurrency != null &&
      livePriceCurrency.toUpperCase() == currency) {
    currentUnitPrice = liveUnitPrice;
  } else if (quantity != null && quantity > 0) {
    final idrPerUnit = position.currentValue / quantity;
    if (currency == 'USD' && usdToIdrRate != null && usdToIdrRate > 0) {
      currentUnitPrice = idrPerUnit / usdToIdrRate;
    } else if (currency == 'IDR') {
      currentUnitPrice = idrPerUnit;
    }
  }

  return HoldingShareData(
    code: position.code,
    name: position.name,
    category: position.category,
    returnPercentage: returnPct,
    series: series,
    currentValue: position.currentValue,
    weightPercentage: weightPct,
    profitLoss: position.profitLoss,
    totalCost: position.totalCost,
    avgBuyPrice: avgBuyPrice,
    currentUnitPrice: currentUnitPrice,
    priceCurrency: currency,
    firstBoughtAt: firstBoughtAt,
    asOf: now,
  );
}

AllocationShareData buildCategoryAllocationShareData({
  required List<PortfolioPosition> positions,
  required DateTime now,
  ShareCardSize size = ShareCardSize.large,
}) {
  final active = positions
      .where((position) => position.currentValue > 0)
      .toList(growable: false);

  final totalsByCategory = <AssetCategory, double>{};
  for (final position in active) {
    totalsByCategory.update(
      position.category,
      (sum) => sum + position.currentValue,
      ifAbsent: () => position.currentValue,
    );
  }

  final entries = totalsByCategory.entries.toList()
    ..sort((a, b) => b.value.compareTo(a.value));
  final percentages = largestRemainderPercentages([
    for (final entry in entries) entry.value,
  ]);

  final maxRows = size == ShareCardSize.small ? 5 : 6;
  final takeCount = entries.length > maxRows ? maxRows - 1 : entries.length;

  final slices = <AllocationSlice>[
    for (var i = 0; i < takeCount; i++)
      AllocationSlice(
        label: entries[i].key.label,
        amount: entries[i].value,
        percentage: percentages[i],
        category: entries[i].key,
      ),
  ];

  if (entries.length > takeCount) {
    var restAmount = 0.0;
    var restPct = 0.0;
    for (var i = takeCount; i < entries.length; i++) {
      restAmount += entries[i].value;
      restPct += percentages[i];
    }
    slices.add(
      AllocationSlice(
        label: '',
        amount: restAmount,
        percentage: restPct,
        isOthers: true,
        othersCount: entries.length - takeCount,
      ),
    );
  }

  return AllocationShareData(
    totalCount: entries.length,
    slices: slices,
    asOf: now,
  );
}

/// Semua aset kas digabung jadi satu baris "Kas". Persen dihitung dari
/// seluruh aset aktif terlebih dahulu (ketelitian 1 desimal), baru
/// dikelompokkan ke "Lainnya (N)" agar angka Kecil dan Besar serta Porsi di
/// kartu Return Satu Aset selalu identik.
AllocationShareData buildAssetAllocationShareData({
  required List<PortfolioPosition> positions,
  required ShareCardSize size,
  required DateTime now,
}) {
  final active = _assetAllocationEntries(positions);
  if (active.isEmpty) {
    return AllocationShareData(totalCount: 0, slices: const [], asOf: now);
  }

  final percentages = largestRemainderPercentages(
    [for (final entry in active) entry.amount],
    digits: 1,
  );

  final indexed = [
    for (var i = 0; i < active.length; i++)
      (entry: active[i], percentage: percentages[i]),
  ]..sort((a, b) => b.entry.amount.compareTo(a.entry.amount));

  final maxRows = size == ShareCardSize.small ? 5 : 6;
  final takeCount = indexed.length > maxRows ? maxRows - 1 : indexed.length;
  final shown = indexed.take(takeCount).toList(growable: false);
  final rest = indexed.skip(takeCount).toList(growable: false);

  // Warna aset mengikuti warna kategorinya (sama dengan kartu Alokasi per
  // Kategori). Aset kedua, ketiga, dst. dalam kategori yang sama memakai
  // gradasi dari warna itu.
  final shadeCounter = <AssetCategory, int>{};
  int nextShade(AssetCategory category) {
    final shade = shadeCounter[category] ?? 0;
    shadeCounter[category] = shade + 1;
    return shade;
  }

  final slices = <AllocationSlice>[
    for (final item in shown)
      switch (item.entry.position) {
        final position? => AllocationSlice(
          label: position.code,
          subtitle: position.name == position.code ? null : position.name,
          amount: item.entry.amount,
          percentage: item.percentage,
          colorCategory: position.category,
          shade: nextShade(position.category),
        ),
        null => AllocationSlice(
          label: AssetCategory.cash.label,
          amount: item.entry.amount,
          percentage: item.percentage,
          colorCategory: AssetCategory.cash,
          isCashGroup: true,
        ),
      },
  ];

  if (rest.isNotEmpty) {
    final restAmount = rest.fold<double>(
      0,
      (sum, item) => sum + item.entry.amount,
    );
    final restPct =
        (rest.fold<double>(0, (sum, item) => sum + item.percentage) * 10)
            .round() /
        10;
    slices.add(
      AllocationSlice(
        label: '',
        amount: restAmount,
        percentage: restPct,
        isOthers: true,
        othersCount: rest.length,
      ),
    );
  }

  return AllocationShareData(
    totalCount: active.length,
    slices: slices,
    asOf: now,
  );
}
