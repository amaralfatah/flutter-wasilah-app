import 'dart:async';
import 'dart:math' as math;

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
import 'package:sararia_portfolio/shared/widgets/balance_text.dart';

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
  const _TxColumns({required this.cells, this.widths});

  /// Aksi, tanggal, jumlah, harga, total.
  final List<Widget> cells;

  /// Lebar tiap kolom dari [_columnWidths]; tanpa ini kolom dibagi rata.
  final List<double>? widths;

  @override
  Widget build(BuildContext context) {
    final widths = this.widths;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
      child: Row(
        children: [
          for (final (index, cell) in cells.indexed) ...[
            if (index > 0) const SizedBox(width: AppSpacing.sm),
            if (widths == null)
              Expanded(child: cell)
            else
              SizedBox(width: widths[index], child: cell),
          ],
        ],
      ),
    );
  }
}

/// Lebar kolom dihitung dari isi terlebar tiap kolom. Ruang sisa dibagi
/// sebanding; bila tak muat, semua kolom menyusut dengan faktor yang sama
/// supaya ukuran huruf seragam di seluruh tabel.
List<double>? _columnWidths(
  BuildContext context,
  List<List<String>> rows,
  TextStyle? style,
  double maxWidth,
) {
  if (!maxWidth.isFinite || rows.isEmpty) {
    return null;
  }
  final columns = rows.first.length;
  final natural = List<double>.filled(columns, 0);
  final scaler = MediaQuery.textScalerOf(context);
  final direction = Directionality.of(context);
  for (final row in rows) {
    for (final (index, text) in row.indexed) {
      final painter = TextPainter(
        text: TextSpan(text: text, style: style),
        textDirection: direction,
        textScaler: scaler,
        maxLines: 1,
      )..layout();
      natural[index] = math.max(natural[index], painter.width);
      painter.dispose();
    }
  }
  final total = natural.fold<double>(0, (sum, w) => sum + w);
  // Sedikit cadangan supaya pembulatan tidak membuat Row meluap.
  final available =
      maxWidth - AppSpacing.lg * 2 - AppSpacing.sm * (columns - 1) - 1;
  if (total <= 0 || available <= 0) {
    return null;
  }
  final factor = available / total;
  return [for (final w in natural) w * factor];
}

/// Teks satu sel: mengecil hanya bila tak muat di kolomnya.
Widget _cellText(String text, TextStyle? style) => Align(
  alignment: Alignment.centerLeft,
  child: FittedBox(
    fit: BoxFit.scaleDown,
    alignment: Alignment.centerLeft,
    child: BalanceText(text, maxLines: 1, style: style),
  ),
);

/// Uang yang keluar (beli) atau masuk (jual, dividen) dalam mata uang
/// harga, sudah termasuk biaya.
double _txTotal(Tx tx) => switch (tx.type) {
  TxType.buy => tx.amount + tx.fee,
  TxType.sell || TxType.dividend => tx.amount - tx.fee,
};

bool _hasPrice(Tx tx, Asset asset) =>
    asset.category != AssetCategory.cash && tx.type != TxType.dividend;

/// Harga atau total dalam mata uang transaksi. Rupiah biasanya tanpa
/// simbol supaya tabel ringkas; [showRupiah] menambahkan `Rp` bila riwayat
/// mencampur rupiah dengan mata uang lain, agar tidak tertukar dengan `$`.
String _money(double value, String currency, {required bool showRupiah}) {
  final text = formatPrice(value, currency);
  return showRupiah && currency == 'IDR' ? 'Rp$text' : text;
}

/// `true` bila [txs] memakai lebih dari satu mata uang.
bool _mixesCurrencies(Iterable<Tx> txs) =>
    txs.map((tx) => tx.priceCurrency.trim().toUpperCase()).toSet().length > 1;

/// Teks lima sel satu transaksi: aksi, tanggal, jumlah, harga, total.
List<String> _rowTexts(
  BuildContext context,
  Tx tx,
  Asset asset, {
  required bool hide,
  bool showRupiah = false,
}) {
  final isCash = asset.category == AssetCategory.cash;
  final hasPrice = _hasPrice(tx, asset);
  final typeName = transactionTypeLabel(context.l10n, tx.type, isCash: isCash);
  return [
    '${typeName.toUpperCase()} ${asset.code}',
    formatShortDate(tx.occurredAt, Localizations.localeOf(context)),
    if (!hasPrice)
      '-'
    else if (hide)
      maskedBalance
    else
      formatQuantity(tx.quantity),
    if (!hasPrice)
      '-'
    else if (hide)
      maskedBalance
    else
      _money(tx.pricePerUnit, tx.priceCurrency, showRupiah: showRupiah),
    if (hide)
      maskedBalance
    else if (isCash)
      formatNumber(tx.quantity)
    else
      _money(_txTotal(tx), tx.priceCurrency, showRupiah: showRupiah),
  ];
}

/// Satu baris transaksi di detail aset, ala riwayat Stockbit: lima kolom
/// satu baris (aksi + kode, tanggal, jumlah, harga, total) supaya rata
/// antarbaris. Catatan dibaca di form ubah. Ketuk untuk mengubah, geser ke
/// kiri untuk menghapus.
class TransactionTile extends ConsumerWidget {
  const TransactionTile({
    required this.tx,
    required this.asset,
    required this.onTap,
    this.columnWidths,
    this.showRupiah = false,
    super.key,
  });

  final Tx tx;
  final Asset asset;
  final VoidCallback onTap;

  /// Lihat [_money]; diisi [TransactionHistory] bila mata uangnya campuran.
  final bool showRupiah;

  /// Lebar kolom bersama dari [TransactionHistory]; tanpa ini dibagi rata.
  final List<double>? columnWidths;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final hide = ref.watch(hideBalanceProvider);
    final isCash = asset.category == AssetCategory.cash;

    final typeColor = tx.type == TxType.sell
        ? AppColors.negativeOf(context)
        : AppColors.positiveOf(context);

    final hasPrice = _hasPrice(tx, asset);
    final typeName = transactionTypeLabel(l10n, tx.type, isCash: isCash);
    final [actionText, dateText, quantityText, priceText, totalText] =
        _rowTexts(context, tx, asset, hide: hide, showRupiah: showRupiah);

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
            dateText,
            if (hasPrice) '${l10n.txSemanticsQuantity} $quantityText',
            if (hasPrice) '${l10n.txSemanticsPrice} $priceText',
            '${l10n.txSemanticsTotal} $totalText',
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
                  widths: columnWidths,
                  cells: [
                    _cellText(
                      actionText,
                      bodyStyle?.copyWith(color: typeColor),
                    ),
                    _cellText(dateText, bodyStyle),
                    _cellText(quantityText, bodyStyle),
                    _cellText(priceText, bodyStyle),
                    _cellText(totalText, bodyStyle),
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
class TransactionHistory extends ConsumerWidget {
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
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final hide = ref.watch(hideBalanceProvider);
    final style = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurface,
    );
    final sorted = [...transactions]
      ..sort((a, b) => b.occurredAt.compareTo(a.occurredAt));
    final showRupiah = _mixesCurrencies(sorted);
    final headers = [
      for (final title in [
        l10n.txTableActionHeader,
        l10n.txTableDateHeader,
        l10n.txTableQuantityHeader,
        l10n.txTablePriceHeader,
        l10n.txTableTotalHeader,
      ])
        title.toUpperCase(),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final widths = _columnWidths(
          context,
          [
            headers,
            for (final tx in sorted)
              _rowTexts(
                context,
                tx,
                asset,
                hide: hide,
                showRupiah: showRupiah,
              ),
          ],
          style,
          constraints.maxWidth,
        );
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Tiap baris sudah membacakan isinya sendiri ke pembaca layar.
            ExcludeSemantics(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
                child: _TxColumns(
                  widths: widths,
                  cells: [for (final h in headers) _cellText(h, style)],
                ),
              ),
            ),
            const Divider(),
            for (final tx in sorted)
              TransactionTile(
                tx: tx,
                asset: asset,
                columnWidths: widths,
                showRupiah: showRupiah,
                onTap: () => onTapTransaction(tx),
              ),
          ],
        );
      },
    );
  }
}
