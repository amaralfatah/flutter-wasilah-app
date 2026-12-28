import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:sararia_portfolio/core/router/route_names.dart';
import 'package:sararia_portfolio/core/theme/app_spacing.dart';
import 'package:sararia_portfolio/core/utils/currency_formatter.dart';
import 'package:sararia_portfolio/core/utils/percentage_formatter.dart';
import 'package:sararia_portfolio/features/portfolio/data/models/portfolio_position.dart';
import 'package:sararia_portfolio/features/portfolio/presentation/utils/asset_category_l10n.dart';
import 'package:sararia_portfolio/features/portfolio/presentation/widgets/asset_category_icon.dart';
import 'package:sararia_portfolio/features/portfolio/presentation/widgets/asset_list_item.dart';
import 'package:sararia_portfolio/features/portfolio/providers/portfolio_providers.dart';
import 'package:sararia_portfolio/features/target/presentation/widgets/target_allocation_item.dart';
import 'package:sararia_portfolio/features/target/providers/target_providers.dart';
import 'package:sararia_portfolio/l10n/l10n_extensions.dart';
import 'package:sararia_portfolio/shared/widgets/app_card.dart';
import 'package:sararia_portfolio/shared/widgets/app_empty_state.dart';
import 'package:sararia_portfolio/shared/widgets/app_list_card.dart';
import 'package:sararia_portfolio/shared/widgets/app_section_band.dart';
import 'package:sararia_portfolio/shared/widgets/app_sheet.dart';
import 'package:sararia_portfolio/shared/widgets/async_value_view.dart';
import 'package:sararia_portfolio/shared/widgets/change_line.dart';
import 'package:sararia_portfolio/shared/widgets/line_icon.dart';
import 'package:sararia_portfolio/shared/widgets/metric_row.dart';
import 'package:sararia_portfolio/shared/widgets/refreshable_page_body.dart';
import 'package:sararia_portfolio/shared/widgets/section_title.dart';
import 'package:sararia_portfolio/shared/widgets/share_button.dart';
import 'package:sararia_portfolio/shared/widgets/summary_metric.dart';

class TargetDetailPage extends ConsumerWidget {
  const TargetDetailPage({required this.targetId, super.key});

  final String targetId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final targetItemsValue = ref.watch(targetAllocationItemsProvider);
    final assetsValue = ref.watch(positionListProvider);
    final l10n = context.l10n;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.targetDetailTitle),
        actions: [
          AppBarAction(
            icon: const LineIcon.edit(),
            tooltip: l10n.editTargetTooltip,
            onPressed: () => unawaited(
              context.push('${RouteNames.target}/$targetId/edit'),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: AsyncValueView(
          value: targetItemsValue,
          onRetry: () => ref.invalidate(targetAllocationItemsProvider),
          data: (items) {
            final item = items.where((item) => item.id == targetId).firstOrNull;
            if (item == null) {
              return AppEmptyState(
                title: l10n.targetNotFoundTitle,
                message: l10n.targetNotFoundDetailMessage,
              );
            }

            final assets =
                assetsValue.asData?.value ?? const <PortfolioPosition>[];
            // Aset bernilai 0 sudah nonaktif/diarsipkan, sama seperti
            // perlakuan di Dashboard: tidak ikut dihitung sebagai kepemilikan
            // aktif dalam kategori ini.
            final categoryAssets = assets
                .where(
                  (asset) =>
                      asset.category == item.category &&
                      asset.currentValue != 0,
                )
                .toList(growable: false);
            return RefreshablePageBody(
              onRefresh: () {
                ref.invalidate(positionListProvider);
                return ref.refresh(targetAllocationItemsProvider.future);
              },
              // Horizontal 0: AppListCard full-bleed sampai tepi layar. Konten
              // lain mengatur padding horizontalnya sendiri.
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.lg,
                    ),
                    child: _TargetHero(item: item),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.page,
                    ),
                    child: _TargetSummaryCard(item: item),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.page,
                    ),
                    child: _TargetDetailsCard(item: item),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  const AppSectionBand(),
                  SectionTitle(
                    title: l10n.assetsInCategoryTitle(
                      item.category.localizedLabel(l10n),
                    ),
                  ),
                  if (categoryAssets.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.lg,
                      ),
                      child: AppEmptyState(
                        title: l10n.commonEmptyAssetsTitle,
                        message: l10n.emptyAssetsInCategoryMessage,
                      ),
                    )
                  else
                    AppListCard(
                      children: [
                        const AssetTableHeader(),
                        ...categoryAssets.map(
                          (asset) => AssetListItem(
                            asset: asset,
                            onTap: () => context.push(
                              '${RouteNames.portfolio}/${asset.id}',
                            ),
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

/// Kepala halaman ala detail saham Stockbit: nama tebal, keterangan abu,
/// nominal besar, dan baris perubahan berwarna; ikon di kanan.
class _TargetHero extends StatelessWidget {
  const _TargetHero({required this.item});

  final TargetAllocationData item;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final color = item.status == TargetStatus.onTrack
        ? theme.colorScheme.onSurfaceVariant
        : item.statusColor(context);
    final difference = item.differenceValue;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                item.category.localizedLabel(l10n),
                style: theme.textTheme.titleMedium,
              ),
              Text(
                l10n.targetAllocationTargetValue(
                  formatPercentage(item.targetPercentage),
                ),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  formatCurrency(item.actualValue),
                  style: theme.textTheme.headlineMedium,
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              ChangeLine(
                text:
                    '${formatSignedCurrency(difference)} '
                    '(${formatSignedPercentage(item.differencePercentage)})',
                color: color,
                label: l10n.targetHeroFromTarget,
              ),
            ],
          ),
        ),
        const SizedBox(width: AppSpacing.lg),
        AssetCategoryIcon(
          category: item.category,
          radius: AssetCategoryIcon.headerRadius,
        ),
      ],
    );
  }
}

/// Ringkasan ala kartu akun Stockbit: nilai target, alokasi aktual, dan
/// selisih alokasi.
class _TargetSummaryCard extends StatelessWidget {
  const _TargetSummaryCard({required this.item});

  final TargetAllocationData item;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final differenceColor = item.status == TargetStatus.onTrack
        ? null
        : item.statusColor(context);

    return AppCard(
      child: Row(
        children: [
          Expanded(
            child: SummaryMetric(
              label: l10n.targetValueLabel,
              value: formatNumber(item.targetValue),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: SummaryMetric(
              label: l10n.targetActualAllocationLabel,
              alignment: MetricAlignment.center,
              value: formatPercentage(item.actualPercentage),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: SummaryMetric(
              label: l10n.targetDifferencePercentLabel,
              alignment: MetricAlignment.end,
              value: formatSignedPercentage(item.differencePercentage),
              valueColor: differenceColor,
            ),
          ),
        ],
      ),
    );
  }
}

/// Kartu rincian: status, nominal yang perlu ditambah atau dikurangi, dan
/// batas wajar.
class _TargetDetailsCard extends StatelessWidget {
  const _TargetDetailsCard({required this.item});

  final TargetAllocationData item;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    return AppCard(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.sm,
      ),
      child: Column(
        children: [
          MetricRow(
            label: l10n.targetStatusLabel,
            value: item.status.localizedLabel(l10n),
            valueColor: item.statusColor(context),
          ),
          if (item.differenceValue.round() != 0)
            MetricRow(
              label: item.differenceValue < 0
                  ? l10n.targetSummaryToAdd
                  : l10n.targetSummaryToTrim,
              value: formatCurrency(item.differenceValue.abs()),
            ),
          MetricRow(
            label: l10n.reasonableRangeTitle,
            value:
                'Rp${formatCompactNumber(item.lowerBoundValue)}'
                ' – '
                'Rp${formatCompactNumber(item.upperBoundValue)}',
            caption:
                '${_formatPercent(item.lowerBound)}'
                ' – ${_formatPercent(item.upperBound)}',
            onInfo: () => unawaited(
              showInfoSheet(
                context,
                title: l10n.reasonableRangeTitle,
                notes: [
                  l10n.toleranceInfoText(
                    _formatPercent(item.lowerBound),
                    _formatPercent(item.upperBound),
                    _formatPercent(item.tolerance),
                  ),
                  l10n.toleranceRuleExplanation,
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

String _formatPercent(double value) {
  final text = value
      .toStringAsFixed(1)
      .replaceAll('.0', '')
      .replaceAll('.', ',');

  return '$text%';
}
