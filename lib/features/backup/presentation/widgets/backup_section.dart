import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:sararia_portfolio/core/errors/app_exceptions.dart';
import 'package:sararia_portfolio/core/router/route_names.dart';
import 'package:sararia_portfolio/core/theme/app_spacing.dart';
import 'package:sararia_portfolio/core/utils/date_formatter.dart';
import 'package:sararia_portfolio/features/backup/providers/backup_controller.dart';
import 'package:sararia_portfolio/features/settings/presentation/widgets/settings_tile.dart';
import 'package:sararia_portfolio/l10n/app_localizations.dart';
import 'package:sararia_portfolio/l10n/l10n_extensions.dart';
import 'package:sararia_portfolio/shared/widgets/app_switch.dart';
import 'package:sararia_portfolio/shared/widgets/confirm_dialog.dart';
import 'package:sararia_portfolio/shared/widgets/line_icon.dart';

class BackupSection extends ConsumerWidget {
  const BackupSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(backupControllerProvider);
    final controller = ref.read(backupControllerProvider.notifier);
    final l10n = context.l10n;

    final isConnecting =
        state.connectionStatus == BackupConnectionStatus.connecting;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (!state.isConnected)
          SettingsTile(
            icon: const LineIcon.cloud(),
            title: l10n.connectGoogleButton,
            subtitle: l10n.connectGoogleMessage,
            trailing: isConnecting ? const SettingsTileProgress() : null,
            onTap: isConnecting ? null : controller.connect,
          )
        else ...[
          SettingsTile(
            icon: const LineIcon.user(),
            // Status terhubung dipulihkan dari preferences tanpa sign-in
            // ulang, jadi email bisa kosong untuk sesi yang tersambung
            // sebelum email ikut disimpan. Baris kosong terbaca seperti bug.
            title: state.accountEmail ?? l10n.connectedAccountFallback,
            value: l10n.disconnectButton,
            onTap: state.isBusy
                ? null
                : () => _confirmDisconnect(context, controller),
          ),
          const SettingsDivider(),
          SettingsTile(
            icon: const LineIcon.refresh(),
            title: l10n.autoBackupLabel,
            trailing: AppSwitch(
              value: state.autoBackupEnabled,
              onChanged: controller.setAutoBackupEnabled,
            ),
            onTap: () =>
                controller.setAutoBackupEnabled(!state.autoBackupEnabled),
          ),
          const SettingsDivider(),
          SettingsTile(
            icon: const LineIcon.cloudUpload(),
            title: l10n.backupNowButton,
            subtitle: state.isRestoring
                ? l10n.restoringMessage
                : state.lastBackupAt == null
                ? l10n.neverBackedUpMessage
                : l10n.lastBackupMessage(
                    formatFullDateTime(
                      state.lastBackupAt!,
                      Localizations.localeOf(context),
                    ),
                  ),
            trailing: state.isBackingUp ? const SettingsTileProgress() : null,
            onTap: state.isBusy
                ? null
                : () => _confirmBackup(context, controller),
          ),
          const SettingsDivider(),
          SettingsTile(
            icon: const LineIcon.cloudDownload(),
            title: l10n.restoreFromBackupButton,
            onTap: state.isBusy
                ? null
                : () => context.push(RouteNames.backupRestore),
          ),
        ],
        if (state.error != null)
          _ErrorLine(_describeError(l10n, state.error!))
        else if (state.isConnected &&
            isBackupStale(
              now: DateTime.now(),
              lastBackupAt: state.lastBackupAt,
            ))
          _ErrorLine(l10n.backupStaleMessage(backupStaleAfter.inDays)),
      ],
    );
  }

  String _describeError(AppLocalizations l10n, Object error) {
    return switch (error) {
      GoogleConnectFailedException() => l10n.connectFailedMessage,
      BackupFailedException() => l10n.backupFailedMessage,
      GoogleNotConnectedException() => l10n.googleNotConnectedMessage,
      GoogleAuthorizationRequiredException() =>
        l10n.googleAuthorizationRequiredMessage,
      InvalidBackupFileException() => l10n.invalidBackupFileMessage,
      AutoBackupFailedException() => l10n.autoBackupFailedMessage,
      _ => l10n.backupFailedMessage,
    };
  }

  Future<void> _confirmBackup(
    BuildContext context,
    BackupController controller,
  ) async {
    final l10n = context.l10n;
    final confirmed = await showConfirmDialog(
      context,
      title: l10n.confirmBackupTitle,
      message: l10n.confirmBackupMessage,
      confirmLabel: l10n.backupLabel,
    );
    if (confirmed) {
      await controller.backupNow();
    }
  }

  Future<void> _confirmDisconnect(
    BuildContext context,
    BackupController controller,
  ) async {
    final l10n = context.l10n;
    final confirmed = await showConfirmDialog(
      context,
      title: l10n.confirmDisconnectTitle,
      message: l10n.confirmDisconnectMessage,
      confirmLabel: l10n.disconnectButton,
      isDestructive: true,
    );
    if (confirmed) {
      await controller.disconnect();
    }
  }
}

class _ErrorLine extends StatelessWidget {
  const _ErrorLine(this.message);

  final String message;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.sm,
        AppSpacing.lg,
        0,
      ),
      child: Text(
        message,
        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
          color: Theme.of(context).colorScheme.error,
        ),
      ),
    );
  }
}
