import 'package:flutter/material.dart';
import 'package:sararia_portfolio/core/theme/app_spacing.dart';
import 'package:sararia_portfolio/core/utils/percentage_formatter.dart';
import 'package:sararia_portfolio/core/utils/profit_loss_formatter.dart';

const double _boxHeight = 36;

/// Kotak legenda ala Stockbit: garis warna 3px di kiri, nama di kiri, persen
/// return di kanan. Dipakai di Beranda dan halaman Perbandingan.
///
/// Bila [onTap] ada, kotak berperan sebagai tombol; [visible] `false`
/// membuatnya redup (garis disembunyikan di grafik).
class ComparisonLegendBox extends StatelessWidget {
  const ComparisonLegendBox({
    required this.color,
    required this.label,
    required this.percent,
    super.key,
    this.visible = true,
    this.onTap,
    this.toggleable = false,
  });

  final Color color;
  final String label;
  final double? percent;
  final bool visible;
  final VoidCallback? onTap;

  /// `true` bila ketukan menyalakan/mematikan garis di grafik, bukan
  /// membuka halaman; hanya saat itu status terpilih diumumkan.
  final bool toggleable;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = percent;
    final radius = BorderRadius.circular(8);

    Widget box = Opacity(
      opacity: visible ? 1 : 0.4,
      child: Container(
        height: _boxHeight,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          borderRadius: radius,
          border: Border.all(color: theme.colorScheme.outlineVariant),
        ),
        child: Row(
          children: [
            Container(
              width: 3,
              margin: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w400,
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Text(
              p == null ? '-' : formatSignedPercentage(p),
              style: theme.textTheme.bodyMedium?.copyWith(
                color: p == null
                    ? theme.colorScheme.onSurfaceVariant
                    : profitLossColorOf(context, p),
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(width: AppSpacing.md),
          ],
        ),
      ),
    );
    // Ruang atas-bawah menjaga area sentuh 48 dp; sekaligus jarak antarbaris.
    box = Padding(
      padding: const EdgeInsets.symmetric(
        vertical: (kMinInteractiveDimension - _boxHeight) / 2,
      ),
      child: box,
    );
    if (onTap != null) {
      box = Semantics(
        button: true,
        selected: toggleable ? visible : null,
        child: InkWell(onTap: onTap, borderRadius: radius, child: box),
      );
    }
    return box;
  }
}

/// Kotak legenda dua kolom; baris terakhir ganjil diisi ruang kosong.
class ComparisonLegendGrid extends StatelessWidget {
  const ComparisonLegendGrid({required this.children, super.key});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
      child: Column(
        children: [
          for (var i = 0; i < children.length; i += 2) ...[
            Row(
              children: [
                Expanded(child: children[i]),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: i + 1 < children.length
                      ? children[i + 1]
                      : const SizedBox.shrink(),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
