import 'package:sararia_portfolio/core/errors/app_exceptions.dart';
import 'package:sararia_portfolio/core/utils/currency_formatter.dart';
import 'package:sararia_portfolio/features/portfolio/data/models/asset.dart';
import 'package:sararia_portfolio/features/portfolio/domain/domain.dart';
import 'package:sararia_portfolio/features/portfolio/presentation/utils/price_input.dart';
import 'package:sararia_portfolio/l10n/app_localizations.dart';

/// Jumlah [quantity] dalam satuan [asset]: rupiah untuk kas, lot untuk
/// saham IDX, selain itu angka saja.
String formatAssetQuantity(
  AppLocalizations l10n,
  Asset asset,
  double quantity,
) {
  if (asset.category == AssetCategory.cash) {
    return formatCurrency(quantity);
  }
  final text = formatQuantity(quantity);
  return isLotAsset(asset) ? '$text ${l10n.txLotSuffix}' : text;
}

/// Pesan untuk pengguna saat transaksi ditolak. [txId] adalah transaksi
/// yang sedang disimpan; [deleting] bila yang dicoba adalah menghapus.
String transactionErrorMessage(
  AppLocalizations l10n,
  Object error, {
  required Asset? asset,
  String? txId,
  bool deleting = false,
}) {
  if (error is OversoldTransactionException && error.issues.isNotEmpty) {
    if (deleting) {
      return l10n.txErrorDeleteOversold;
    }
    final issue = error.issues.first;
    if (txId != null && issue.txId == cashLegIdOf(txId)) {
      return l10n.txErrorCashShort(formatCurrency(issue.available));
    }
    if (txId != null && issue.txId != txId) {
      return l10n.txErrorOversoldOther;
    }
    if (asset == null) {
      return l10n.txErrorOversoldOther;
    }
    final available = formatAssetQuantity(l10n, asset, issue.available);
    return asset.category == AssetCategory.cash
        ? l10n.txErrorOversoldCash(available)
        : l10n.txErrorOversold(available);
  }
  if (error is InvalidTransactionException) {
    return l10n.txErrorInvalid;
  }
  return l10n.txErrorGeneric;
}
