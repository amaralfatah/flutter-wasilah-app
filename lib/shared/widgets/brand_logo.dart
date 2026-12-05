import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:sararia_portfolio/core/theme/app_colors.dart';

/// Logo top bar bersusunan seperti Stockbit: wordmark "Sararia" dengan glyph
/// pie Sararia Portfolio terangkat di kanan atasnya. Huruf dan warnanya
/// mengikuti `sararia-logo/FAMILY.md`; path glyph sama dengan
/// `assets/icon/logo-pakaya.svg`.
class BrandLogo extends StatelessWidget {
  const BrandLogo({super.key});

  static const _size = 24.0;

  static String _hex(Color color) =>
      '#${(color.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}';

  @override
  Widget build(BuildContext context) {
    final ink = Theme.of(context).colorScheme.onSurface;
    const accent = AppColors.accent;

    String slice(String path, Color color) =>
        '<path d="$path" fill="${_hex(color)}" stroke="${_hex(color)}" '
        'stroke-width="16" stroke-linejoin="round"/>';

    final glyph =
        '<svg xmlns="http://www.w3.org/2000/svg" viewBox="175 190 647 647">'
        '${slice('M503.9 539 L785.1 539 A290 290 0 0 1 282.4 712.1 Z', ink)}'
        '${slice('M473 504.8 L254 675.9 A290 290 0 0 1 473 226.9 Z', ink)}'
        '${slice('M547.3 464.7 V198.6 A290 290 0 0 1 813.4 464.7 Z', accent)}'
        '</svg>';

    // Mengecil di layar sempit, tidak terpotong.
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Stack(
        children: [
          // Ruang di atas huruf untuk glyph, yang bertengger di atas "a"
          // terakhir seperti tanda di wordmark Stockbit.
          Padding(
            padding: const EdgeInsets.only(top: 16, right: 3),
            child: Text(
              'Sararia',
              // Pembaca layar tetap menyebut nama lengkap aplikasinya.
              semanticsLabel: 'Sararia Portfolio',
              // Logo, bukan teks bacaan: ukurannya tetap.
              textScaler: TextScaler.noScaling,
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: _size,
                height: 1.2,
                fontWeight: FontWeight.w600,
                letterSpacing: -0.045 * _size,
                color: ink,
              ),
            ),
          ),
          Positioned(
            top: 9,
            right: 0,
            child: SvgPicture.string(
              glyph,
              width: 15,
              height: 15,
              excludeFromSemantics: true,
            ),
          ),
        ],
      ),
    );
  }
}
