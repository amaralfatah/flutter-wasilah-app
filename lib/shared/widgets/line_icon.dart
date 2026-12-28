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

  const LineIcon.edit({super.key})
    : _shapes =
          '<path d="M17 3a2.828 2.828 0 1 1 4 4L7.5 20.5 2 22l1.5-5.5z"/>';

  const LineIcon.info({super.key})
    : _shapes =
          '<circle cx="12" cy="12" r="10"/> '
          '<path d="M12 16v-4"/> '
          '<path d="M12 8h.01"/>';

  const LineIcon.moon({super.key})
    : _shapes = '<path d="M21 12.79A9 9 0 1 1 11.21 3 7 7 0 0 0 21 12.79z"/>';

  const LineIcon.globe({super.key})
    : _shapes =
          '<circle cx="12" cy="12" r="10"/> '
          '<path d="M2 12h20"/> '
          '<path d="M12 2a15.3 15.3 0 0 1 4 10 15.3 15.3 0 0 1-4 10 '
          '15.3 15.3 0 0 1-4-10 15.3 15.3 0 0 1 4-10z"/>';

  const LineIcon.archive({super.key})
    : _shapes =
          '<path d="M21 8v13H3V8"/> '
          '<path d="M1 3h22v5H1z"/> '
          '<path d="M10 12h4"/>';

  const LineIcon.clock({super.key})
    : _shapes =
          '<circle cx="12" cy="12" r="10"/> '
          '<path d="M12 6v6l4 2"/>';

  const LineIcon.eyeOff({super.key})
    : _shapes =
          '<path d="M17.94 17.94A10.07 10.07 0 0 1 12 20c-7 0-11-8-11-8a18.45 '
          '18.45 0 0 1 5.06-5.94M9.9 4.24A9.12 9.12 0 0 1 12 4c7 0 11 8 11 8a '
          '18.5 18.5 0 0 1-2.16 3.19m-6.72-1.07a3 3 0 1 1-4.24-4.24"/> '
          '<path d="M1 1l22 22"/>';

  const LineIcon.user({super.key})
    : _shapes =
          '<path d="M20 21v-2a4 4 0 0 0-4-4H8a4 4 0 0 0-4 4v2"/> '
          '<circle cx="12" cy="7" r="4"/>';

  const LineIcon.refresh({super.key})
    : _shapes =
          '<path d="M23 4v6h-6"/> '
          '<path d="M1 20v-6h6"/> '
          '<path d="M3.51 9a9 9 0 0 1 14.85-3.36L23 10M1 14l4.64 4.36A9 9 0 '
          '0 0 20.49 15"/>';

  const LineIcon.cloud({super.key})
    : _shapes = '<path d="M18 10h-1.26A8 8 0 1 0 9 20h9a5 5 0 0 0 0-10z"/>';

  const LineIcon.cloudUpload({super.key})
    : _shapes =
          '<path d="M16 16l-4-4-4 4"/> '
          '<path d="M12 12v9"/> '
          '<path d="M20.39 18.39A5 5 0 0 0 18 9h-1.26A8 8 0 1 0 3 16.3"/>';

  const LineIcon.cloudDownload({super.key})
    : _shapes =
          '<path d="M8 17l4 4 4-4"/> '
          '<path d="M12 12v9"/> '
          '<path d="M20.88 18.09A5 5 0 0 0 18 9h-1.26A8 8 0 1 0 3 16.29"/>';

  const LineIcon.file({super.key})
    : _shapes =
          '<path d="M13 2H6a2 2 0 0 0-2 2v16a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2V9z"/> '
          '<path d="M13 2v7h7"/>';

  const LineIcon.download({super.key})
    : _shapes =
          '<path d="M21 15v4a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2v-4"/> '
          '<path d="M7 10l5 5 5-5"/> '
          '<path d="M12 15V3"/>';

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
