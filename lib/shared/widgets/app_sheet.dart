import 'package:flutter/material.dart';
import 'package:sararia_portfolio/core/theme/app_spacing.dart';
import 'package:sararia_portfolio/l10n/l10n_extensions.dart';
import 'package:sararia_portfolio/shared/widgets/line_icon.dart';

/// Judul bottom sheet, dengan [subtitle] abu di bawahnya bila ada.
class SheetTitle extends StatelessWidget {
  const SheetTitle(this.title, {this.subtitle, super.key});

  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          title,
          textAlign: TextAlign.center,
          style: theme.textTheme.titleMedium,
        ),
        if (subtitle case final subtitle?)
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        const SizedBox(height: AppSpacing.lg),
      ],
    );
  }
}

/// Penjelasan singkat sebuah angka atau bagian: judul dan satu paragraf per
/// isi [notes].
Future<void> showInfoSheet(
  BuildContext context, {
  required String title,
  required List<String> notes,
}) => showModalBottomSheet<void>(
  context: context,
  // Di atas bar navigasi bawah, bukan di dalam navigator tab.
  useRootNavigator: true,
  isScrollControlled: true,
  builder: (sheetContext) => SafeArea(
    child: SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.page,
        0,
        AppSpacing.page,
        AppSpacing.xl,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SheetTitle(title),
          for (final (i, note) in notes.indexed) ...[
            if (i > 0) const SizedBox(height: AppSpacing.md),
            Text(note, style: Theme.of(sheetContext).textTheme.bodyMedium),
          ],
        ],
      ),
    ),
  ),
);

/// Ikon info di sebelah judul atau label, pembuka [showInfoSheet].
class InfoButton extends StatelessWidget {
  const InfoButton({required this.onPressed, super.key});

  /// Tinggi tombol pada density compact.
  static const double size = 40;

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      // Mengikuti density compact seperti chip, supaya judul dan chip serapat
      // Stockbit.
      visualDensity: VisualDensity.compact,
      tooltip: context.l10n.comparisonInfoTooltip,
      iconSize: 18,
      color: Theme.of(context).colorScheme.onSurfaceVariant,
      icon: const LineIcon.info(),
      onPressed: onPressed,
    );
  }
}
