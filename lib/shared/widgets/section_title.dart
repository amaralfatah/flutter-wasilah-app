import 'dart:async';

import 'package:flutter/material.dart';
import 'package:sararia_portfolio/core/theme/app_spacing.dart';
import 'package:sararia_portfolio/shared/widgets/app_sheet.dart';

/// Judul bagian ala Stockbit, sama di semua halaman. Bila [notes] diisi, ada
/// ikon info yang membukanya.
class SectionTitle extends StatelessWidget {
  const SectionTitle({
    required this.title,
    this.notes = const [],
    super.key,
  });

  final String title;
  final List<String> notes;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.page,
        AppSpacing.xs,
        AppSpacing.page,
        0,
      ),
      child: ConstrainedBox(
        // Setinggi InfoButton, jadi judul dengan dan tanpa ikon sama tinggi.
        constraints: const BoxConstraints(minHeight: InfoButton.size),
        child: Row(
          children: [
            Flexible(
              child: Text(title, style: Theme.of(context).textTheme.titleSmall),
            ),
            if (notes.isNotEmpty)
              InfoButton(
                onPressed: () => unawaited(
                  showInfoSheet(context, title: title, notes: notes),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
