import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:sararia_portfolio/features/share/data/share_card_formatters.dart';
import 'package:sararia_portfolio/features/share/data/share_card_models.dart';
import 'package:sararia_portfolio/features/share/presentation/widgets/share_card_palette.dart';

const _brandLogoAsset = 'assets/icon/logo-pakaya.svg';
const _brandName = 'Sararia Portfolio';

const List<FontFeature> shareCardFontFeatures = [
  FontFeature.tabularFigures(),
  FontFeature('cv11'),
];

/// Kerangka dasar kartu share dengan rasio aspek tetap dan penskalaan
/// proporsional berbasis lebar kartu (`cqw`), sehingga hasil preview dan
/// hasil PNG ekspor 3x identik.
class ShareCardFrame extends StatelessWidget {
  const ShareCardFrame({
    required this.size,
    required this.palette,
    required this.asOf,
    required this.header,
    required this.body,
    super.key,
  });

  final ShareCardSize size;
  final ShareCardPalette palette;
  final DateTime asOf;
  final Widget Function(double u) header;
  final Widget Function(double u) body;

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context);
    final isSmall = size == ShareCardSize.small;

    return MediaQuery.withNoTextScaling(
      child: AspectRatio(
        aspectRatio: size.aspectRatio,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            // 1 unit = 1% lebar kartu (setara 1cqw pada desain v7).
            final u = width / 100;
            final pad = isSmall ? u * 5.5 : u * 7.0;

            final baseStyle = TextStyle(
              fontFamily: 'Inter',
              fontSize: u * 4.2,
              height: 1.3,
              color: palette.foreground,
              fontFeatures: shareCardFontFeatures,
            );

            return DefaultTextStyle(
              style: baseStyle,
              child: Container(
                decoration: BoxDecoration(
                  color: palette.background,
                  borderRadius: BorderRadius.circular(u * 4.5),
                  border: Border.all(color: palette.border),
                ),
                clipBehavior: Clip.antiAlias,
                padding: EdgeInsets.all(pad),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    header(u),
                    Expanded(child: body(u)),
                    _ShareCardFooter(
                      u: u,
                      isSmall: isSmall,
                      palette: palette,
                      dateLabel: formatShareFooterDate(asOf, locale),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _ShareCardFooter extends StatelessWidget {
  const _ShareCardFooter({
    required this.u,
    required this.isSmall,
    required this.palette,
    required this.dateLabel,
  });

  final double u;
  final bool isSmall;
  final ShareCardPalette palette;
  final String dateLabel;

  @override
  Widget build(BuildContext context) {
    final fontSize = u * 4.2 * 0.9;
    return Container(
      margin: EdgeInsets.only(top: isSmall ? 0 : u * 4.0),
      padding: EdgeInsets.only(top: isSmall ? u * 3.0 : u * 3.4),
      decoration: isSmall
          ? null
          : BoxDecoration(
              border: Border(top: BorderSide(color: palette.line)),
            ),
      child: Row(
        children: [
          Expanded(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(u * 1.4),
                  child: SvgPicture.asset(
                    _brandLogoAsset,
                    width: u * 5.6,
                    height: u * 5.6,
                    fit: BoxFit.cover,
                  ),
                ),
                SizedBox(width: u * 2.0),
                Flexible(
                  child: Text(
                    _brandName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: fontSize,
                      fontWeight: FontWeight.w600,
                      color: palette.foreground,
                    ),
                  ),
                ),
              ],
            ),
          ),
          SizedBox(width: u * 2.0),
          Text(
            dateLabel,
            maxLines: 1,
            style: TextStyle(
              fontSize: fontSize,
              fontWeight: FontWeight.w400,
              color: palette.muted,
            ),
          ),
        ],
      ),
    );
  }
}

/// Header standar kartu share: judul di kiri, keterangan ringkas di kanan.
class ShareCardHeader extends StatelessWidget {
  const ShareCardHeader({
    required this.u,
    required this.palette,
    required this.title,
    this.trailing,
    super.key,
  });

  final double u;
  final ShareCardPalette palette;
  final Widget title;
  final String? trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(child: title),
        if (trailing != null) ...[
          SizedBox(width: u * 3.0),
          Text(
            trailing!,
            maxLines: 1,
            style: TextStyle(
              fontSize: u * 4.2 * 0.9,
              fontWeight: FontWeight.w500,
              color: palette.muted,
            ),
          ),
        ],
      ],
    );
  }
}

/// Satu kolom pada baris 3 metrik di bagian bawah kartu Besar (73:100).
class ShareStatItem {
  const ShareStatItem({
    required this.label,
    required this.value,
    this.valueColor,
  });

  final String label;
  final String value;
  final Color? valueColor;
}

class ShareStatsRow extends StatelessWidget {
  const ShareStatsRow({
    required this.u,
    required this.palette,
    required this.items,
    super.key,
  }) : assert(items.length == 3, 'ShareStatsRow expects exactly 3 items.');

  final double u;
  final ShareCardPalette palette;
  final List<ShareStatItem> items;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(top: u * 5.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var i = 0; i < 3; i++) ...[
            if (i > 0) SizedBox(width: u * 2.0),
            Expanded(
              child: _StatColumn(
                u: u,
                palette: palette,
                item: items[i],
                alignment: switch (i) {
                  0 => CrossAxisAlignment.start,
                  1 => CrossAxisAlignment.center,
                  _ => CrossAxisAlignment.end,
                },
                fitAlignment: switch (i) {
                  0 => Alignment.centerLeft,
                  1 => Alignment.center,
                  _ => Alignment.centerRight,
                },
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _StatColumn extends StatelessWidget {
  const _StatColumn({
    required this.u,
    required this.palette,
    required this.item,
    required this.alignment,
    required this.fitAlignment,
  });

  final double u;
  final ShareCardPalette palette;
  final ShareStatItem item;
  final CrossAxisAlignment alignment;
  final Alignment fitAlignment;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: alignment,
      mainAxisSize: MainAxisSize.min,
      children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: fitAlignment,
          child: Text(
            item.label,
            maxLines: 1,
            style: TextStyle(
              fontSize: u * 4.2 * 0.88,
              color: palette.muted,
            ),
          ),
        ),
        SizedBox(height: u * 0.8),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: fitAlignment,
          child: Text(
            item.value,
            maxLines: 1,
            style: TextStyle(
              fontSize: u * 4.2,
              fontWeight: FontWeight.w600,
              color: item.valueColor ?? palette.foreground,
            ),
          ),
        ),
      ],
    );
  }
}
