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
    required this.assetColors,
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
  final List<Color> assetColors;

  Color toneOf({required bool isNegative}) => isNegative ? down : up;

  Color categoryColorAt(int index) =>
      categoryColors[index % categoryColors.length];

  Color assetColorAt(int index) => assetColors[index % assetColors.length];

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
    // Palet irisan aset v7
    assetColors: [
      Color(0xFF00AB6B),
      Color(0xFF5FCFA5),
      Color(0xFF8B5CF6),
      Color(0xFF22B8CF),
      Color(0xFF3B82F6),
      Color(0xFFA1A1AA),
    ],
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
    assetColors: [
      Color(0xFF00A062),
      Color(0xFF3FB88A),
      Color(0xFF7C4DFF),
      Color(0xFF0E9AB0),
      Color(0xFF2F6FEB),
      Color(0xFF8C8C8C),
    ],
  );
}
