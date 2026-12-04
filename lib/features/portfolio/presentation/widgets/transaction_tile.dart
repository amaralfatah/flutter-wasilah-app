import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sararia_portfolio/core/theme/app_colors.dart';
import 'package:sararia_portfolio/core/theme/app_spacing.dart';
import 'package:sararia_portfolio/core/utils/currency_formatter.dart';
import 'package:sararia_portfolio/core/utils/date_formatter.dart';
import 'package:sararia_portfolio/features/portfolio/data/models/asset.dart';
import 'package:sararia_portfolio/features/portfolio/domain/domain.dart';
import 'package:sararia_portfolio/features/portfolio/presentation/utils/transaction_error_l10n.dart';
import 'package:sararia_portfolio/features/portfolio/providers/hide_balance_provider.dart';
import 'package:sararia_portfolio/features/portfolio/providers/transaction_controller.dart';
import 'package:sararia_portfolio/l10n/app_localizations.dart';
import 'package:sararia_portfolio/l10n/l10n_extensions.dart';

/// Nama jenis transaksi; kas memakai Setor/Tarik.
String transactionTypeLabel(
  AppLocalizations l10n,
  TxType type, {
  required bool isCash,
}) => switch (type) {
  TxType.buy => isCash ? l10n.txTypeDeposit : l10n.txTypeBuy,
  TxType.sell => isCash ? l10n.txTypeWithdraw : l10n.txTypeSell,
  TxType.dividend => l10n.txTypeDividend,
};

/// Menghapus [tx] lalu menawarkan "Urungkan" lewat SnackBar. `true` bila
/// terhapus; bila ditolak (mis. penjualan sesudahnya jadi berlebih) pesannya
/// ditampilkan dan hasilnya `false`.
Future<bool> deleteTransactionWithUndo(
  BuildContext context,
  Tx tx,
  Asset asset,
) async {
  final messenger = ScaffoldMessenger.of(context);
  final container = ProviderScope.containerOf(context);
  final l10n = context.l10n;
  final controller = container.read(transactionControllerProvider.notifier);

  try {
    final deleted = await controller.delete(tx.id);
    if (deleted == null) {
      return false;
    }
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(l10n.txDeleted),
          action: SnackBarAction(
            label: l10n.txUndo,
            onPressed: () => unawaited(() async {
              try {
                await controller.restore(deleted);
              } on Object catch (error) {
                messenger.showSnackBar(
                  SnackBar(
                    content: Text(
                      transactionErrorMessage(l10n, error, asset: asset),
                    ),
                  ),
                );
              }
            }()),
          ),
        ),
      );
    return true;
  } on Object catch (error) {
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            transactionErrorMessage(
              l10n,
              error,
              asset: asset,
              deleting: true,
            ),
          ),
        ),
      );
    return false;
  }
}

/// Satu baris transaksi di detail aset: jenis dan tanggal di kiri, total
/// rupiah dan "jumlah × harga" di kanan. Ketuk untuk mengubah, geser ke kiri
/// untuk menghapus.
class TransactionTile extends ConsumerWidget {
  const TransactionTile({
    required this.tx,
    required this.asset,
    required this.onTap,
    super.key,
  });

  final Tx tx;
  final Asset asset;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    final hide = ref.watch(hideBalanceProvider);
    final isCash = asset.category == AssetCategory.cash;
    final locale = Localizations.localeOf(context);

    final typeColor = switch (tx.type) {
      TxType.buy => AppColors.positiveOf(context),
      TxType.sell => AppColors.negativeOf(context),
      TxType.dividend => theme.colorScheme.primary,
    };

    final totalIdr = switch (tx.type) {
      TxType.buy when isCash => tx.quantity,
      TxType.sell when isCash => tx.quantity,
      TxType.buy => (tx.amount + tx.fee) * tx.fxRateToIdr,
      TxType.sell || TxType.dividend => (tx.amount - tx.fee) * tx.fxRateToIdr,
    };

    final detail = switch (tx.type) {
      _ when isCash => null,
      TxType.dividend =>
        tx.fee > 0
            ? l10n.txTaxInline(formatPrice(tx.fee, tx.priceCurrency))
            : null,
      _ =>
        '${formatAssetQuantity(l10n, asset, tx.quantity)} × '
            '${formatPrice(tx.pricePerUnit, tx.priceCurrency)}',
    };

    final note = tx.note?.trim();

    return Dismissible(
      key: ValueKey('tx-${tx.id}'),
      direction: DismissDirection.endToStart,
      confirmDismiss: (_) => deleteTransactionWithUndo(context, tx, asset),
      background: Container(
        color: theme.colorScheme.error,
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
        child: Icon(Icons.delete_outline, color: theme.colorScheme.onError),
      ),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.md,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      transactionTypeLabel(l10n, tx.type, isCash: isCash),
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: typeColor,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      formatFullDateTime(tx.occurredAt, locale),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: muted,
                      ),
                    ),
                    if (note != null && note.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        note,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: muted,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    hide ? maskedBalance : formatCurrency(totalIdr),
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (detail != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      hide ? maskedBalance : detail,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: muted,
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
