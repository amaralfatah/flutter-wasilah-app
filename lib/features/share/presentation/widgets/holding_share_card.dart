import 'package:flutter/material.dart';
import 'package:sararia_portfolio/features/portfolio/presentation/utils/asset_category_l10n.dart';
import 'package:sararia_portfolio/features/share/data/share_card_formatters.dart';
import 'package:sararia_portfolio/features/share/data/share_card_models.dart';
import 'package:sararia_portfolio/features/share/presentation/widgets/share_card_chrome.dart';
import 'package:sararia_portfolio/features/share/presentation/widgets/share_card_palette.dart';
import 'package:sararia_portfolio/features/share/presentation/widgets/share_sparkline_chart.dart';
import 'package:sararia_portfolio/l10n/l10n_extensions.dart';

/// Kartu 2: **Return Satu Aset**.
class HoldingShareCard extends StatelessWidget {
  const HoldingShareCard({
    required this.data,
    required this.size,
    required this.themeMode,
    required this.showNominal,
    super.key,
  });

  final HoldingShareData data;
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
    final boughtText = data.firstBoughtAt == null
        ? data.category.localizedLabel(l10n)
        : l10n.shareBuyingSinceLabel(
            formatShareMonthYear(data.firstBoughtAt!, locale),
          );

    final profitLoss = data.profitLoss;
    final isMoneyNegative = profitLoss != null && isShareNegative(profitLoss);
    final moneyTone = palette.toneOf(isNegative: isMoneyNegative);
    final moneyLabel = isMoneyNegative
        ? l10n.shareLossLabel
        : l10n.shareProfitLabel;

    Widget buildSub(double u) {
      if (showNominal && profitLoss != null) {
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
      return Text(
        boughtText,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(color: palette.muted),
      );
    }

    final hasUnitPrices =
        data.avgBuyPrice != null && data.currentUnitPrice != null;
    final weightText = formatShareWeightPercent(
      data.weightPercentage,
      1,
      locale,
    );

    return ShareCardFrame(
      size: size,
      palette: palette,
      asOf: data.asOf,
      header: (u) => ShareCardHeader(
        u: u,
        palette: palette,
        title: Text.rich(
          TextSpan(
            children: [
              TextSpan(
                text: data.code,
                style: TextStyle(
                  fontSize: u * 4.2,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.01 * u * 4.2,
                  color: palette.foreground,
                ),
              ),
              if (data.name.isNotEmpty && data.name != data.code) ...[
                WidgetSpan(child: SizedBox(width: u * 1.4)),
                TextSpan(
                  text: data.name,
                  style: TextStyle(
                    fontSize: u * 4.2 * 0.9,
                    fontWeight: FontWeight.w400,
                    color: palette.muted,
                  ),
                ),
              ],
            ],
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        trailing: data.category.localizedLabel(l10n),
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
                          child: buildSub(u),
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
        final List<ShareStatItem> statItems;
        if (hasUnitPrices) {
          final avgText = formatShareUnitPrice(
            data.avgBuyPrice!,
            data.priceCurrency,
            locale,
          );
          final nowText = formatShareUnitPrice(
            data.currentUnitPrice!,
            data.priceCurrency,
            locale,
          );
          statItems = [
            ShareStatItem(label: l10n.shareAvgPriceLabel, value: avgText),
            ShareStatItem(label: l10n.shareCurrentPriceLabel, value: nowText),
            if (showNominal)
              ShareStatItem(
                label: l10n.shareValueLabel,
                value: formatShareCompactIdr(data.currentValue, locale),
              )
            else
              ShareStatItem(label: l10n.shareWeightLabel, value: weightText),
          ];
        } else if (showNominal && data.totalCost != null) {
          statItems = [
            ShareStatItem(
              label: l10n.shareInvestedLabel,
              value: formatShareCompactIdr(data.totalCost!, locale),
            ),
            ShareStatItem(
              label: l10n.shareCurrentValueLabel,
              value: formatShareCompactIdr(data.currentValue, locale),
            ),
            ShareStatItem(label: l10n.shareWeightLabel, value: weightText),
          ];
        } else {
          statItems = [
            ShareStatItem(
              label: l10n.shareDurationLabel,
              value: data.firstBoughtAt == null
                  ? '-'
                  : formatShareDuration(data.firstBoughtAt!, data.asOf, l10n),
            ),
            ShareStatItem(
              label: l10n.shareWeightLabel,
              value: weightText,
            ),
            ShareStatItem(
              label: l10n.shareValueLabel,
              value: showNominal
                  ? formatShareCompactIdr(data.currentValue, locale)
                  : data.category.localizedLabel(l10n),
            ),
          ];
        }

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
            buildSub(u),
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
