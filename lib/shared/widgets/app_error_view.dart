import 'package:flutter/material.dart';
import 'package:sararia_portfolio/l10n/l10n_extensions.dart';
import 'package:sararia_portfolio/shared/widgets/app_empty_state.dart';

/// [AppEmptyState] untuk data yang gagal dimuat, dengan ikon merah dan tombol
/// coba lagi.
class AppErrorView extends StatelessWidget {
  const AppErrorView({super.key, this.title, this.message, this.onRetry});

  final String? title;
  final String? message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    return AppEmptyState(
      icon: Icons.error_outline,
      iconColor: Theme.of(context).colorScheme.error,
      title: title ?? l10n.appErrorDefaultTitle,
      // Datanya tersimpan lokal, jadi menyuruh user memeriksa koneksi hanya
      // mengarahkan ke penyebab yang salah.
      message: message ?? l10n.appErrorDefaultMessage,
      actionLabel: l10n.appErrorRetryButtonLabel,
      onAction: onRetry,
    );
  }
}
