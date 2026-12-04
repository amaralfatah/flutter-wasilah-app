import 'package:flutter/material.dart';
import 'package:sararia_portfolio/core/theme/app_colors.dart';
import 'package:sararia_portfolio/core/theme/app_spacing.dart';
import 'package:sararia_portfolio/features/portfolio/presentation/utils/comparison_l10n.dart';
import 'package:sararia_portfolio/features/portfolio/presentation/widgets/comparison_legend_box.dart';
import 'package:sararia_portfolio/features/portfolio/providers/benchmark_providers.dart';
import 'package:sararia_portfolio/l10n/l10n_extensions.dart';

/// Bagian "Dibanding pasar · sejak awal" di Beranda: judul, tautan
/// "Lihat semua", dan kotak legenda 2x2 berisi persen saja (selalu sejak
/// awal). Ketukan di mana pun membuka halaman Perbandingan.
class ComparisonSummary extends StatelessWidget {
  const ComparisonSummary({
    required this.rows,
    required this.onOpen,
    super.key,
  });

  final List<ComparisonRow> rows;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.xl,
            AppSpacing.md,
            AppSpacing.xl,
            AppSpacing.sm,
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  l10n.comparisonCardTitle,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              InkWell(
                onTap: onOpen,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      l10n.viewAllShortLabel,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Icon(
                      Icons.chevron_right,
                      size: 18,
                      color: theme.colorScheme.primary,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        ComparisonLegendGrid(
          children: [
            for (final row in rows)
              ComparisonLegendBox(
                color: row.benchmark == null
                    ? theme.colorScheme.primary
                    : AppColors.benchmarkColorOf(context, row.benchmark!.index),
                label: comparisonLabelOf(l10n, row.benchmark),
                percent: row.percent,
                onTap: onOpen,
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.lg),
      ],
    );
  }
}
