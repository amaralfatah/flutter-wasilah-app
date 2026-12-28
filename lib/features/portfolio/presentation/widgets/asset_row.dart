import 'package:flutter/material.dart';
import 'package:sararia_portfolio/core/theme/app_spacing.dart';
import 'package:sararia_portfolio/features/portfolio/data/models/asset.dart';
import 'package:sararia_portfolio/features/portfolio/presentation/widgets/asset_category_icon.dart';

/// Baris satu aset di daftar mana pun: logo, kode tebal, nama abu, dan
/// [trailing] di kanan.
class AssetRow extends StatelessWidget {
  const AssetRow({
    required this.category,
    required this.marketSymbol,
    required this.code,
    required this.name,
    required this.onTap,
    this.trailing,
    super.key,
  });

  final AssetCategory category;
  final String? marketSymbol;
  final String code;
  final String name;
  final VoidCallback onTap;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.page,
          vertical: AppSpacing.md,
        ),
        child: Row(
          children: [
            AssetCategoryIcon(category: category, marketSymbol: marketSymbol),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    code,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleSmall,
                  ),
                  Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            if (trailing case final trailing?) ...[
              const SizedBox(width: AppSpacing.md),
              trailing,
            ],
          ],
        ),
      ),
    );
  }
}
