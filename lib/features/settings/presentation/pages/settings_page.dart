import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:sararia_portfolio/core/router/route_names.dart';
import 'package:sararia_portfolio/core/theme/app_spacing.dart';
import 'package:sararia_portfolio/features/backup/presentation/widgets/backup_section.dart';
import 'package:sararia_portfolio/features/portfolio/providers/hide_small_holdings_provider.dart';
import 'package:sararia_portfolio/features/settings/presentation/widgets/settings_tile.dart';
import 'package:sararia_portfolio/features/settings/providers/locale_provider.dart';
import 'package:sararia_portfolio/features/settings/providers/theme_mode_provider.dart';
import 'package:sararia_portfolio/l10n/app_localizations.dart';
import 'package:sararia_portfolio/l10n/l10n_extensions.dart';
import 'package:sararia_portfolio/shared/widgets/app_section_band.dart';
import 'package:sararia_portfolio/shared/widgets/app_select_field.dart';
import 'package:sararia_portfolio/shared/widgets/app_switch.dart';
import 'package:sararia_portfolio/shared/widgets/line_icon.dart';
import 'package:sararia_portfolio/shared/widgets/section_title.dart';

class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  // Samakan dengan `version` di pubspec.yaml setiap rilis.
  static const _appVersion = '1.5.1+10';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeModeProvider);
    final locale = ref.watch(localeProvider);
    final hideSmall = ref.watch(hideSmallHoldingsProvider);
    final hideSmallController = ref.read(hideSmallHoldingsProvider.notifier);
    final l10n = context.l10n;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.settingsTitle)),
      body: ListView(
        padding: const EdgeInsets.only(bottom: AppSpacing.xxl),
        children: [
          SectionTitle(title: l10n.settingsDisplaySection),
          SettingsTile(
            icon: const LineIcon.moon(),
            title: l10n.settingsDarkMode,
            value: _themeModeLabel(l10n, themeMode),
            onTap: () => unawaited(
              _showThemeModePicker(context, ref, themeMode),
            ),
          ),
          const SettingsDivider(),
          SettingsTile(
            icon: const LineIcon.globe(),
            title: l10n.settingsLanguageLabel,
            value: _localeLabel(l10n, locale),
            onTap: () => unawaited(_showLanguagePicker(context, ref, locale)),
          ),
          const AppSectionBand(),
          SectionTitle(title: l10n.settingsDataSection),
          SettingsTile(
            icon: const LineIcon.archive(),
            title: l10n.settingsAssetsLabel,
            onTap: () => unawaited(context.push(RouteNames.masterAssets)),
          ),
          const SettingsDivider(),
          SettingsTile(
            icon: const LineIcon.clock(),
            title: l10n.rebuildTitle,
            subtitle: l10n.rebuildSettingsSubtitle,
            onTap: () => unawaited(context.push(RouteNames.rebuildHistory)),
          ),
          const SettingsDivider(),
          SettingsTile(
            icon: const LineIcon.eyeOff(),
            title: l10n.hideSmallHoldingsLabel,
            subtitle: l10n.hideSmallHoldingsSubtitle,
            trailing: AppSwitch(
              value: hideSmall,
              onChanged: (enabled) =>
                  unawaited(hideSmallController.setEnabled(enabled: enabled)),
            ),
            onTap: () => unawaited(
              hideSmallController.setEnabled(enabled: !hideSmall),
            ),
          ),
          const AppSectionBand(),
          SectionTitle(title: l10n.settingsBackupSection),
          const BackupSection(),
          const AppSectionBand(),
          SectionTitle(title: l10n.settingsAppSection),
          SettingsTile(
            icon: const LineIcon.info(),
            title: l10n.settingsAboutApp,
            onTap: () => showAboutDialog(
              context: context,
              applicationName: 'Sararia Portfolio',
              applicationVersion: _appVersion,
            ),
          ),
        ],
      ),
    );
  }

  String _themeModeLabel(AppLocalizations l10n, ThemeMode mode) {
    return switch (mode) {
      ThemeMode.light => l10n.themeLight,
      ThemeMode.dark => l10n.themeDark,
      ThemeMode.system => l10n.themeSystem,
    };
  }

  Future<void> _showThemeModePicker(
    BuildContext context,
    WidgetRef ref,
    ThemeMode current,
  ) async {
    final l10n = context.l10n;
    final picked = await showOptionsSheet<ThemeMode>(
      context,
      title: l10n.settingsDarkMode,
      options: [
        for (final mode in ThemeMode.values)
          AppSelectOption(value: mode, label: _themeModeLabel(l10n, mode)),
      ],
      selected: current,
    );
    if (picked != null) {
      await ref.read(themeModeProvider.notifier).updateThemeMode(picked);
    }
  }

  String _localeLabel(AppLocalizations l10n, Locale? locale) {
    return switch (locale?.languageCode) {
      'id' => l10n.languageIndonesian,
      'en' => l10n.languageEnglish,
      _ => l10n.languageSystem,
    };
  }

  Future<void> _showLanguagePicker(
    BuildContext context,
    WidgetRef ref,
    Locale? current,
  ) async {
    final l10n = context.l10n;
    // Pilihan "ikuti sistem" tersimpan sebagai `null`, sedangkan `null` dari
    // sheet berarti ditutup tanpa memilih; jadi kode bahasanya diwakili ''.
    final picked = await showOptionsSheet<String>(
      context,
      title: l10n.settingsLanguageLabel,
      options: [
        AppSelectOption(value: '', label: l10n.languageSystem),
        AppSelectOption(value: 'id', label: l10n.languageIndonesian),
        AppSelectOption(value: 'en', label: l10n.languageEnglish),
      ],
      selected: current?.languageCode ?? '',
    );
    if (picked != null) {
      await ref
          .read(localeProvider.notifier)
          .updateLocale(picked.isEmpty ? null : Locale(picked));
    }
  }
}
