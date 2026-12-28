import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sararia_portfolio/core/theme/app_spacing.dart';
import 'package:sararia_portfolio/features/market/providers/market_providers.dart';
import 'package:sararia_portfolio/features/portfolio/data/models/portfolio_position.dart';
import 'package:sararia_portfolio/features/portfolio/data/portfolio_overview.dart';
import 'package:sararia_portfolio/features/portfolio/providers/benchmark_providers.dart';
import 'package:sararia_portfolio/features/portfolio/providers/portfolio_providers.dart';
import 'package:sararia_portfolio/features/share/data/share_card_models.dart';
import 'package:sararia_portfolio/features/share/data/share_image_exporter.dart';
import 'package:sararia_portfolio/features/share/presentation/widgets/holding_share_card.dart';
import 'package:sararia_portfolio/features/share/presentation/widgets/performance_share_card.dart';
import 'package:sararia_portfolio/features/share/presentation/widgets/share_donut_card.dart';
import 'package:sararia_portfolio/l10n/l10n_extensions.dart';
import 'package:sararia_portfolio/shared/widgets/app_loading.dart';
import 'package:sararia_portfolio/shared/widgets/app_sheet.dart';
import 'package:sararia_portfolio/shared/widgets/app_switch.dart';
import 'package:sararia_portfolio/shared/widgets/line_icon.dart';

/// Membuka bottom sheet preview kartu share untuk portofolio (Performa,
/// Alokasi per Kategori, Alokasi per Aset).
Future<void> showPortfolioShareSheet(
  BuildContext context, {
  ShareCardKind initialKind = ShareCardKind.performance,
  ShareImageExporter? exporter,
}) {
  assert(
    initialKind != ShareCardKind.holding,
    'Gunakan showHoldingShareSheet untuk kartu satu aset.',
  );
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (context) => _ShareCardSheet(
      initialKind: initialKind,
      exporter: exporter ?? const ShareImageExporter(),
    ),
  );
}

/// Membuka bottom sheet preview kartu share untuk satu aset tertentu.
Future<void> showHoldingShareSheet(
  BuildContext context, {
  required PortfolioPosition position,
  ShareImageExporter? exporter,
}) {
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (context) => _ShareCardSheet(
      initialKind: ShareCardKind.holding,
      holdingPosition: position,
      exporter: exporter ?? const ShareImageExporter(),
    ),
  );
}

class _ShareCardSheet extends ConsumerStatefulWidget {
  const _ShareCardSheet({
    required this.initialKind,
    required this.exporter,
    this.holdingPosition,
  });

  final ShareCardKind initialKind;
  final PortfolioPosition? holdingPosition;
  final ShareImageExporter exporter;

  @override
  ConsumerState<_ShareCardSheet> createState() => _ShareCardSheetState();
}

class _ShareCardSheetState extends ConsumerState<_ShareCardSheet> {
  final GlobalKey _cardBoundaryKey = GlobalKey();
  late ShareCardKind _kind = widget.initialKind;
  ShareCardSize _size = ShareCardSize.small;
  bool _showNominal = false;
  bool _isSharing = false;
  bool _isSaving = false;
  String? _errorMessage;

  bool get _isBusy => _isSharing || _isSaving;

  ShareCardThemeMode _themeFromApp(BuildContext context) {
    return Theme.of(context).brightness == Brightness.dark
        ? ShareCardThemeMode.dark
        : ShareCardThemeMode.light;
  }

  Future<void> _share(BuildContext buttonContext) async {
    if (_isBusy) {
      return;
    }
    setState(() {
      _isSharing = true;
      _errorMessage = null;
    });
    unawaited(HapticFeedback.lightImpact());

    final l10n = context.l10n;
    final renderBox = buttonContext.findRenderObject() as RenderBox?;
    final origin = renderBox == null
        ? null
        : renderBox.localToGlobal(Offset.zero) & renderBox.size;

    try {
      // Pastikan frame terakhir (termasuk perubahan toggle) sudah tergambar.
      await WidgetsBinding.instance.endOfFrame;
      final fileName = _fileNameFor(_kind, widget.holdingPosition?.code);
      await widget.exporter.exportAndShare(
        boundaryKey: _cardBoundaryKey,
        fileName: fileName,
        sharePositionOrigin: origin,
      );
    } on Object catch (_) {
      if (mounted) {
        setState(() => _errorMessage = l10n.shareFailedMessage);
      }
    } finally {
      if (mounted) {
        setState(() => _isSharing = false);
      }
    }
  }

  Future<void> _saveToGallery() async {
    if (_isBusy) {
      return;
    }
    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });
    unawaited(HapticFeedback.lightImpact());

    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);

    try {
      await WidgetsBinding.instance.endOfFrame;
      final fileName = _fileNameFor(_kind, widget.holdingPosition?.code);
      final result = await widget.exporter.saveToGallery(
        boundaryKey: _cardBoundaryKey,
        fileName: fileName,
      );
      if (!mounted) {
        return;
      }
      if (result == SaveGalleryResult.permissionDenied) {
        setState(
          () => _errorMessage = l10n.shareSavePermissionDeniedMessage,
        );
        return;
      }
      navigator.pop();
      messenger.showSnackBar(
        SnackBar(content: Text(l10n.shareSavedMessage)),
      );
    } on Object catch (_) {
      if (mounted) {
        setState(() => _errorMessage = l10n.shareSaveFailedMessage);
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  String _fileNameFor(ShareCardKind kind, String? code) {
    final suffix = _size == ShareCardSize.small ? 'small' : 'large';
    return switch (kind) {
      ShareCardKind.performance => 'sararia_performance_$suffix.png',
      ShareCardKind.holding =>
        'sararia_${(code ?? 'asset').toLowerCase()}_$suffix.png',
      ShareCardKind.allocationByCategory =>
        'sararia_allocation_cat_$suffix.png',
      ShareCardKind.allocationByAsset => 'sararia_allocation_asset_$suffix.png',
    };
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final cardTheme = _themeFromApp(context);
    final isPortfolioLevel = widget.holdingPosition == null;
    // Kartu Kecil untuk Alokasi per Kategori/Aset tidak menampilkan nominal;
    // saklar tetap relevan saat Besar atau kartu Performa/Aset.
    final showNominalSwitch =
        _size == ShareCardSize.large ||
        _kind == ShareCardKind.performance ||
        _kind == ShareCardKind.holding;

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          0,
          AppSpacing.lg,
          AppSpacing.xl,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SheetTitle(l10n.shareSheetTitle),
            if (isPortfolioLevel) ...[
              _choices(
                options: {
                  ShareCardKind.performance: l10n.shareTabPerformance,
                  ShareCardKind.allocationByCategory: l10n.shareTabByCategory,
                  ShareCardKind.allocationByAsset: l10n.shareTabByAsset,
                },
                selected: _kind,
                onSelected: (kind) => _kind = kind,
              ),
              const SizedBox(height: AppSpacing.md),
            ],
            Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: _size == ShareCardSize.small ? 420 : 320,
                  maxHeight: MediaQuery.sizeOf(context).height * 0.44,
                ),
                child: RepaintBoundary(
                  key: _cardBoundaryKey,
                  child: _buildCard(context, cardTheme),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            _choices(
              options: {
                ShareCardSize.small: l10n.shareSizeSmall,
                ShareCardSize.large: l10n.shareSizeLarge,
              },
              selected: _size,
              onSelected: (size) => _size = size,
            ),
            if (showNominalSwitch)
              AppSwitchTile(
                title: l10n.shareShowNominalLabel,
                value: _showNominal,
                onChanged: (value) {
                  unawaited(HapticFeedback.selectionClick());
                  setState(() => _showNominal = value);
                },
              )
            else
              const SizedBox(height: AppSpacing.md),
            if (_errorMessage case final error?) ...[
              Text(
                error,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.error,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
            ],
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _isBusy ? null : _saveToGallery,
                    icon: _isSaving
                        ? SizedBox.square(
                            dimension: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: theme.colorScheme.onSurface,
                            ),
                          )
                        : const LineIcon.download(),
                    label: Text(l10n.shareSaveButtonLabel),
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Builder(
                    builder: (buttonContext) => FilledButton.icon(
                      onPressed: _isBusy ? null : () => _share(buttonContext),
                      icon: _isSharing
                          ? SizedBox.square(
                              dimension: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: theme.colorScheme.onPrimary,
                              ),
                            )
                          : const LineIcon.share(),
                      label: Text(l10n.shareButtonLabel),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// Baris chip pilihan di tengah.
  Widget _choices<T>({
    required Map<T, String> options,
    required T selected,
    required ValueChanged<T> onSelected,
  }) => Wrap(
    alignment: WrapAlignment.center,
    spacing: AppSpacing.sm,
    children: [
      for (final MapEntry(key: option, value: label) in options.entries)
        ChoiceChip(
          label: Text(label),
          selected: option == selected,
          onSelected: (_) {
            unawaited(HapticFeedback.selectionClick());
            setState(() => onSelected(option));
          },
        ),
    ],
  );

  Widget _buildCard(BuildContext context, ShareCardThemeMode cardTheme) {
    final l10n = context.l10n;
    final now = DateTime.now();

    if (_kind == ShareCardKind.holding) {
      final position = widget.holdingPosition!;
      final positions =
          ref.watch(positionListProvider).valueOrNull ?? [position];
      final history =
          ref.watch(assetHistoryProvider(position.id)).valueOrNull ?? const [];
      final quote = switch (position.asset.marketSymbol) {
        final symbol? => ref.watch(marketQuoteProvider(symbol)).valueOrNull,
        null => null,
      }?.quote;
      final usdRate = position.effectivePriceCurrency.toUpperCase() == 'USD'
          ? ref.watch(fxRateToIdrProvider('USD')).valueOrNull
          : null;

      final data = buildHoldingShareData(
        position: position,
        allPositions: positions,
        history: history,
        now: now,
        liveUnitPrice: quote?.price,
        livePriceCurrency: quote?.currency,
        usdToIdrRate: usdRate,
      );

      return HoldingShareCard(
        data: data,
        size: _size,
        themeMode: cardTheme,
        showNominal: _showNominal,
      );
    }

    final summaryValue = ref.watch(portfolioSummaryProvider);
    final summary = summaryValue.valueOrNull;
    if (summary == null) {
      return AspectRatio(
        aspectRatio: _size.aspectRatio,
        child: const Center(child: AppLoading()),
      );
    }

    switch (_kind) {
      case ShareCardKind.performance:
        final allTime = ref
            .watch(portfolioRangeReturnProvider(PortfolioChartRange.all))
            .valueOrNull;
        final data = buildPerformanceShareData(
          summary: summary,
          returns: allTime?.series ?? const [],
          profitLoss: allTime?.amount,
          now: now,
        );
        return PerformanceShareCard(
          data: data,
          size: _size,
          themeMode: cardTheme,
          showNominal: _showNominal,
        );
      case ShareCardKind.allocationByCategory:
        final data = buildCategoryAllocationShareData(
          positions: summary.positions,
          size: _size,
          now: now,
        );
        return ShareDonutCard(
          title: l10n.shareAllocCategoryTitle,
          data: data,
          digits: 0,
          centerLabel: l10n.shareCategoriesWord,
          isAssetMode: false,
          size: _size,
          themeMode: cardTheme,
          showNominal: _showNominal,
        );
      case ShareCardKind.allocationByAsset:
        final data = buildAssetAllocationShareData(
          positions: summary.positions,
          size: _size,
          now: now,
        );
        return ShareDonutCard(
          title: l10n.shareAllocAssetTitle,
          data: data,
          digits: 1,
          centerLabel: l10n.shareAssetsWord,
          isAssetMode: true,
          size: _size,
          themeMode: cardTheme,
          showNominal: _showNominal,
        );
      case ShareCardKind.holding:
        return const SizedBox.shrink();
    }
  }
}
