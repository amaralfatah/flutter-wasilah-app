import 'package:flutter/material.dart';
import 'package:sararia_portfolio/core/theme/app_spacing.dart';

/// Baris perubahan di bawah angka utama: "+Rp1.230.000 (+0,99%)" berwarna,
/// lalu keterangan abu ("1 bulan terakhir").
class ChangeLine extends StatelessWidget {
  const ChangeLine({
    required this.text,
    required this.color,
    required this.label,
    super.key,
  });

  final String text;

  /// `null` memakai warna teks biasa, mis. perubahan nol.
  final Color? color;
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    // Wrap, bukan Row + ellipsis: angka tidak boleh terpotong. Bila tidak
    // muat satu baris, keterangannya turun ke baris berikutnya.
    return Wrap(
      spacing: AppSpacing.sm,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text(
          text,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: color,
            fontWeight: FontWeight.w600,
          ),
        ),
        Text(
          label,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}
