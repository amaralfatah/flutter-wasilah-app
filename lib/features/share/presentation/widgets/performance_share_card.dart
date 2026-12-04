import 'package:flutter/material.dart';
import 'package:sararia_portfolio/features/share/data/share_card_formatters.dart';
import 'package:sararia_portfolio/features/share/data/share_card_models.dart';
import 'package:sararia_portfolio/features/share/presentation/widgets/share_card_chrome.dart';
import 'package:sararia_portfolio/features/share/presentation/widgets/share_card_palette.dart';
import 'package:sararia_portfolio/features/share/presentation/widgets/share_sparkline_chart.dart';
import 'package:sararia_portfolio/l10n/l10n_extensions.dart';

/// Kartu 1: **Performa Portofolio** (sepanjang waktu, untung terhadap modal).
class PerformanceShareCard extends StatelessWidget {
  const PerformanceShareCard({
    required this.data,
    required this.size,
    required this.themeMode,
    required this.showNominal,
    super.key,
  });

  final PerformanceShareData data;
  final ShareCardSize size;
  final ShareCardThemeMode themeMode;
  final bool showNominal;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final locale = Localizations.localeOf(context);
    final palette = ShareCardPalette.of(themeMode);
    final isNegative = isShareNegative(data.returnPercentage);
    final tone = palette.toneOf(isNegative: isNegative);
    final isSmall = size == ShareCardSize.small;

    final heroText = formatShareReturnPercent(data.returnPercentage, locale);
    final sinceText = data.startedAt == null
        ? l10n.shareAllTimeLabel
        : l10n.shareSinceLabel(formatShareMonthYear(data.startedAt!, locale));

    final profitLoss = data.profitLoss;
    final isMoneyNegative = profitLoss != null && isShareNegative(profitLoss);
    final moneyTone = palette.toneOf(isNegative: isMoneyNegative);
    final moneyLabel = isMoneyNegative
        ? l10n.shareLossLabel
        : l10n.shareProfitLabel;

    Widget buildMoneySub(double u) {
      if (profitLoss == null) {
        return Text(sinceText, style: TextStyle(color: palette.muted));
      }
      return Text.rich(
        TextSpan(
          children: [
            TextSpan(
              text: '$moneyLabel ',
              style: TextStyle(color: palette.muted),
            ),
            TextSpan(
              text: formatShareCompactIdr(profitLoss, locale, signed: true),
              style: TextStyle(color: moneyTone, fontWeight: FontWeight.w600),
            ),
          ],
        ),
        maxLines: 1,
      );
    }

    return ShareCardFrame(
      size: size,
      palette: palette,
      asOf: data.asOf,
      header: (u) => ShareCardHeader(
        u: u,
        palette: palette,
        title: Text(
          l10n.sharePerfTitle,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: u * 4.2,
            fontWeight: FontWeight.w600,
            letterSpacing: -0.01 * u * 4.2,
            color: palette.foreground,
          ),
        ),
        trailing: l10n.shareAllTimeLabel,
      ),
      body: (u) {
        final chart = ShareSparklineChart(
          series: data.series,
          toneColor: tone,
          baselineColor: palette.faint,
          unit: u,
          fillAlpha: palette.chartFillAlpha,
        );

        if (isSmall) {
          return Center(
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: u * 54),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          l10n.shareReturnLabel,
                          style: TextStyle(color: palette.muted),
                        ),
                        SizedBox(height: u * 2.0),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Text(
                            heroText,
                            maxLines: 1,
                            style: TextStyle(
                              fontSize: u * 12.5,
                              fontWeight: FontWeight.w700,
                              letterSpacing: -0.01 * u * 12.5,
                              height: 1,
                              color: tone,
                            ),
                          ),
                        ),
                        SizedBox(height: u * 2.0),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: showNominal
                              ? buildMoneySub(u)
                              : Text(
                                  sinceText,
                                  maxLines: 1,
                                  style: TextStyle(color: palette.muted),
                                ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(width: u * 8.0),
                  Expanded(
                    child: Padding(
                      padding: EdgeInsets.symmetric(vertical: u * 2.0),
                      child: chart,
                    ),
                  ),
                ],
              ),
            ),
          );
        }

        // Mode Besar (73:100)
        final statItems = showNominal && data.totalCost != null
            ? [
                ShareStatItem(
                  label: l10n.shareInvestedLabel,
                  value: formatShareCompactIdr(data.totalCost!, locale),
                ),
                ShareStatItem(
                  label: l10n.shareCurrentValueLabel,
                  value: formatShareCompactIdr(data.totalValue, locale),
                ),
                ShareStatItem(
                  label: moneyLabel,
                  value: formatShareCompactIdr(
                    profitLoss ?? 0,
                    locale,
                    signed: true,
                  ),
                  valueColor: moneyTone,
                ),
              ]
            : [
                ShareStatItem(
                  label: l10n.shareDurationLabel,
                  value: data.startedAt == null
                      ? '-'
                      : formatShareDuration(data.startedAt!, data.asOf, l10n),
                ),
                ShareStatItem(
                  label: l10n.shareAssetsLabel,
                  value: '${data.activeAssetCount}',
                ),
                ShareStatItem(
                  label: l10n.shareTopGainerLabel,
                  value: data.topGainerCode ?? '-',
                ),
              ];

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(height: u * 8.0),
            Text(
              l10n.shareReturnLabel,
              style: TextStyle(color: palette.muted),
            ),
            SizedBox(height: u * 2.0),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                heroText,
                maxLines: 1,
                style: TextStyle(
                  fontSize: u * 17.0,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.01 * u * 17.0,
                  height: 1,
                  color: tone,
                ),
              ),
            ),
            SizedBox(height: u * 2.0),
            Text(
              sinceText,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: palette.muted),
            ),
            Expanded(
              child: Padding(
                padding: EdgeInsets.only(top: u * 5.0, bottom: u * 1.0),
                child: chart,
              ),
            ),
            ShareStatsRow(u: u, palette: palette, items: statItems),
          ],
        );
      },
    );
  }
}
