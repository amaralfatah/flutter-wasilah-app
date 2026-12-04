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

/// Kolom tabel riwayat transaksi, dipakai judul dan baris supaya sejajar.
class _TxColumns extends StatelessWidget {
  const _TxColumns({required this.cells});

  /// Aksi, nominal, harga, tanggal.
  final List<Widget> cells;

  static const _flex = [30, 26, 27, 27];

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
      child: Row(
        children: [
          for (final (index, cell) in cells.indexed) ...[
            if (index > 0) const SizedBox(width: AppSpacing.sm),
            Expanded(flex: _flex[index], child: cell),
          ],
        ],
      ),
    );
  }
}

/// Teks satu sel: mengecil hanya bila tak muat di kolomnya.
Widget _cellText(String text, TextStyle? style) => Align(
  alignment: Alignment.centerLeft,
  child: FittedBox(
    fit: BoxFit.scaleDown,
    alignment: Alignment.centerLeft,
    child: Text(text, maxLines: 1, style: style),
  ),
);

/// Satu baris transaksi di detail aset, ala riwayat Stockbit: empat kolom
/// tetap (aksi + kode, nominal, harga, tanggal) supaya rata antarbaris.
/// Catatan tampil kecil di bawah aksi. Ketuk untuk mengubah, geser ke kiri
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

    final typeColor = tx.type == TxType.sell
        ? AppColors.negativeOf(context)
        : AppColors.positiveOf(context);

    final totalIdr = switch (tx.type) {
      TxType.buy when isCash => tx.quantity,
      TxType.sell when isCash => tx.quantity,
      TxType.buy => (tx.amount + tx.fee) * tx.fxRateToIdr,
      TxType.sell || TxType.dividend => (tx.amount - tx.fee) * tx.fxRateToIdr,
    };

    final hasPrice = !isCash && tx.type != TxType.dividend;
    final typeName = transactionTypeLabel(l10n, tx.type, isCash: isCash);
    final amountText = hide ? maskedBalance : formatNumber(totalIdr);
    final priceText = !hasPrice
        ? '-'
        : hide
        ? maskedBalance
        : formatPrice(tx.pricePerUnit, tx.priceCurrency);
    final dateText = formatShortDate(tx.occurredAt, locale);
    final note = tx.note?.trim();

    final bodyStyle = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurface,
    );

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
        child: Semantics(
          container: true,
          excludeSemantics: true,
          label: [
            typeName,
            amountText,
            if (hasPrice) '${l10n.txSemanticsPrice} $priceText',
            dateText,
          ].join(', '),
          child: DecoratedBox(
            decoration: BoxDecoration(
              border: Border(
                bottom: BorderSide(color: theme.colorScheme.outlineVariant),
              ),
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 56),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
                child: _TxColumns(
                  cells: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _cellText(
                          '${typeName.toUpperCase()} ${asset.code}',
                          bodyStyle?.copyWith(color: typeColor),
                        ),
                        if (note != null && note.isNotEmpty)
                          Text(
                            note,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: muted,
                              fontWeight: FontWeight.w400,
                            ),
                          ),
                      ],
                    ),
                    _cellText(amountText, bodyStyle),
                    _cellText(priceText, bodyStyle),
                    _cellText(dateText, bodyStyle),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Riwayat transaksi aset ala "History" Stockbit: satu tabel datar dengan
/// judul kolom, terbaru dulu.
class TransactionHistory extends StatelessWidget {
  const TransactionHistory({
    required this.transactions,
    required this.asset,
    required this.onTapTransaction,
    super.key,
  });

  final List<Tx> transactions;
  final Asset asset;
  final void Function(Tx tx) onTapTransaction;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final headerStyle = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurface,
    );
    final sorted = [...transactions]
      ..sort((a, b) => b.occurredAt.compareTo(a.occurredAt));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Tiap baris sudah membacakan isinya sendiri ke pembaca layar.
        ExcludeSemantics(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
            child: _TxColumns(
              cells: [
                for (final title in [
                  l10n.txTableActionHeader,
                  l10n.txTableAmountHeader,
                  l10n.txTablePriceHeader,
                  l10n.txTableDateHeader,
                ])
                  _cellText(title.toUpperCase(), headerStyle),
              ],
            ),
          ),
        ),
        const Divider(),
        for (final tx in sorted)
          TransactionTile(
            tx: tx,
            asset: asset,
            onTap: () => onTapTransaction(tx),
          ),
      ],
    );
  }
}
