import 'package:flutter/material.dart';
import 'package:sararia_portfolio/l10n/l10n_extensions.dart';
import 'package:sararia_portfolio/shared/widgets/line_icon.dart';

/// Tombol ikon di kanan top bar. Ukuran dan warnanya dari `appBarTheme`;
/// geserannya menyamakan titik tengah ikon dengan top bar Stockbit.
class AppBarAction extends StatelessWidget {
  const AppBarAction({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    super.key,
  });

  final LineIcon icon;
  final String tooltip;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      onPressed: onPressed,
      tooltip: tooltip,
      padding: const EdgeInsets.only(left: 4, top: 4),
      icon: icon,
    );
  }
}

/// Tombol bagikan di top bar.
class ShareButton extends StatelessWidget {
  const ShareButton({required this.onPressed, super.key});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return AppBarAction(
      icon: const LineIcon.share(),
      tooltip: context.l10n.shareActionTooltip,
      onPressed: onPressed,
    );
  }
}
