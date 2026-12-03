import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_wasilah_app/features/portfolio/providers/hide_balance_provider.dart';

/// Membungkus elemen angka/nominal agar ketukan langsung menyembunyikan atau
/// menampilkan saldo tanpa perlu tombol ikon terpisah.
class BalanceVisibilityTap extends ConsumerWidget {
  const BalanceVisibilityTap({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () =>
          unawaited(ref.read(hideBalanceProvider.notifier).toggle()),
      child: child,
    );
  }
}
