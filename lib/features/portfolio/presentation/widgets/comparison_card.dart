import 'package:flutter/material.dart';
import 'package:sararia_portfolio/core/theme/app_spacing.dart';
import 'package:sararia_portfolio/core/utils/percentage_formatter.dart';
import 'package:sararia_portfolio/core/utils/profit_loss_formatter.dart';
import 'package:sararia_portfolio/features/portfolio/presentation/utils/comparison_l10n.dart';
import 'package:sararia_portfolio/features/portfolio/providers/benchmark_providers.dart';
import 'package:sararia_portfolio/l10n/l10n_extensions.dart';
import 'package:sararia_portfolio/shared/widgets/app_card.dart';

/// Satu baris "nama ... persen" dengan tanda berwarna; "-" bila belum ada
/// angkanya. Dipakai kartu Beranda dan tabel halaman Perbandingan.
class ComparisonRowTile extends StatelessWidget {
  const ComparisonRowTile({required this.row, super.key});

  final ComparisonRow row;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final percent = row.percent;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      child: Row(
        children: [
          Expanded(
            child: Text(
              comparisonLabelOf(context.l10n, row.benchmark),
              style: theme.textTheme.bodyMedium,
            ),
          ),
          Text(
            percent == null ? '-' : formatSignedPercentage(percent),
            style: theme.textTheme.bodyMedium?.copyWith(
              color: percent == null
                  ? theme.colorScheme.onSurfaceVariant
                  : profitLossColorOf(context, percent),
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

/// Kartu "Dibanding pasar · sejak awal" di Beranda: persen saja, selalu
/// sejak awal.
class ComparisonCard extends StatelessWidget {
  const ComparisonCard({required this.rows, required this.onTap, super.key});

  final List<ComparisonRow> rows;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.lg),
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  context.l10n.comparisonCardTitle,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Icon(
                Icons.chevron_right,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          for (final row in rows) ComparisonRowTile(row: row),
        ],
      ),
    );
  }
}
