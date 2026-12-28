import 'dart:async';

import 'package:flutter/material.dart';
import 'package:sararia_portfolio/core/theme/app_spacing.dart';
import 'package:sararia_portfolio/l10n/l10n_extensions.dart';
import 'package:sararia_portfolio/shared/widgets/app_select_field.dart';

/// Mata uang yang bisa dipilih untuk field nominal di form update nilai.
const updateValueCurrencies = ['IDR', 'USD'];

/// Pilihan mata uang di ujung field nominal, dibuka di bottom sheet.
class CurrencyPicker extends StatelessWidget {
  const CurrencyPicker({
    required this.value,
    required this.onChanged,
    super.key,
    this.currencies = updateValueCurrencies,
  });

  final String value;
  final ValueChanged<String> onChanged;
  final List<String> currencies;

  Future<void> _pick(BuildContext context) async {
    final picked = await showOptionsSheet<String>(
      context,
      title: context.l10n.currencyLabel,
      options: [
        for (final currency in currencies)
          AppSelectOption(value: currency, label: currency),
      ],
      selected: value,
    );
    if (picked != null && picked != value) {
      onChanged(picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return TextButton.icon(
      style: TextButton.styleFrom(
        foregroundColor: theme.colorScheme.onSurfaceVariant,
        // Panahnya sejajar dengan ikon field lain.
        padding: const EdgeInsets.only(
          left: AppSpacing.sm,
          right: AppSpacing.fieldInset,
        ),
      ),
      iconAlignment: IconAlignment.end,
      icon: const Icon(Icons.expand_more, size: 20),
      label: Text(value),
      onPressed: () => unawaited(_pick(context)),
    );
  }
}
