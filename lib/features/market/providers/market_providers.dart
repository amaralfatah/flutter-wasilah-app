import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:sararia_portfolio/core/database/app_database.dart';
import 'package:sararia_portfolio/core/errors/app_exceptions.dart';
import 'package:sararia_portfolio/features/market/data/asset_logo_repository.dart';
import 'package:sararia_portfolio/features/market/data/market_repository.dart';
import 'package:sararia_portfolio/features/market/data/models/chart_range.dart';
import 'package:sararia_portfolio/features/market/data/models/market_search_result.dart';
import 'package:sararia_portfolio/features/market/data/models/price_series.dart';
import 'package:sararia_portfolio/features/market/data/yahoo_finance_client.dart';
import 'package:sararia_portfolio/features/portfolio/domain/domain.dart'
    show DayPrice;

final httpClientProvider = Provider<http.Client>((ref) {
  final client = http.Client();
  ref.onDispose(client.close);
  return client;
});

final yahooFinanceClientProvider = Provider<YahooFinanceClient>((ref) {
  return YahooFinanceClient(ref.watch(httpClientProvider));
});

final marketRepositoryProvider = Provider<MarketRepository>((ref) {
  return MarketRepository(
    ref.watch(appDatabaseProvider),
    ref.watch(yahooFinanceClientProvider),
  );
});

/// Harga terkini + seri chart 1D. `autoDispose`: membuka ulang halaman
/// pasar memicu fetch baru; tidak ada polling/timer.
final AutoDisposeFutureProviderFamily<QuoteResult, String> marketQuoteProvider =
    FutureProvider.autoDispose.family<QuoteResult, String>((
      ref,
      symbol,
    ) async {
      final repository = ref.watch(marketRepositoryProvider);
      return repository.getQuote(symbol);
    });

/// Kurs 1 unit `currency` dalam IDR, lewat simbol forex Yahoo
/// (`USDIDR=X`, `EURIDR=X`, dst). `IDR` mengembalikan 1 tanpa fetch.
/// Memakai [marketQuoteProvider] sehingga kurs ikut ter-cache & tahan
/// offline seperti quote lain.
final AutoDisposeFutureProviderFamily<double, String> fxRateToIdrProvider =
    FutureProvider.autoDispose.family<double, String>((ref, currency) async {
      final normalized = currency.trim().toUpperCase();
      if (normalized.isEmpty || normalized == 'IDR') {
        return 1;
      }
      final result = await ref.watch(
        marketQuoteProvider('${normalized}IDR=X').future,
      );
      return result.quote.price;
    });

/// Hasil pencarian saham & kripto untuk `query`. Tidak di-cache ke
/// database: pencarian memang butuh koneksi internet.
final AutoDisposeFutureProviderFamily<List<MarketSearchResult>, String>
marketSearchProvider = FutureProvider.autoDispose
    .family<List<MarketSearchResult>, String>((ref, query) {
      return ref.watch(yahooFinanceClientProvider).search(query);
    });

final assetLogoRepositoryProvider = Provider<AssetLogoRepository>((ref) {
  return AssetLogoRepository(
    ref.watch(httpClientProvider),
    directory: getApplicationSupportDirectory,
  );
});

/// File logo untuk simbol pasar, atau `null` (pakai ikon kategori).
/// `autoDispose`: logo yang gagal diunduh saat offline dicoba lagi saat
/// layar dibuka berikutnya; logo yang sudah tersimpan dibaca dari file.
final AutoDisposeFutureProviderFamily<File?, String> assetLogoProvider =
    FutureProvider.autoDispose.family<File?, String>((ref, symbol) {
      return ref.watch(assetLogoRepositoryProvider).logoFor(symbol);
    });

typedef ChartArgs = ({String symbol, ChartRange range});

/// Chart untuk range apa pun. Untuk [ChartRange.oneDay], seri diambil dari
/// [marketQuoteProvider] (satu request menghasilkan quote + chart 1D)
/// alih-alih fetch ulang; bila quote sedang stale (offline), seri 1D tidak
/// tersedia dan provider ini melempar [MarketDataUnavailableException].
final AutoDisposeFutureProviderFamily<PriceSeries, ChartArgs>
priceChartProvider = FutureProvider.autoDispose.family<PriceSeries, ChartArgs>((
  ref,
  args,
) async {
  if (args.range == ChartRange.oneDay) {
    final quoteResult = await ref.watch(
      marketQuoteProvider(args.symbol).future,
    );
    final series = quoteResult.oneDaySeries;
    if (series == null) {
      throw const MarketDataUnavailableException();
    }
    return series;
  }

  final repository = ref.watch(marketRepositoryProvider);
  return repository.getChart(args.symbol, args.range);
});

typedef DailyClosesArgs = ({String symbol, DateTime from});

/// Harga penutupan harian dari `from` sampai kemarin (cache + celah dari
/// Yahoo). Titik hari ini tidak termasuk; pakai [marketQuoteProvider].
/// Tahan offline: gagal fetch mengembalikan isi cache.
final AutoDisposeFutureProviderFamily<List<DayPrice>, DailyClosesArgs>
dailyClosesProvider = FutureProvider.autoDispose
    .family<List<DayPrice>, DailyClosesArgs>((ref, args) {
      return ref
          .watch(marketRepositoryProvider)
          .getDailyCloses(args.symbol, from: args.from);
    });
