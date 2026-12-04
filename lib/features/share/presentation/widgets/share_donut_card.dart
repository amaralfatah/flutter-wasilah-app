import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:sararia_portfolio/features/portfolio/data/models/asset.dart';
import 'package:sararia_portfolio/features/portfolio/presentation/utils/asset_category_l10n.dart';
import 'package:sararia_portfolio/features/share/data/share_card_formatters.dart';
import 'package:sararia_portfolio/features/share/data/share_card_models.dart';
import 'package:sararia_portfolio/features/share/presentation/widgets/share_card_chrome.dart';
import 'package:sararia_portfolio/features/share/presentation/widgets/share_card_palette.dart';
import 'package:sararia_portfolio/l10n/l10n_extensions.dart';

/// Kartu donat alokasi untuk **Alokasi per Kategori** (`digits: 0`) dan
/// **Alokasi per Aset** (`digits: 1`).
class ShareDonutCard extends StatelessWidget {
  const ShareDonutCard({
    required this.title,
    required this.data,
    required this.digits,
    required this.centerLabel,
    required this.isAssetMode,
    required this.size,
    required this.themeMode,
    required this.showNominal,
    super.key,
  });

  final String title;
  final AllocationShareData data;
  final int digits;
  final String centerLabel;
  final bool isAssetMode;
  final ShareCardSize size;
  final ShareCardThemeMode themeMode;
  final bool showNominal;

  @override
  Widget build(BuildContext context) {
    final palette = ShareCardPalette.of(themeMode);
    final isSmall = size == ShareCardSize.small;
    final isMany = data.slices.length > 4;

    return ShareCardFrame(
      size: size,
      palette: palette,
      asOf: data.asOf,
      header: (u) => ShareCardHeader(
        u: u,
        palette: palette,
        title: Text(
          title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: u * 4.2,
            fontWeight: FontWeight.w600,
            letterSpacing: -0.01 * u * 4.2,
            color: palette.foreground,
          ),
        ),
      ),
      body: (u) {
        final strokeRatio = isSmall ? 0.09 : 0.07;

        Widget donutOf(double donutDiameter) => SizedBox.square(
          dimension: donutDiameter,
          child: CustomPaint(
            painter: _ShareDonutPainter(
              slices: data.slices,
              colorOf: (slice) => _sliceColor(palette, slice),
              trackColor: palette.line,
              strokeRatio: strokeRatio,
            ),
            child: Padding(
              padding: EdgeInsets.all(donutDiameter * strokeRatio + u * 1.6),
              child: Center(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '${data.totalCount}',
                        style: TextStyle(
                          fontSize: isSmall ? u * 8.0 : u * 9.0,
                          fontWeight: FontWeight.w700,
                          height: 1,
                          color: palette.foreground,
                        ),
                      ),
                      // Di kartu Kecil lubang donat terlalu sempit untuk
                      // label (mis. "categories"); judul kartu sudah
                      // menjelaskan angkanya.
                      if (!isSmall) ...[
                        SizedBox(height: u * 0.8),
                        Text(
                          centerLabel,
                          style: TextStyle(
                            fontSize: u * 4.2 * 0.86,
                            color: palette.muted,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        );

        final legend = _LegendList(
          u: u,
          slices: data.slices,
          digits: digits,
          isSmall: isSmall,
          isMany: isMany,
          isAssetMode: isAssetMode,
          showNominal: showNominal,
          palette: palette,
          colorOf: (slice) => _sliceColor(palette, slice),
        );

        if (isSmall) {
          return Padding(
            padding: EdgeInsets.only(top: u * 3.0),
            child: Row(
              children: [
                donutOf(u * 31.0),
                SizedBox(width: u * 6.0),
                Expanded(child: legend),
              ],
            ),
          );
        }

        // Mode Besar: donat mengisi ruang sisa di atas daftar (dibatasi
        // supaya tidak terlalu dominan), jadi tidak ada ruang kosong lebar.
        return Padding(
          padding: EdgeInsets.only(top: u * 4.0),
          child: Column(
            children: [
              Expanded(
                child: LayoutBuilder(
                  builder: (context, constraints) => Center(
                    child: donutOf(
                      math.min(constraints.maxHeight, u * 62.0),
                    ),
                  ),
                ),
              ),
              SizedBox(height: u * 5.0),
              legend,
            ],
          ),
        );
      },
    );
  }

  Color _sliceColor(ShareCardPalette palette, AllocationSlice slice) {
    if (slice.isOthers) {
      return palette.faint;
    }
    final category = slice.colorCategory ?? slice.category;
    if (category == null) {
      return palette.faint;
    }
    return palette.categoryShadeAt(category.index, slice.shade);
  }
}

class _LegendList extends StatelessWidget {
  const _LegendList({
    required this.u,
    required this.slices,
    required this.digits,
    required this.isSmall,
    required this.isMany,
    required this.isAssetMode,
    required this.showNominal,
    required this.palette,
    required this.colorOf,
  });

  final double u;
  final List<AllocationSlice> slices;
  final int digits;
  final bool isSmall;
  final bool isMany;
  final bool isAssetMode;
  final bool showNominal;
  final ShareCardPalette palette;
  final Color Function(AllocationSlice slice) colorOf;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final locale = Localizations.localeOf(context);
    final gap = isMany ? (isSmall ? u * 1.2 : u * 2.2) : u * 2.8;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < slices.length; i++) ...[
          if (i > 0) SizedBox(height: gap),
          _LegendRow(
            u: u,
            slice: slices[i],
            label: _resolveLabel(context, slices[i]),
            pctText: formatShareWeightPercent(
              slices[i].percentage,
              digits,
              locale,
            ),
            nominalTail: !isSmall && showNominal
                ? ' · ${formatShareCompactIdr(
                    slices[i].amount,
                    locale,
                    fixed: true,
                  )}'
                : null,
            showSubtitle:
                !isSmall && !showNominal && slices[i].subtitle != null,
            boldLabel: isAssetMode && !slices[i].isOthers,
            color: colorOf(slices[i]),
            palette: palette,
            l10nOthers: slices[i].isOthers
                ? l10n.shareOthersLabel(slices[i].othersCount)
                : null,
          ),
        ],
      ],
    );
  }

  String _resolveLabel(BuildContext context, AllocationSlice slice) {
    final l10n = context.l10n;
    if (slice.isOthers) {
      return l10n.shareOthersLabel(slice.othersCount);
    }
    if (slice.isCashGroup) {
      return AssetCategory.cash.localizedLabel(l10n);
    }
    if (slice.category case final category?) {
      return category.localizedLabel(l10n);
    }
    return slice.label;
  }
}

class _LegendRow extends StatelessWidget {
  const _LegendRow({
    required this.u,
    required this.slice,
    required this.label,
    required this.pctText,
    required this.nominalTail,
    required this.showSubtitle,
    required this.boldLabel,
    required this.color,
    required this.palette,
    required this.l10nOthers,
  });

  final double u;
  final AllocationSlice slice;
  final String label;
  final String pctText;
  final String? nominalTail;
  final bool showSubtitle;
  final bool boldLabel;
  final Color color;
  final ShareCardPalette palette;
  final String? l10nOthers;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: u * 2.4,
          height: u * 2.4,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(u * 0.7),
          ),
        ),
        SizedBox(width: u * 2.0),
        Expanded(
          child: Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: l10nOthers ?? label,
                  style: TextStyle(
                    fontWeight: boldLabel ? FontWeight.w600 : FontWeight.w500,
                    color: palette.foreground,
                  ),
                ),
                if (showSubtitle && slice.subtitle != null)
                  TextSpan(
                    text: '  ${slice.subtitle}',
                    style: TextStyle(
                      fontSize: u * 4.2 * 0.86,
                      fontWeight: FontWeight.w400,
                      color: palette.muted,
                    ),
                  ),
              ],
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        SizedBox(width: u * 2.0),
        Text.rich(
          TextSpan(
            children: [
              TextSpan(
                text: pctText,
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: palette.foreground,
                ),
              ),
              if (nominalTail != null)
                TextSpan(
                  text: nominalTail,
                  style: TextStyle(
                    fontWeight: FontWeight.w400,
                    color: palette.muted,
                  ),
                ),
            ],
          ),
          maxLines: 1,
        ),
      ],
    );
  }
}

class _ShareDonutPainter extends CustomPainter {
  const _ShareDonutPainter({
    required this.slices,
    required this.colorOf,
    required this.trackColor,
    required this.strokeRatio,
  });

  final List<AllocationSlice> slices;
  final Color Function(AllocationSlice slice) colorOf;
  final Color trackColor;
  final double strokeRatio;

  @override
  void paint(Canvas canvas, Size size) {
    // Geometri v7: viewBox 100, r = 40, jadi diameter luar cincin
    // 80% + tebal garis dari kotak, bukan selebar kotak.
    final strokeWidth = size.shortestSide * strokeRatio;
    final rect = Rect.fromCircle(
      center: size.center(Offset.zero),
      radius: size.shortestSide * 0.40,
    );

    if (slices.isEmpty) {
      canvas.drawArc(
        rect,
        0,
        2 * math.pi,
        false,
        Paint()
          ..color = trackColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = strokeWidth,
      );
      return;
    }

    final totalPct = slices.fold<double>(0, (sum, s) => sum + s.percentage);
    if (totalPct <= 0) {
      return;
    }

    // Celah 1.4% (setara v7 `Math.max(pct - 1.4, 0.4)`) bila > 1 irisan.
    final gapPct = slices.length > 1 ? 1.4 : 0.0;
    var startAngle = -math.pi / 2;

    for (final slice in slices) {
      final share = slice.percentage / totalPct;
      final sweepPct = math.max(share * 100 - gapPct, 0.4);
      final sweepAngle = (sweepPct / 100) * 2 * math.pi;

      canvas.drawArc(
        rect,
        startAngle,
        sweepAngle,
        false,
        Paint()
          ..color = colorOf(slice)
          ..style = PaintingStyle.stroke
          ..strokeWidth = strokeWidth
          ..strokeCap = StrokeCap.butt,
      );
      startAngle += share * 2 * math.pi;
    }
  }

  @override
  bool shouldRepaint(covariant _ShareDonutPainter oldDelegate) {
    return oldDelegate.slices != slices ||
        oldDelegate.trackColor != trackColor ||
        oldDelegate.strokeRatio != strokeRatio;
  }
}
