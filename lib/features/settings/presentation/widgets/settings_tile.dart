import 'package:flutter/material.dart';
import 'package:sararia_portfolio/core/theme/app_spacing.dart';
import 'package:sararia_portfolio/shared/widgets/app_section_band.dart';

class SettingsSectionHeader extends StatelessWidget {
  const SettingsSectionHeader(this.label, {super.key});

  final String label;

  // Pita judul grup ala Stockbit ("Trending"): latar sedikit lebih terang,
  // label tebal, selebar layar.
  @override
  Widget build(BuildContext context) => AppSectionBand(label: label);
}

const double _iconSize = 22;

/// Jarak kiri teks judul: padding baris + ikon + jarak ikon-teks. Dipakai
/// juga sebagai indent [SettingsDivider] supaya garisnya sejajar teks.
const double _textInset = AppSpacing.xl + _iconSize + AppSpacing.lg;

/// Lebar switch ringkas di area kanan baris.
const double _switchWidth = 40;

class SettingsTile extends StatelessWidget {
  const SettingsTile({
    required this.icon,
    required this.title,
    required this.onTap,
    super.key,
    this.subtitle,
    this.value,
    this.trailing,
    this.color,
  });

  final IconData icon;
  final String title;

  /// Teks kecil di bawah judul.
  final String? subtitle;

  /// Teks kecil di kiri chevron, untuk nilai pilihan aktif.
  final String? value;
  final Widget? trailing;
  final Color? color;

  /// `null` menonaktifkan baris.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final mutedColor = theme.colorScheme.onSurfaceVariant;
    final enabled = onTap != null;

    return InkWell(
      onTap: onTap,
      child: Opacity(
        opacity: enabled ? 1 : 0.5,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 56),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.xl,
              AppSpacing.md,
              AppSpacing.lg,
              AppSpacing.md,
            ),
            child: Row(
              children: [
                Icon(icon, size: _iconSize, color: color ?? mutedColor),
                const SizedBox(width: AppSpacing.lg),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: color,
                        ),
                      ),
                      if (subtitle != null) ...[
                        const SizedBox(height: 2),
                        Text(
                          subtitle!,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: mutedColor,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                if (value != null) ...[
                  const SizedBox(width: AppSpacing.sm),
                  Text(
                    value!,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: mutedColor,
                    ),
                  ),
                ],
                const SizedBox(width: AppSpacing.sm),
                // Chevron, switch, dan progress sama-sama rata kanan pada
                // padding baris, jadi ujung kanannya sejajar di semua baris.
                trailing ??
                    Icon(Icons.chevron_right, size: 20, color: mutedColor),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class SettingsDivider extends StatelessWidget {
  const SettingsDivider({super.key});

  @override
  Widget build(BuildContext context) {
    return const Divider(indent: _textInset);
  }
}

/// Switch ringkas untuk baris pengaturan: lebih kecil dari Switch bawaan
/// dan pas di area kanan baris, sejajar dengan chevron.
class SettingsSwitch extends StatelessWidget {
  const SettingsSwitch({
    required this.value,
    required this.onChanged,
    super.key,
  });

  final bool value;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: _switchWidth,
      height: 24,
      child: FittedBox(
        alignment: Alignment.centerRight,
        child: Switch(
          value: value,
          onChanged: onChanged,
          materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
        ),
      ),
    );
  }
}

class SettingsTileProgress extends StatelessWidget {
  const SettingsTileProgress({super.key});

  @override
  Widget build(BuildContext context) {
    return const SizedBox.square(
      dimension: 20,
      child: CircularProgressIndicator(strokeWidth: 2),
    );
  }
}
