import 'package:flutter/material.dart';

/// Switch ringkas, dipakai di semua halaman: lebih kecil dari Switch bawaan
/// dan pas di area kanan baris, sejajar dengan chevron.
class AppSwitch extends StatelessWidget {
  const AppSwitch({
    required this.value,
    required this.onChanged,
    super.key,
  });

  final bool value;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 40,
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

/// Baris isian dengan [AppSwitch] di kanan; seluruh barisnya bisa diketuk.
class AppSwitchTile extends StatelessWidget {
  const AppSwitchTile({
    required this.title,
    required this.value,
    required this.onChanged,
    this.subtitle,
    super.key,
  });

  final String title;
  final String? subtitle;
  final bool value;

  /// `null` menonaktifkan baris.
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    final onChanged = this.onChanged;
    return MergeSemantics(
      child: ListTile(
        contentPadding: EdgeInsets.zero,
        enabled: onChanged != null,
        title: Text(title),
        subtitle: subtitle == null ? null : Text(subtitle!),
        trailing: AppSwitch(value: value, onChanged: onChanged),
        onTap: onChanged == null ? null : () => onChanged(!value),
      ),
    );
  }
}
