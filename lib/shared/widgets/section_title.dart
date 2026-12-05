import 'dart:async';

import 'package:flutter/material.dart';
import 'package:sararia_portfolio/core/theme/app_spacing.dart';

/// Judul bagian ala Stockbit dengan ikon info yang membuka [notes].
class SectionTitle extends StatelessWidget {
  const SectionTitle({
    required this.title,
    required this.infoTooltip,
    required this.notes,
    super.key,
  });

  final String title;
  final String infoTooltip;
  final List<String> notes;

  void _showInfo(BuildContext context) {
    final style = Theme.of(context).textTheme.bodyMedium;
    unawaited(
      showModalBottomSheet<void>(
        context: context,
        showDragHandle: true,
        useRootNavigator: true,
        builder: (_) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              0,
              AppSpacing.lg,
              AppSpacing.xl,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final (i, note) in notes.indexed) ...[
                  if (i > 0) const SizedBox(height: AppSpacing.md),
                  Text(note, style: style),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.page,
        AppSpacing.xs,
        AppSpacing.page,
        0,
      ),
      child: Row(
        children: [
          Flexible(
            child: Text(
              title,
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          IconButton(
            // Mengikuti density compact seperti chip, supaya judul dan chip
            // serapat Stockbit.
            visualDensity: VisualDensity.compact,
            tooltip: infoTooltip,
            icon: Icon(
              Icons.info_outline,
              size: 18,
              color: theme.colorScheme.onSurfaceVariant,
            ),
            onPressed: () => _showInfo(context),
          ),
        ],
      ),
    );
  }
}
