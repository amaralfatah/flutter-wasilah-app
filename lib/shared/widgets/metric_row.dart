import 'package:flutter/material.dart';
import 'package:sararia_portfolio/core/theme/app_spacing.dart';
import 'package:sararia_portfolio/shared/widgets/app_sheet.dart';

/// Baris label abu di kiri dan nilai di kanan, isi semua kartu rincian.
class MetricRow extends StatelessWidget {
  const MetricRow({
    required this.label,
    required this.value,
    this.valueColor,
    this.caption,
    this.leadingValue,
    this.onInfo,
    super.key,
  });

  final String label;
  final String value;
  final Color? valueColor;

  /// Keterangan kecil di bawah nilai.
  final String? caption;

  /// Gambar kecil di kiri nilai, mis. cincin persentase.
  final Widget? leadingValue;

  /// Bila diisi, ada ikon info di sebelah label.
  final VoidCallback? onInfo;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;

    return Padding(
      padding: EdgeInsets.symmetric(
        // Ikon info sudah membawa ruangnya sendiri.
        vertical: onInfo == null ? AppSpacing.sm : 0,
      ),
      child: Row(
        children: [
          Expanded(
            child: Row(
              children: [
                Flexible(
                  child: Text(
                    label,
                    style: theme.textTheme.bodyMedium?.copyWith(color: muted),
                  ),
                ),
                if (onInfo case final onInfo?) InfoButton(onPressed: onInfo),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          if (leadingValue case final leading?) ...[
            leading,
            const SizedBox(width: AppSpacing.sm),
          ],
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                value,
                textAlign: TextAlign.end,
                style: theme.textTheme.bodyMedium?.copyWith(color: valueColor),
              ),
              if (caption case final caption?)
                Text(
                  caption,
                  textAlign: TextAlign.end,
                  style: theme.textTheme.bodySmall?.copyWith(color: muted),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
