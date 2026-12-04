import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sararia_portfolio/core/theme/app_spacing.dart';
import 'package:sararia_portfolio/core/utils/currency_formatter.dart';
import 'package:sararia_portfolio/features/portfolio/data/models/asset_snapshot.dart';
import 'package:sararia_portfolio/features/portfolio/presentation/widgets/history_line_chart.dart';
import 'package:sararia_portfolio/features/portfolio/presentation/widgets/history_row.dart';
import 'package:sararia_portfolio/l10n/l10n_extensions.dart';
import 'package:sararia_portfolio/shared/widgets/app_empty_state.dart';
import 'package:sararia_portfolio/shared/widgets/app_error_view.dart';
import 'package:sararia_portfolio/shared/widgets/app_list_card.dart';
import 'package:sararia_portfolio/shared/widgets/app_loading.dart';

/// Grafik dan daftar histori bulanan lama satu holding (hanya dibaca).
class HoldingHistorySection extends StatelessWidget {
  const HoldingHistorySection({
    required this.history,
    required this.showCost,
    super.key,
    this.horizontalPadding = AppSpacing.lg,
  });

  /// Jarak kiri-kanan chart dan tabel.
  final double horizontalPadding;

  final AsyncValue<List<AssetSnapshot>> history;

  /// Tampilkan garis modal di grafik (bukan kas).
  final bool showCost;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    return history.when(
      data: (history) {
        if (history.isEmpty) {
          return Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.lg),
            child: AppEmptyState(
              title: l10n.commonEmptyHistoryTitle,
              message: l10n.emptyAssetHistoryMessage,
              icon: Icons.timeline_outlined,
            ),
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            HistoryLineChart(
              history: history.reversed.toList(),
              showCost: showCost,
              horizontalPadding: horizontalPadding,
            ),
            const SizedBox(height: AppSpacing.xl),
            AppListCard(
              children: [
                HistoryTableHeader(horizontalPadding: horizontalPadding),
                for (var index = 0; index < history.length; index++)
                  HistoryRow(
                    snapshot: history[index],
                    previous: index + 1 < history.length
                        ? history[index + 1]
                        : null,
                    detail: _fxDetail(context, history[index]),
                    horizontalPadding: horizontalPadding,
                  ),
              ],
            ),
          ],
        );
      },
      loading: () => const AppLoading(),
      error: (error, stackTrace) => const AppErrorView(),
    );
  }

  String? _fxDetail(BuildContext context, AssetSnapshot snapshot) {
    final currency = snapshot.fxCurrency;
    final rate = snapshot.fxRate;
    if (currency == null || rate == null) {
      return null;
    }
    return context.l10n.fxRateHistoryLabel(currency, formatCurrency(rate));
  }
}
