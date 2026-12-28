import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:sararia_portfolio/core/errors/app_exceptions.dart';
import 'package:sararia_portfolio/core/router/route_names.dart';
import 'package:sararia_portfolio/core/theme/app_spacing.dart';
import 'package:sararia_portfolio/features/market/data/market_repository.dart';
import 'package:sararia_portfolio/features/market/data/models/chart_range.dart';
import 'package:sararia_portfolio/features/market/data/models/market_quote.dart';
import 'package:sararia_portfolio/features/market/data/models/price_series.dart';
import 'package:sararia_portfolio/features/market/presentation/chart_math.dart';
import 'package:sararia_portfolio/features/market/presentation/widgets/chart_range_tabs.dart';
import 'package:sararia_portfolio/features/market/presentation/widgets/market_quote_header.dart';
import 'package:sararia_portfolio/features/market/presentation/widgets/market_stats_grid.dart';
import 'package:sararia_portfolio/features/market/presentation/widgets/price_line_chart.dart';
import 'package:sararia_portfolio/features/market/providers/market_providers.dart';
import 'package:sararia_portfolio/features/portfolio/data/models/asset.dart';
import 'package:sararia_portfolio/features/portfolio/providers/portfolio_providers.dart';
import 'package:sararia_portfolio/l10n/l10n_extensions.dart';
import 'package:sararia_portfolio/shared/widgets/app_empty_state.dart';
import 'package:sararia_portfolio/shared/widgets/app_error_view.dart';
import 'package:sararia_portfolio/shared/widgets/app_loading.dart';
import 'package:sararia_portfolio/shared/widgets/line_chart/line_chart_base.dart';
import 'package:sararia_portfolio/shared/widgets/line_icon.dart';
import 'package:sararia_portfolio/shared/widgets/refreshable_page_body.dart';
import 'package:sararia_portfolio/shared/widgets/share_button.dart';

/// Halaman Detail Pasar ala Stockbit: harga, perubahan, dan chart Yahoo
/// Finance untuk simbol pasar sebuah aset. Dibuka dari kartu "Harga Pasar"
/// di halaman detail aset.
class MarketDetailPage extends ConsumerStatefulWidget {
  const MarketDetailPage({required this.assetId, super.key});

  final String assetId;

  @override
  ConsumerState<MarketDetailPage> createState() => _MarketDetailPageState();
}

class _MarketDetailPageState extends ConsumerState<MarketDetailPage> {
  ChartRange _range = ChartRange.oneDay;
  PricePoint? _scrubPoint;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final assetValue = ref.watch(assetDetailProvider(widget.assetId));

    return Scaffold(
      appBar: AppBar(
        actions: [
          AppBarAction(
            icon: const LineIcon.edit(),
            tooltip: l10n.editAssetTooltip,
            onPressed: () => unawaited(
              context.push('${RouteNames.masterAssets}/${widget.assetId}'),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: assetValue.when(
          data: (asset) {
            final symbol = asset?.marketSymbol;
            if (asset == null || symbol == null) {
              return AppEmptyState(
                title: l10n.assetNotFoundTitle,
                message: l10n.assetNotFoundMessage,
              );
            }
            return _MarketDetailBody(
              asset: asset,
              symbol: symbol,
              range: _range,
              scrubPoint: _scrubPoint,
              onRangeChanged: (range) => setState(() {
                _range = range;
                _scrubPoint = null;
              }),
              onScrub: (point) => setState(() => _scrubPoint = point),
            );
          },
          loading: () => const AppLoading(),
          error: (error, stackTrace) =>
              AppErrorView(message: l10n.marketUnavailable),
        ),
      ),
    );
  }
}

class _MarketDetailBody extends ConsumerWidget {
  const _MarketDetailBody({
    required this.asset,
    required this.symbol,
    required this.range,
    required this.scrubPoint,
    required this.onRangeChanged,
    required this.onScrub,
  });

  final Asset asset;
  final String symbol;
  final ChartRange range;
  final PricePoint? scrubPoint;
  final ValueChanged<ChartRange> onRangeChanged;
  final ValueChanged<PricePoint?> onScrub;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final quoteAsync = ref.watch(marketQuoteProvider(symbol));

    return RefreshablePageBody(
      onRefresh: () async {
        ref
          ..invalidate(marketQuoteFetchProvider(symbol))
          ..invalidate(priceChartProvider);
      },
      // Horizontal 0: grafik full-bleed seperti di Beranda; bagian lain
      // mengatur padding horizontalnya sendiri.
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
      child: quoteAsync.when(
        data: (quoteResult) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildChartSection(context, ref, quoteResult),
            const SizedBox(height: AppSpacing.lg),
            if (quoteResult.quote.hasTradingStats) ...[
              const SizedBox(height: AppSpacing.lg),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.page,
                ),
                child: MarketStatsGrid(quote: quoteResult.quote),
              ),
            ],
          ],
        ),
        loading: () => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
              child: Text(
                asset.code,
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            const AppLoading(),
          ],
        ),
        error: (error, stackTrace) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (error is MarketSymbolNotFoundException)
              AppEmptyState(
                title: l10n.marketPriceTitle,
                message: l10n.marketSymbolNotFound(symbol),
                actionLabel: l10n.editAssetButton,
                onAction: () => GoRouter.of(
                  context,
                ).push('${RouteNames.masterAssets}/${asset.id}'),
              )
            else
              AppErrorView(message: l10n.marketUnavailable),
          ],
        ),
      ),
    );
  }

  Widget _buildChartSection(
    BuildContext context,
    WidgetRef ref,
    QuoteResult quoteResult,
  ) {
    final chartAsync = ref.watch(
      priceChartProvider((symbol: symbol, range: range)),
    );

    return chartAsync.when(
      data: (series) {
        final reference = referencePrice(range, quoteResult.quote, series);
        return _MarketDetailContent(
          asset: asset,
          quote: quoteResult.quote,
          isStale: quoteResult.isStale,
          range: range,
          referencePrice: reference,
          scrubPoint: scrubPoint,
          points: series.points,
          onRangeChanged: onRangeChanged,
          onScrub: onScrub,
        );
      },
      loading: () => _MarketDetailContent(
        asset: asset,
        quote: quoteResult.quote,
        isStale: quoteResult.isStale,
        range: range,
        referencePrice: referencePrice(range, quoteResult.quote, null),
        scrubPoint: scrubPoint,
        points: const [],
        isChartLoading: true,
        onRangeChanged: onRangeChanged,
        onScrub: onScrub,
      ),
      error: (error, stackTrace) => _MarketDetailContent(
        asset: asset,
        quote: quoteResult.quote,
        isStale: quoteResult.isStale,
        range: range,
        referencePrice: referencePrice(range, quoteResult.quote, null),
        scrubPoint: scrubPoint,
        points: const [],
        onRangeChanged: onRangeChanged,
        onScrub: onScrub,
      ),
    );
  }
}

class _MarketDetailContent extends StatelessWidget {
  const _MarketDetailContent({
    required this.asset,
    required this.quote,
    required this.isStale,
    required this.range,
    required this.referencePrice,
    required this.scrubPoint,
    required this.points,
    required this.onRangeChanged,
    required this.onScrub,
    this.isChartLoading = false,
  });

  final Asset asset;
  final MarketQuote quote;
  final bool isStale;
  final ChartRange range;
  final double? referencePrice;
  final PricePoint? scrubPoint;
  final List<PricePoint> points;
  final bool isChartLoading;
  final ValueChanged<ChartRange> onRangeChanged;
  final ValueChanged<PricePoint?> onScrub;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
          child: MarketQuoteHeader(
            asset: asset,
            quote: quote,
            isStale: isStale,
            range: range,
            referencePrice: referencePrice,
            scrubPoint: scrubPoint,
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        if (isChartLoading)
          const SizedBox(height: lineChartHeight, child: AppLoading())
        else
          Padding(
            padding: const EdgeInsets.only(
              left: AppSpacing.page,
              right: AppSpacing.xs,
            ),
            child: PriceLineChart(
              points: points,
              referencePrice: referencePrice,
              currency: quote.currency,
              onScrub: onScrub,
            ),
          ),
        const SizedBox(height: AppSpacing.sm),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
          child: ChartRangeTabs(selected: range, onSelected: onRangeChanged),
        ),
      ],
    );
  }
}
