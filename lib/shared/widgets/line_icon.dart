import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// Ikon garis Feather (MIT), set yang sama dengan yang dipakai Stockbit. Warna
/// dan ukurannya mengikuti [IconTheme]; tebal garisnya tetap 1,5 dp.
class LineIcon extends StatelessWidget {
  const LineIcon.home({super.key})
    : _shapes =
          '<path d="M3 9l9-7 9 7v11a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2z"/> '
          '<path d="M9 22V12h6v10"/>';

  const LineIcon.pieChart({super.key})
    : _shapes =
          '<path d="M21.21 15.89A10 10 0 1 1 8 2.83"/> '
          '<path d="M22 12A10 10 0 0 0 12 2v10z"/>';

  const LineIcon.target({super.key})
    : _shapes =
          '<circle cx="12" cy="12" r="10"/> '
          '<circle cx="12" cy="12" r="6"/> '
          '<circle cx="12" cy="12" r="2"/>';

  const LineIcon.share({super.key})
    : _shapes =
          '<path d="M4 12v8a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2v-8"/> '
          '<path d="M16 6l-4-4-4 4"/> '
          '<path d="M12 2v13"/>';

  const LineIcon.settings({super.key})
    : _shapes =
          '<circle cx="12" cy="12" r="3"/> '
          '<path d="M19.4 15a1.65 1.65 0 0 0 .33 1.82l.06.06a2 2 0 0 1 0 2.83 '
          '2 2 0 0 1-2.83 0l-.06-.06a1.65 1.65 0 0 0-1.82-.33 1.65 1.65 0 0 0 '
          '-1 1.51V21a2 2 0 0 1-2 2 2 2 0 0 1-2-2v-.09A1.65 1.65 0 0 0 9 19.4a '
          '1.65 1.65 0 0 0-1.82.33l-.06.06a2 2 0 0 1-2.83 0 2 2 0 0 1 0-2.83l '
          '.06-.06a1.65 1.65 0 0 0 .33-1.82 1.65 1.65 0 0 0-1.51-1H3a2 2 0 0 1 '
          '-2-2 2 2 0 0 1 2-2h.09A1.65 1.65 0 0 0 4.6 9a1.65 1.65 0 0 0-.33 '
          '-1.82l-.06-.06a2 2 0 0 1 0-2.83 2 2 0 0 1 2.83 0l.06.06a1.65 1.65 0 '
          '0 0 1.82.33H9a1.65 1.65 0 0 0 1-1.51V3a2 2 0 0 1 2-2 2 2 0 0 1 2 2v '
          '.09a1.65 1.65 0 0 0 1 1.51 1.65 1.65 0 0 0 1.82-.33l.06-.06a2 2 0 0 '
          '1 2.83 0 2 2 0 0 1 0 2.83l-.06.06a1.65 1.65 0 0 0-.33 1.82V9a1.65 '
          '1.65 0 0 0 1.51 1H21a2 2 0 0 1 2 2 2 2 0 0 1-2 2h-.09a1.65 1.65 0 0 '
          '0-1.51 1z"/>';

  final String _shapes;

  @override
  Widget build(BuildContext context) {
    final theme = IconTheme.of(context);
    final size = theme.size ?? 24;
    return SvgPicture.string(
      '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" '
      'fill="none" stroke="#000" stroke-width="${36 / size}" '
      'stroke-linecap="round" '
      'stroke-linejoin="round">$_shapes</svg>',
      width: size,
      height: size,
      colorFilter: ColorFilter.mode(
        theme.color ?? Theme.of(context).colorScheme.onSurface,
        BlendMode.srcIn,
      ),
      excludeFromSemantics: true,
    );
  }
}
