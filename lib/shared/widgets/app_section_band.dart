import 'package:flutter/material.dart';
import 'package:sararia_portfolio/core/theme/app_spacing.dart';

/// Pita selebar layar pemisah antarbagian, ala Stockbit. Judul bagiannya
/// memakai `SectionTitle` di bawah pita.
class AppSectionBand extends StatelessWidget {
  const AppSectionBand({super.key});

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: Theme.of(context).colorScheme.surfaceContainerLow,
      child: const SizedBox(width: double.infinity, height: AppSpacing.sm),
    );
  }
}
