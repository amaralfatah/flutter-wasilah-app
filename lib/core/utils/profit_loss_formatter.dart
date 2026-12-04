import 'package:flutter/material.dart';
import 'package:sararia_portfolio/core/theme/app_colors.dart';
import 'package:sararia_portfolio/l10n/l10n_extensions.dart';

/// `Untung` atau `Rugi` sesuai tanda [profitLoss]; rugi untuk impas juga,
/// supaya label tetap tegas alih-alih ambigu "Untung/Rugi".
String profitLossLabel(BuildContext context, double profitLoss) {
  final l10n = context.l10n;
  return profitLoss < 0 ? l10n.profitLossLossLabel : l10n.profitLossGainLabel;
}

/// Hijau untuk untung, merah untuk rugi, `null` (warna teks bawaan) untuk
/// impas.
Color? profitLossColorOf(BuildContext context, double profitLoss) {
  if (profitLoss > 0) {
    return AppColors.positiveOf(context);
  }
  if (profitLoss < 0) {
    return AppColors.negativeOf(context);
  }

  return null;
}
