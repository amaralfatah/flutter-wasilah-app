import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sararia_portfolio/core/theme/app_colors.dart';
import 'package:sararia_portfolio/core/theme/app_spacing.dart';
import 'package:sararia_portfolio/core/utils/currency_formatter.dart';
import 'package:sararia_portfolio/features/portfolio/presentation/utils/asset_category_l10n.dart';
import 'package:sararia_portfolio/features/portfolio/providers/hide_balance_provider.dart';
import 'package:sararia_portfolio/features/target/providers/target_providers.dart';
import 'package:sararia_portfolio/l10n/l10n_extensions.dart';
import 'package:sararia_portfolio/shared/widgets/balance_visibility_tap.dart';
import 'package:sararia_portfolio/shared/widgets/donut_chart.dart';

/// Cincin alokasi aktual dengan total nilai di tengahnya. Legenda tidak
/// digambar di sini: daftar target di bawahnya memakai warna yang sama.
class CategoryDonutChart extends ConsumerWidget {
  const CategoryDonutChart({required this.items, super.key});

  final List<TargetAllocationData> items;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final hide = ref.watch(hideBalanceProvider);
    final segments = items
        .where((item) => item.actualPercentage > 0)
        .toList(growable: false);

    if (segments.isEmpty) {
      return const SizedBox.shrink();
    }

    final totalValue = segments.fold<double>(
      0,
      (sum, item) => sum + item.actualValue,
    );
    final semanticsSummary = segments
        .map(
          (item) => l10n.categoryDonutSemanticItem(
            item.category.localizedLabel(l10n),
            item.actualPercentage.toStringAsFixed(0),
          ),
        )
        .join(', ');

    return DonutChart(
      semanticsLabel: l10n.categoryDonutSemanticLabel(semanticsSummary),
      values: [for (final item in segments) item.actualPercentage],
      colors: [
        for (final item in segments)
          AppColors.categoryColorOf(context, item.category.index),
      ],
      child: Column(
        children: [
          BalanceVisibilityTap(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                hide ? maskedBalance : formatCurrency(totalValue),
                maxLines: 1,
                style: textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            l10n.categoryDonutCategoryCount(segments.length),
            style: textTheme.bodyMedium?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}
