import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sararia_portfolio/core/theme/app_spacing.dart';
import 'package:sararia_portfolio/features/portfolio/data/models/asset.dart';
import 'package:sararia_portfolio/features/portfolio/presentation/utils/price_input.dart';
import 'package:sararia_portfolio/features/portfolio/presentation/widgets/currency_picker.dart';
import 'package:sararia_portfolio/features/portfolio/presentation/widgets/date_time_field.dart';
import 'package:sararia_portfolio/features/portfolio/presentation/widgets/trade_amount_field.dart';
import 'package:sararia_portfolio/features/portfolio/providers/transaction_controller.dart';
import 'package:sararia_portfolio/l10n/l10n_extensions.dart';
import 'package:sararia_portfolio/shared/widgets/app_primary_button.dart';
import 'package:sararia_portfolio/shared/widgets/app_text_field.dart';

/// Sheet "Perbarui harga" untuk aset tanpa harga pasar: Anda mencatat harga
/// satu unit sekarang. Harga tersimpan sebagai harga manual.
Future<void> showManualPriceSheet(
  BuildContext context, {
  required Asset asset,
  String currency = 'IDR',
}) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  builder: (_) => ManualPriceSheet(asset: asset, currency: currency),
);

class ManualPriceSheet extends ConsumerStatefulWidget {
  const ManualPriceSheet({
    required this.asset,
    this.currency = 'IDR',
    super.key,
  });

  final Asset asset;
  final String currency;

  @override
  ConsumerState<ManualPriceSheet> createState() => _ManualPriceSheetState();
}

class _ManualPriceSheetState extends ConsumerState<ManualPriceSheet> {
  final _formKey = GlobalKey<FormState>();
  final _priceController = TextEditingController();
  late String _currency = widget.currency;
  DateTime _recordedAt = DateTime.now();
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _priceController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }
    final price = parsePriceInput(_priceController.text, _currency)!;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await ref
          .read(transactionControllerProvider.notifier)
          .addManualPrice(
            assetId: widget.asset.id,
            price: price,
            recordedAt: _recordedAt,
            currency: _currency,
          );
      if (mounted) {
        Navigator.of(context).pop();
      }
    } on Object catch (_) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = context.l10n.manualPriceSaveFailed;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.lg,
        0,
        AppSpacing.lg,
        MediaQuery.viewInsetsOf(context).bottom + AppSpacing.xl,
      ),
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                l10n.manualPriceTitle,
                textAlign: TextAlign.center,
                style: theme.textTheme.titleMedium,
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                widget.asset.name,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              AppTextField(
                label: l10n.manualPriceLabel,
                controller: _priceController,
                keyboardType: decimalKeyboard,
                inputFormatters: priceFormatters(_currency),
                suffixIcon: CurrencyPicker(
                  value: _currency,
                  currencies: tradeCurrencies(widget.currency),
                  onChanged: (currency) => setState(() {
                    _currency = currency;
                    _priceController.clear();
                  }),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return l10n.txPriceRequired;
                  }
                  final price = parsePriceInput(value, _currency);
                  return price == null || price < 0
                      ? l10n.txPriceInvalid
                      : null;
                },
              ),
              const SizedBox(height: AppSpacing.lg),
              DateTimeField(
                label: l10n.txDateLabel,
                initialValue: _recordedAt,
                onChanged: (value) => _recordedAt = value,
                validator: (value) =>
                    value != null &&
                        value.isAfter(
                          DateTime.now().add(const Duration(minutes: 1)),
                        )
                    ? l10n.txDateFuture
                    : null,
              ),
              if (_error != null) ...[
                const SizedBox(height: AppSpacing.md),
                Text(
                  _error!,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.error,
                  ),
                ),
              ],
              const SizedBox(height: AppSpacing.xl),
              AppPrimaryButton(
                label: l10n.txSaveButton,
                isLoading: _saving,
                onPressed: () => unawaited(_save()),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
