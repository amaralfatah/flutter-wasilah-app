import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sararia_portfolio/features/portfolio/providers/hide_balance_provider.dart';
import 'package:sararia_portfolio/l10n/l10n_extensions.dart';

/// Ketukan menyembunyikan atau menampilkan saldo. Satu-satunya pemicunya adalah
/// total nilai portofolio di Beranda.
class BalanceVisibilityTap extends ConsumerWidget {
  const BalanceVisibilityTap({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    return Semantics(
      button: true,
      // Tanpa tombol mata, pembaca layar perlu tahu apa akibat ketukannya.
      hint: ref.watch(hideBalanceProvider)
          ? l10n.showBalanceTooltip
          : l10n.hideBalanceTooltip,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => unawaited(ref.read(hideBalanceProvider.notifier).toggle()),
        child: child,
      ),
    );
  }
}
