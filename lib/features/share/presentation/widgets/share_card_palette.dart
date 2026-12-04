import 'package:flutter/material.dart';
import 'package:sararia_portfolio/features/share/data/share_card_models.dart';

/// Token warna kartu share v7 — hitam/putih netral ala Stockbit, hijau/merah
/// hanya untuk naik-turun.
@immutable
class ShareCardPalette {
  const ShareCardPalette({
    required this.background,
    required this.foreground,
    required this.muted,
    required this.faint,
    required this.line,
    required this.border,
    required this.up,
    required this.down,
    required this.categoryColors,
    required this.chartFillAlpha,
  });

  factory ShareCardPalette.of(ShareCardThemeMode mode) {
    return mode == ShareCardThemeMode.dark ? dark : light;
  }

  final Color background;
  final Color foreground;
  final Color muted;
  final Color faint;
  final Color line;
  final Color border;
  final Color up;
  final Color down;
  final List<Color> categoryColors;

  /// Opasitas awal arsiran di bawah kurva; tema gelap butuh lebih pekat
  /// supaya arsirannya tetap terlihat.
  final double chartFillAlpha;

  Color toneOf({required bool isNegative}) => isNegative ? down : up;

  Color categoryColorAt(int index) =>
      categoryColors[index % categoryColors.length];

  /// Warna irisan aset: rona kategorinya, digeser terang-gelap bergantian
  /// untuk aset ke-2, ke-3, dst. dalam kategori yang sama.
  Color categoryShadeAt(int categoryIndex, int shade) {
    final base = categoryColorAt(categoryIndex);
    if (shade <= 0) {
      return base;
    }
    const steps = [0.16, -0.14, 0.28, -0.24];
    final delta = steps[(shade - 1) % steps.length];
    final hsl = HSLColor.fromColor(base);
    // Saturasi diturunkan sedikit supaya gradasi terang tidak terlihat neon.
    return hsl
        .withLightness((hsl.lightness + delta).clamp(0.18, 0.86))
        .withSaturation(hsl.saturation * 0.72)
        .toColor();
  }

  static const ShareCardPalette dark = ShareCardPalette(
    background: Color(0xFF0F0F0F),
    foreground: Color(0xFFF4F4F4),
    muted: Color(0xFF9A9A9A),
    faint: Color(0xFF5C5C5C),
    line: Color(0xFF242424),
    border: Color(0xFF262626),
    up: Color(0xFF1DB97A),
    down: Color(0xFFF04452),
    // Selaras dengan AppColors._categoryPaletteDark (urutan
    // AssetCategory.index)
    categoryColors: [
      Color(0xFF8B5CF6),
      Color(0xFF00AB6B),
      Color(0xFF3B82F6),
      Color(0xFF3DD9B4),
      Color(0xFF22B8CF),
      Color(0xFF9E9E9E),
      Color(0xFF616161),
    ],
    chartFillAlpha: 0.32,
  );

  static const ShareCardPalette light = ShareCardPalette(
    background: Color(0xFFFFFFFF),
    foreground: Color(0xFF141414),
    muted: Color(0xFF6E6E6E),
    faint: Color(0xFFB5B5B5),
    line: Color(0xFFECECEC),
    border: Color(0xFFE4E4E4),
    up: Color(0xFF00995C),
    down: Color(0xFFD92D3A),
    // Selaras dengan AppColors._categoryPaletteLight
    categoryColors: [
      Color(0xFF7C4DFF),
      Color(0xFF00A062),
      Color(0xFF2F6FEB),
      Color(0xFF1FB894),
      Color(0xFF0E9AB0),
      Color(0xFF8C8C8C),
      Color(0xFF5E5E5E),
    ],
    chartFillAlpha: 0.18,
  );
}
