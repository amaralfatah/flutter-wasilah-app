import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sararia_portfolio/core/errors/app_exceptions.dart';
import 'package:sararia_portfolio/features/market/data/market_repository.dart';
import 'package:sararia_portfolio/features/market/data/models/chart_range.dart';
import 'package:sararia_portfolio/features/market/data/models/market_quote.dart';
import 'package:sararia_portfolio/features/market/data/models/price_series.dart';
import 'package:sararia_portfolio/features/market/providers/market_providers.dart';
import 'package:sararia_portfolio/features/portfolio/data/models/asset.dart';
import 'package:sararia_portfolio/features/portfolio/domain/domain.dart'
    show DayPrice;
import 'package:sararia_portfolio/features/portfolio/providers/portfolio_providers.dart';

import '../../../helpers/mock_portfolio_repository.dart';

void main() {
  late MockPortfolioRepository repository;
  late _FakeMarketRepository market;
  late ProviderContainer container;

  setUp(() async {
    repository = MockPortfolioRepository(simulatedDelay: Duration.zero);
    await repository.createAsset(
      const Asset(
        id: 'spy',
        name: 'S&P 500',
        code: 'SPY',
        category: AssetCategory.indexEtf,
        marketSymbol: 'SPY',
      ),
    );
    await repository.updateAssetValue(
      assetId: 'spy',
      totalValue: 9000000,
      recordedAt: DateTime(2026, 9),
      quantity: 1,
    );
    market = _FakeMarketRepository();
    container = ProviderContainer(
      overrides: [
        portfolioRepositoryProvider.overrideWithValue(repository),
        assetRepositoryProvider.overrideWithValue(repository),
        marketRepositoryProvider.overrideWithValue(market),
      ],
    );
    addTearDown(container.dispose);
  });

  Future<double> spyValue() async {
    final positions = await container.read(positionListProvider.future);
    return positions
        .firstWhere((position) => position.id == 'spy')
        .currentValue;
  }

  test('shows cached prices first, then fresh prices', () async {
    market
      ..cached['SPY'] = _quote('SPY', 500, 'USD')
      ..cached['USDIDR=X'] = _quote('USDIDR=X', 15000, 'IDR')
      ..fresh['SPY'] = _quote('SPY', 600, 'USD')
      ..fresh['USDIDR=X'] = _quote('USDIDR=X', 16000, 'IDR');
    final subscription = container.listen(positionListProvider, (_, _) {});
    addTearDown(subscription.close);

    await container.read(holdingQuotesProvider.future);
    expect(await spyValue(), 500 * 15000);

    await pumpEventQueue();
    expect(await spyValue(), 600 * 16000);
    final summary = await container.read(portfolioSummaryProvider.future);
    expect(
      summary.totalValue,
      summary.positions.fold<double>(0, (sum, item) => sum + item.currentValue),
    );
  });

  test('offline without cache keeps the recorded value', () async {
    final subscription = container.listen(positionListProvider, (_, _) {});
    addTearDown(subscription.close);
    await pumpEventQueue();

    expect(await spyValue(), 9000000);
  });

  test(
    'the monthly snapshot follows the market value, once per month',
    () async {
      market
        ..fresh['SPY'] = _quote('SPY', 600, 'USD')
        ..fresh['USDIDR=X'] = _quote('USDIDR=X', 16000, 'IDR');
      final subscription = container.listen(monthlySnapshotProvider, (_, _) {});
      addTearDown(subscription.close);
      await pumpEventQueue();
      await container.read(monthlySnapshotProvider.future);
      await pumpEventQueue();

      final history = await repository.getPortfolioHistory();
      final thisMonth = history.where(
        (snapshot) =>
            snapshot.recordedAt.year == DateTime.now().year &&
            snapshot.recordedAt.month == DateTime.now().month,
      );
      expect(thisMonth, hasLength(1));
      final positions = await container.read(positionListProvider.future);
      expect(await spyValue(), 600 * 16000);
      expect(
        thisMonth.single.totalValue,
        positions.fold<double>(0, (sum, item) => sum + item.currentValue),
      );
    },
  );
}

MarketQuote _quote(String symbol, double price, String currency) => MarketQuote(
  symbol: symbol,
  currency: currency,
  price: price,
  marketTime: DateTime(2026, 10, 2, 16),
  fetchedAt: DateTime(2026, 10, 2, 16),
);

class _FakeMarketRepository implements MarketRepository {
  final Map<String, MarketQuote> cached = {};
  final Map<String, MarketQuote> fresh = {};

  /// Simbol yang [getQuote]-nya jatuh ke cache (`isStale: true`).
  final Set<String> staleSymbols = {};

  @override
  Future<List<DayPrice>> getDailyCloses(
    String symbol, {
    required DateTime from,
  }) async => const [];

  @override
  Future<MarketQuote?> getCachedQuote(String symbol) async => cached[symbol];

  @override
  Future<QuoteResult> getQuote(String symbol) async {
    final quote = fresh[symbol];
    if (quote == null) {
      throw const MarketDataUnavailableException();
    }
    return (
      quote: quote,
      oneDaySeries: null,
      isStale: staleSymbols.contains(symbol),
    );
  }

  @override
  Future<PriceSeries> getChart(String symbol, ChartRange range) =>
      throw UnimplementedError();
}
