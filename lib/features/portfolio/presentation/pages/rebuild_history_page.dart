import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:sararia_portfolio/core/database/app_database.dart';
import 'package:sararia_portfolio/core/router/route_names.dart';
import 'package:sararia_portfolio/core/theme/app_colors.dart';
import 'package:sararia_portfolio/core/theme/app_spacing.dart';
import 'package:sararia_portfolio/core/utils/currency_formatter.dart';
import 'package:sararia_portfolio/core/utils/date_formatter.dart';
import 'package:sararia_portfolio/features/market/providers/market_providers.dart';
import 'package:sararia_portfolio/features/portfolio/data/models/asset.dart';
import 'package:sararia_portfolio/features/portfolio/data/snapshot_rebuild_service.dart';
import 'package:sararia_portfolio/features/portfolio/domain/domain.dart';
import 'package:sararia_portfolio/features/portfolio/presentation/utils/transaction_error_l10n.dart';
import 'package:sararia_portfolio/features/portfolio/presentation/widgets/transaction_tile.dart';
import 'package:sararia_portfolio/features/portfolio/providers/portfolio_providers.dart';
import 'package:sararia_portfolio/l10n/app_localizations.dart';
import 'package:sararia_portfolio/l10n/l10n_extensions.dart';
import 'package:sararia_portfolio/shared/widgets/app_card.dart';
import 'package:sararia_portfolio/shared/widgets/app_empty_state.dart';
import 'package:sararia_portfolio/shared/widgets/app_error_view.dart';
import 'package:sararia_portfolio/shared/widgets/app_loading.dart';
import 'package:sararia_portfolio/shared/widgets/app_primary_button.dart';
import 'package:sararia_portfolio/shared/widgets/app_switch.dart';
import 'package:sararia_portfolio/shared/widgets/confirm_dialog.dart';

final Provider<SnapshotRebuildService> snapshotRebuildServiceProvider =
    Provider<SnapshotRebuildService>(
      (ref) => SnapshotRebuildService(
        ref.watch(appDatabaseProvider),
        ref.watch(marketRepositoryProvider),
      ),
    );

final AutoDisposeFutureProvider<List<RebuildCandidate>> _candidatesProvider =
    FutureProvider.autoDispose<List<RebuildCandidate>>((
      ref,
    ) {
      ref.watch(portfolioChangesProvider);
      return ref.watch(snapshotRebuildServiceProvider).candidates();
    });

/// Pratinjau dan penerapan riwayat transaksi yang disusun dari catatan
/// bulanan lama, pengganti transaksi "Saldo awal" hasil migrasi.
class RebuildHistoryPage extends ConsumerStatefulWidget {
  const RebuildHistoryPage({super.key});

  @override
  ConsumerState<RebuildHistoryPage> createState() => _RebuildHistoryPageState();
}

class _RebuildHistoryPageState extends ConsumerState<RebuildHistoryPage> {
  final _excluded = <String>{};
  bool _applying = false;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final candidatesAsync = ref.watch(_candidatesProvider);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.rebuildTitle)),
      body: candidatesAsync.when(
        loading: () => const AppLoading(),
        error: (_, _) =>
            AppErrorView(onRetry: () => ref.invalidate(_candidatesProvider)),
        data: (candidates) {
          if (candidates.isEmpty) {
            return AppEmptyState(
              title: l10n.rebuildEmptyTitle,
              message: l10n.rebuildEmptyMessage,
              icon: Icons.check_circle_outline,
            );
          }
          final ready = candidates.where((c) => c.plan.isOk).toList();
          final problems = candidates.where((c) => !c.plan.isOk).toList();
          final chosen = ready
              .where((c) => !_excluded.contains(c.asset.id))
              .toList();
          return Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  children: [
                    Text(
                      l10n.rebuildIntro,
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    for (final c in ready) ...[
                      _ReadyCard(
                        candidate: c,
                        selected: !_excluded.contains(c.asset.id),
                        onChanged: (on) => setState(() {
                          if (on) {
                            _excluded.remove(c.asset.id);
                          } else {
                            _excluded.add(c.asset.id);
                          }
                        }),
                      ),
                      const SizedBox(height: AppSpacing.md),
                    ],
                    if (problems.isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        l10n.rebuildProblemsHeader,
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      for (final c in problems) ...[
                        _ProblemCard(candidate: c),
                        const SizedBox(height: AppSpacing.md),
                      ],
                    ],
                  ],
                ),
              ),
              if (ready.isNotEmpty)
                SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.page,
                      vertical: AppSpacing.sm,
                    ),
                    child: AppPrimaryButton(
                      label: l10n.rebuildApply(chosen.length),
                      isLoading: _applying,
                      onPressed: chosen.isEmpty || _applying
                          ? null
                          : () => unawaited(_apply(chosen)),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _apply(List<RebuildCandidate> chosen) async {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    final confirmed = await showConfirmDialog(
      context,
      title: l10n.rebuildConfirmTitle,
      message: l10n.rebuildConfirmMessage,
      confirmLabel: l10n.rebuildConfirmLabel,
    );
    if (!confirmed || !mounted) {
      return;
    }
    setState(() => _applying = true);
    try {
      await ref.read(snapshotRebuildServiceProvider).apply(chosen);
      messenger.showSnackBar(SnackBar(content: Text(l10n.rebuildDone)));
    } on Object catch (error) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(transactionErrorMessage(l10n, error, asset: null)),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _applying = false);
      }
    }
  }
}

class _ReadyCard extends StatelessWidget {
  const _ReadyCard({
    required this.candidate,
    required this.selected,
    required this.onChanged,
  });

  final RebuildCandidate candidate;
  final bool selected;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    final plan = candidate.plan;
    final locale = Localizations.localeOf(context);
    final isCash =
        candidate.asset.category == AssetCategory.cash && !plan.becomesFund;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      candidate.asset.code,
                      style: theme.textTheme.titleSmall,
                    ),
                    Text(
                      l10n.rebuildTxCount(
                        plan.txs.length,
                        candidate.snapshotCount,
                      ),
                      style: muted,
                    ),
                  ],
                ),
              ),
              AppSwitch(value: selected, onChanged: onChanged),
            ],
          ),
          if (plan.becomesFund) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(l10n.rebuildBecomesFund, style: muted),
          ],
          const SizedBox(height: AppSpacing.sm),
          for (final tx in plan.txs)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
              child: Row(
                children: [
                  SizedBox(
                    width: 64,
                    child: Text(
                      transactionTypeLabel(l10n, tx.type, isCash: isCash),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: tx.type == TxType.sell
                            ? AppColors.negativeOf(context)
                            : AppColors.positiveOf(context),
                      ),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      formatShortDate(tx.occurredAt, locale),
                      style: theme.textTheme.bodySmall,
                    ),
                  ),
                  Text(
                    formatCurrency(tx.amount * tx.fxRateToIdr),
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _ProblemCard extends StatelessWidget {
  const _ProblemCard({required this.candidate});

  final RebuildCandidate candidate;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(candidate.asset.code, style: theme.textTheme.titleSmall),
          const SizedBox(height: AppSpacing.xs),
          Text(
            _problemText(l10n, candidate.plan.problem!),
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          if (candidate.plan.problem == RebuildProblem.missingCost)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                onPressed: () => unawaited(
                  context.push(
                    RouteNames.transactionEditPath(candidate.opening.id),
                  ),
                ),
                child: Text(l10n.rebuildEditOpening),
              ),
            ),
        ],
      ),
    );
  }
}

String _problemText(AppLocalizations l10n, RebuildProblem problem) =>
    switch (problem) {
      RebuildProblem.missingCost => l10n.rebuildProblemMissingCost,
      RebuildProblem.missingPrices => l10n.rebuildProblemMissingPrices,
      RebuildProblem.inconsistent => l10n.rebuildProblemInconsistent,
      RebuildProblem.unsupportedCurrency =>
        l10n.rebuildProblemUnsupportedCurrency,
    };
