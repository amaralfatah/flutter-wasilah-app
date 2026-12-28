import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sararia_portfolio/core/errors/app_exceptions.dart';
import 'package:sararia_portfolio/core/theme/app_spacing.dart';
import 'package:sararia_portfolio/core/utils/date_formatter.dart';
import 'package:sararia_portfolio/features/backup/data/drive_backup_service.dart';
import 'package:sararia_portfolio/features/backup/providers/backup_controller.dart';
import 'package:sararia_portfolio/l10n/l10n_extensions.dart';
import 'package:sararia_portfolio/shared/widgets/app_empty_state.dart';
import 'package:sararia_portfolio/shared/widgets/app_error_view.dart';
import 'package:sararia_portfolio/shared/widgets/app_loading.dart';
import 'package:sararia_portfolio/shared/widgets/confirm_dialog.dart';
import 'package:sararia_portfolio/shared/widgets/line_icon.dart';

final AutoDisposeFutureProvider<List<DriveBackupFile>> _backupListProvider =
    FutureProvider.autoDispose<List<DriveBackupFile>>((
      ref,
    ) {
      return ref.read(backupControllerProvider.notifier).listBackups();
    });

class RestorePage extends ConsumerWidget {
  const RestorePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final backupsAsync = ref.watch(_backupListProvider);
    final isRestoring = ref.watch(
      backupControllerProvider.select((state) => state.isRestoring),
    );
    // Backup/restore lain yang sedang jalan juga mengunci daftar, supaya tap
    // kedua tidak berujung RestoreInProgressException.
    final isBusy = ref.watch(
      backupControllerProvider.select((state) => state.isBusy),
    );
    final l10n = context.l10n;

    return PopScope(
      // Jangan tinggalkan halaman di tengah unduh & penggantian database.
      canPop: !isRestoring,
      child: Scaffold(
        appBar: AppBar(title: Text(l10n.restoreTitle)),
        body: SafeArea(
          child: Stack(
            children: [
              Positioned.fill(
                child: backupsAsync.when(
                  loading: () => const AppLoading(),
                  error: (error, stackTrace) => AppErrorView(
                    title: l10n.backupListLoadFailedTitle,
                    onRetry: () => ref.invalidate(_backupListProvider),
                  ),
                  data: (backups) {
                    if (backups.isEmpty) {
                      return AppEmptyState(
                        title: l10n.emptyBackupTitle,
                        message: l10n.emptyBackupMessage,
                        icon: Icons.cloud_off_outlined,
                      );
                    }
                    return ListView.separated(
                      padding: const EdgeInsets.symmetric(
                        vertical: AppSpacing.sm,
                      ),
                      itemCount: backups.length,
                      separatorBuilder: (_, _) => const Divider(),
                      itemBuilder: (context, index) {
                        final backup = backups[index];
                        return ListTile(
                          enabled: !isBusy,
                          leading: const LineIcon.file(),
                          title: Text(
                            formatFullDateTime(
                              backup.createdAt,
                              Localizations.localeOf(context),
                            ),
                          ),
                          subtitle: Text(_formatFileSize(backup.sizeBytes)),
                          onTap: () => _confirmRestore(context, ref, backup),
                        );
                      },
                    );
                  },
                ),
              ),
              if (isRestoring) const _RestoringOverlay(),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _confirmRestore(
    BuildContext context,
    WidgetRef ref,
    DriveBackupFile backup,
  ) async {
    final l10n = context.l10n;
    final confirmed = await showConfirmDialog(
      context,
      title: l10n.restoreDataTitle,
      message: l10n.restoreDataMessage(
        formatFullDateTime(backup.createdAt, Localizations.localeOf(context)),
      ),
      confirmLabel: l10n.restoreLabel,
      isDestructive: true,
    );

    if (!confirmed || !context.mounted) {
      return;
    }

    try {
      await ref.read(backupControllerProvider.notifier).restore(backup.id);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.restoreSuccessMessage)),
        );
        Navigator.of(context).pop();
      }
    } on Object catch (error) {
      if (context.mounted) {
        final message = switch (error) {
          InvalidBackupFileException() => l10n.invalidBackupFileMessage,
          IncompatibleBackupVersionException() =>
            l10n.incompatibleBackupVersionMessage,
          OutdatedBackupVersionException() => l10n.outdatedBackupVersionMessage,
          RestoreVerificationFailedException() =>
            l10n.restoreVerificationFailedMessage,
          GoogleNotConnectedException() => l10n.googleNotConnectedMessage,
          GoogleAuthorizationRequiredException() =>
            l10n.googleAuthorizationRequiredMessage,
          RestoreInProgressException() => l10n.restoreInProgressMessage,
          _ => l10n.restoreFailedMessage,
        };
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(message)));
      }
    }
  }
}

/// Penghalang modal selama restore: unduh backup lalu penggantian file
/// database bisa makan waktu, dan app tak boleh disentuh di tengahnya.
class _RestoringOverlay extends StatelessWidget {
  const _RestoringOverlay();

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Positioned.fill(
      child: Stack(
        children: [
          ModalBarrier(
            dismissible: false,
            color: colorScheme.scrim.withValues(alpha: 0.32),
          ),
          Center(
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const CircularProgressIndicator(),
                    const SizedBox(height: AppSpacing.lg),
                    Text(context.l10n.restoringMessage),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

String _formatFileSize(int bytes) {
  if (bytes < 1024) {
    return '$bytes B';
  }
  if (bytes < 1024 * 1024) {
    return '${(bytes / 1024).toStringAsFixed(1)} KB';
  }
  return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
}
