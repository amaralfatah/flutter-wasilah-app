import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sararia_portfolio/core/theme/app_spacing.dart';
import 'package:sararia_portfolio/features/portfolio/data/models/asset.dart';
import 'package:sararia_portfolio/features/portfolio/presentation/widgets/holding_history_section.dart';
import 'package:sararia_portfolio/features/portfolio/providers/portfolio_providers.dart';
import 'package:sararia_portfolio/l10n/l10n_extensions.dart';
import 'package:sararia_portfolio/shared/widgets/refreshable_page_body.dart';

/// Histori bulanan lama satu holding (chart + tabel, hanya dibaca); dibuka
/// dari "Lihat semua" di kartu histori Detail Portofolio, seperti
/// "History › See All" di Stockbit.
class HoldingHistoryPage extends ConsumerStatefulWidget {
  const HoldingHistoryPage({required this.assetId, super.key});

  final String assetId;

  @override
  ConsumerState<HoldingHistoryPage> createState() => _HoldingHistoryPageState();
}

class _HoldingHistoryPageState extends ConsumerState<HoldingHistoryPage> {
  @override
  Widget build(BuildContext context) {
    final assetId = widget.assetId;
    final historyValue = ref.watch(assetHistoryProvider(assetId));
    final position = ref.watch(positionDetailProvider(assetId)).asData?.value;
    final isCash = position?.asset.category == AssetCategory.cash;

    return Scaffold(
      appBar: AppBar(
        title: Text(position?.asset.code ?? context.l10n.historySectionTitle),
      ),
      body: RefreshablePageBody(
        onRefresh: () => ref.refresh(assetHistoryProvider(assetId).future),
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
        child: HoldingHistorySection(
          history: historyValue,
          showCost: !isCash,
          horizontalPadding: AppSpacing.xl,
        ),
      ),
    );
  }
}
