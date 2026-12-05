import 'package:flutter/material.dart';
import 'package:sararia_portfolio/l10n/l10n_extensions.dart';
import 'package:sararia_portfolio/shared/widgets/line_icon.dart';

/// Tombol bagikan di top bar. Ukuran dan warnanya dari `appBarTheme`;
/// geserannya menyamakan titik tengah ikon dengan top bar Stockbit.
class ShareButton extends StatelessWidget {
  const ShareButton({required this.onPressed, super.key});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      onPressed: onPressed,
      tooltip: context.l10n.shareActionTooltip,
      padding: const EdgeInsets.only(left: 4, top: 4),
      icon: const LineIcon.share(),
    );
  }
}
