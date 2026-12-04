import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sararia_portfolio/core/database/app_database.dart';
import 'package:sararia_portfolio/features/market/data/models/market_quote.dart';
import 'package:sararia_portfolio/features/market/providers/market_providers.dart';
import 'package:sararia_portfolio/features/portfolio/data/market_valuation.dart';
import 'package:sararia_portfolio/features/portfolio/data/models/allocation_target.dart';
import 'package:sararia_portfolio/features/portfolio/data/models/asset.dart';
import 'package:sararia_portfolio/features/portfolio/data/models/asset_snapshot.dart';
import 'package:sararia_portfolio/features/portfolio/data/models/portfolio_position.dart';
import 'package:sararia_portfolio/features/portfolio/data/models/portfolio_return.dart';
import 'package:sararia_portfolio/features/portfolio/data/models/portfolio_snapshot.dart';
import 'package:sararia_portfolio/features/portfolio/data/models/portfolio_summary.dart';
import 'package:sararia_portfolio/features/portfolio/data/repository/asset_repository.dart';
import 'package:sararia_portfolio/features/portfolio/data/repository/drift_asset_repository.dart';
import 'package:sararia_portfolio/features/portfolio/data/repository/drift_portfolio_repository.dart';
import 'package:sararia_portfolio/features/portfolio/data/repository/portfolio_repository.dart';

/// Naik setiap kali data aset/portofolio ditulis. Semua provider baca
/// menonton ini, jadi layar ikut segar tanpa `invalidate` manual. Nilainya
/// angka yang terus naik karena `AsyncData(null)` berulang dianggap sama dan
/// tidak memicu rebuild.
final portfolioChangesProvider = StreamProvider<int>((ref) {
  var revision = 0;
  return ref.watch(portfolioRepositoryProvider).changes.map((_) => ++revision);
});

// ======================= MASTER ASET =======================

final assetRepositoryProvider = Provider<AssetRepository>((ref) {
  return DriftAssetRepository(ref.watch(appDatabaseProvider));
});

final assetListProvider = FutureProvider<List<Asset>>((ref) async {
  ref.watch(portfolioChangesProvider);
  final repository = ref.watch(assetRepositoryProvider);
  return repository.getAssets();
});

final FutureProviderFamily<Asset?, String> assetDetailProvider =
    FutureProvider.family<Asset?, String>((
      ref,
      assetId,
    ) async {
      ref.watch(portfolioChangesProvider);
      final repository = ref.watch(assetRepositoryProvider);
      return repository.getAssetById(assetId);
    });

// ======================= PORTOFOLIO ========================

final portfolioRepositoryProvider = Provider<PortfolioRepository>((ref) {
  return DriftPortfolioRepository(ref.watch(appDatabaseProvider));
});

/// Ringkasan portofolio dengan nilai holding mengikuti harga pasar (lihat
/// [positionListProvider]). Dirakit langsung dari posisi & target, tanpa
/// `getPortfolioSummary` repository yang hanya akan ditimpa nilai pasar.
final portfolioSummaryProvider = FutureProvider<PortfolioSummary>((ref) async {
  final positionsFuture = ref.watch(positionListProvider.future);
  final targetsFuture = ref.watch(allocationTargetProvider.future);
  return PortfolioSummary.fromPositions(
    await positionsFuture,
    await targetsFuture,
  );
});

/// Posisi hasil hitung ulang transaksi (nilai = harga manual atau harga
/// transaksi terakhir), belum memakai harga pasar.
final storedPositionListProvider = FutureProvider<List<PortfolioPosition>>((
  ref,
) async {
  ref.watch(portfolioChangesProvider);
  final repository = ref.watch(portfolioRepositoryProvider);
  return repository.getPositions();
});

/// Quote harga pasar holding yang dinilai pasar, plus kurs forex ke IDR
/// yang dibutuhkannya, per simbol. Memancarkan cache dulu supaya layar
/// langsung terisi (juga saat offline), lalu hasil fetch baru. Simbol yang
/// gagal di-fetch memakai cache-nya, atau dilewati bila tak ada cache.
/// `ref.invalidate` provider ini untuk mengambil ulang harga.
final holdingQuotesProvider = StreamProvider<HoldingQuotes>((
  ref,
) async* {
  // Kunci berupa string supaya provider hanya dibangun ulang saat daftar
  // simbol berubah, bukan setiap kali nilai holding ditulis.
  final symbolsKey = await ref.watch(
    storedPositionListProvider.selectAsync(
      (positions) =>
          (positions.map(marketValuationSymbolOf).nonNulls.toSet().toList()
                ..sort())
              .join(' '),
    ),
  );
  if (symbolsKey.isEmpty) {
    yield (quotes: const {}, freshSymbols: const {}, isFetching: false);
    return;
  }
  final symbols = symbolsKey.split(' ');
  final repository = ref.read(marketRepositoryProvider);

  Set<String> fxSymbolsOf(Map<String, MarketQuote> quotes) => {
    for (final symbol in symbols)
      if (quotes[symbol]?.currency.toUpperCase() case final currency?
          when currency != 'IDR')
        fxSymbolOf(currency),
  };

  Future<void> addCached(
    Map<String, MarketQuote> quotes,
    Iterable<String> symbols,
  ) async {
    for (final symbol in symbols) {
      if (await repository.getCachedQuote(symbol) case final quote?) {
        quotes[symbol] = quote;
      }
    }
  }

  final freshSymbols = <String>{};

  Future<void> addFresh(
    Map<String, MarketQuote> quotes,
    Iterable<String> symbols,
  ) async {
    await Future.wait([
      for (final symbol in symbols)
        repository
            .getQuote(symbol)
            .then<void>((result) {
              quotes[symbol] = result.quote;
              if (!result.isStale) {
                freshSymbols.add(symbol);
              }
            })
            .catchError((Object _) {}),
    ]);
  }

  final cached = <String, MarketQuote>{};
  await addCached(cached, symbols);
  await addCached(cached, fxSymbolsOf(cached));
  yield (
    quotes: Map.unmodifiable(cached),
    freshSymbols: const {},
    isFetching: true,
  );

  final fresh = {...cached};
  await addFresh(fresh, symbols);
  await addFresh(fresh, fxSymbolsOf(fresh));
  yield (
    quotes: Map.unmodifiable(fresh),
    freshSymbols: Set.unmodifiable(freshSymbols),
    isFetching: false,
  );
});

/// Quote per simbol dari [holdingQuotesProvider]. `freshSymbols` berisi
/// simbol yang harganya baru di-fetch; sisanya dari cache (bisa berminggu-
/// minggu saat offline). `isFetching` true selama harga baru masih
/// diambil dari Yahoo dan yang tampil masih cache.
typedef HoldingQuotes = ({
  Map<String, MarketQuote> quotes,
  Set<String> freshSymbols,
  bool isFetching,
});

/// True selama harga pasar holding sedang diambil dari Yahoo: saat aplikasi
/// dibuka dan setelah tarik-untuk-refresh. Dipakai untuk indikator progres.
final marketPricesUpdatingProvider = Provider<bool>((ref) {
  final value = ref.watch(holdingQuotesProvider);
  return value.isLoading || (value.valueOrNull?.isFetching ?? false);
});

/// Posisi portofolio; nilai saham, kripto, dan ETF yang punya simbol pasar
/// mengikuti harga pasar terkini (lihat `applyMarketPrices`). Tidak menunggu
/// harga: sebelum quote ada, nilai dari transaksi yang dipakai.
final positionListProvider = FutureProvider<List<PortfolioPosition>>((
  ref,
) async {
  final quotes = ref.watch(holdingQuotesProvider).valueOrNull?.quotes;
  final positions = await ref.watch(storedPositionListProvider.future);
  return applyMarketPrices(positions, quotes ?? const {});
});

final FutureProviderFamily<PortfolioPosition?, String> positionDetailProvider =
    FutureProvider.family<PortfolioPosition?, String>((
      ref,
      assetId,
    ) async {
      final positions = await ref.watch(positionListProvider.future);
      return positions.where((position) => position.id == assetId).firstOrNull;
    });

final portfolioHistoryProvider = FutureProvider<List<PortfolioSnapshot>>((
  ref,
) async {
  ref.watch(portfolioChangesProvider);
  final repository = ref.watch(portfolioRepositoryProvider);
  return repository.getPortfolioHistory();
});

final FutureProviderFamily<List<AssetSnapshot>, String> assetHistoryProvider =
    FutureProvider.family<List<AssetSnapshot>, String>(
      (ref, assetId) async {
        ref.watch(portfolioChangesProvider);
        final repository = ref.watch(portfolioRepositoryProvider);
        return repository.getAssetHistory(assetId);
      },
    );

final allocationTargetProvider = FutureProvider<List<AllocationTarget>>((
  ref,
) async {
  ref.watch(portfolioChangesProvider);
  final repository = ref.watch(portfolioRepositoryProvider);
  return repository.getAllocationTargets();
});

/// Menyimpan titik histori bulan ini dari posisi turunan (nilai pasar bila
/// ada). Dipasang sekali di `App`; menulis ulang bulan yang sama setiap kali
/// nilainya berubah, jadi titik terakhir selalu sama dengan Beranda.
final monthlySnapshotProvider = FutureProvider<void>((ref) async {
  final positions = await ref.watch(positionListProvider.future);
  if (positions.isEmpty) {
    return;
  }
  final totals = monthlySnapshotTotalsOf(positions);
  await ref
      .read(portfolioRepositoryProvider)
      .recordMonthlySnapshot(
        totalValue: totals.value,
        totalCost: totals.cost,
      );
});
