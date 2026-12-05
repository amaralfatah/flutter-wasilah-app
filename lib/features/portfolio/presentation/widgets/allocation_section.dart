import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:sararia_portfolio/core/router/route_names.dart';
import 'package:sararia_portfolio/core/theme/app_colors.dart';
import 'package:sararia_portfolio/core/theme/app_spacing.dart';
import 'package:sararia_portfolio/core/utils/currency_formatter.dart';
import 'package:sararia_portfolio/core/utils/percentage_formatter.dart';
import 'package:sararia_portfolio/features/portfolio/data/models/asset.dart';
import 'package:sararia_portfolio/features/portfolio/data/models/portfolio_position.dart';
import 'package:sararia_portfolio/features/portfolio/presentation/utils/asset_category_l10n.dart';
import 'package:sararia_portfolio/features/portfolio/presentation/widgets/asset_category_icon.dart';
import 'package:sararia_portfolio/features/portfolio/providers/hide_balance_provider.dart';
import 'package:sararia_portfolio/l10n/l10n_extensions.dart';
import 'package:sararia_portfolio/shared/widgets/balance_visibility_tap.dart';
import 'package:sararia_portfolio/shared/widgets/donut_chart.dart';

/// "Portfolio Allocation" Stockbit: chip Aset/Kategori, cincin dengan total
/// di tengah, lalu daftar dari nilai terbesar dengan bar sewarna irisannya.
/// Berbeda dari Stockbit, kas ikut dihitung, supaya angka di tengah sama
/// dengan nilai portofolio. Di chip Aset semua kas jadi satu baris yang bisa
/// dibuka.
class AllocationSection extends ConsumerStatefulWidget {
  const AllocationSection({required this.positions, super.key});

  final List<PortfolioPosition> positions;

  static bool _isHeld(PortfolioPosition p) => p.currentValue > 0;

  /// `false` bila tak ada nilai untuk digambar.
  static bool hasAllocation(List<PortfolioPosition> positions) =>
      positions.any(_isHeld);

  @override
  ConsumerState<AllocationSection> createState() => _AllocationSectionState();
}

class _AllocationSectionState extends ConsumerState<AllocationSection> {
  bool _byCategory = false;
  final Set<AssetCategory> _expanded = {};

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final hide = ref.watch(hideBalanceProvider);

    final held = widget.positions.where(AllocationSection._isHeld).toList()
      ..sort((a, b) => b.currentValue.compareTo(a.currentValue));
    final total = held.fold<double>(0, (sum, p) => sum + p.currentValue);
    if (total <= 0) {
      return const SizedBox.shrink();
    }

    double sumOf(List<PortfolioPosition> list) =>
        list.fold<double>(0, (sum, p) => sum + p.currentValue);

    // Satu irisan per kategori; di chip Aset hanya kas yang tetap digabung,
    // aset lain berdiri sendiri.
    final grouped = <Object, List<PortfolioPosition>>{};
    for (final p in held) {
      final together = _byCategory || p.category == AssetCategory.cash;
      (grouped[together ? p.category : p.id] ??= []).add(p);
    }
    final slices = grouped.values.toList()
      ..sort((a, b) => sumOf(b).compareTo(sumOf(a)));
    bool isGroup(List<PortfolioPosition> slice) =>
        _byCategory || slice.first.category == AssetCategory.cash;
    final anyGroup = slices.any(isGroup);

    final values = [for (final slice in slices) sumOf(slice)];
    final labels = [
      for (final slice in slices)
        if (isGroup(slice))
          slice.first.category.localizedLabel(l10n)
        else
          slice.first.code,
    ];
    final colors = [
      for (var i = 0; i < values.length; i++)
        AppColors.sliceColorOf(context, i),
    ];

    Widget chip(String label, {required bool category}) => ChoiceChip(
      label: Text(label),
      selected: _byCategory == category,
      onSelected: (_) => setState(() => _byCategory = category),
    );

    void openAsset(PortfolioPosition p) =>
        unawaited(context.push('${RouteNames.portfolio}/${p.id}'));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.page,
            AppSpacing.lg,
            AppSpacing.page,
            AppSpacing.xs,
          ),
          child: Text(
            l10n.allocationTitle,
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
          child: Wrap(
            spacing: AppSpacing.sm,
            children: [
              chip(l10n.dashboardAssetsHeader, category: false),
              chip(l10n.allocationCategoryLabel, category: true),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        DonutChart(
          semanticsLabel: [
            for (var i = 0; i < values.length; i++)
              '${labels[i]} ${formatPercentage(values[i] / total * 100)}',
          ].join(', '),
          values: [for (final value in values) value / total * 100],
          colors: colors,
          child: Column(
            children: [
              BalanceVisibilityTap(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    hide ? maskedBalance : formatCurrency(total),
                    maxLines: 1,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
              Text(
                _byCategory
                    ? l10n.categoryDonutCategoryCount(values.length)
                    : l10n.allocationAssetCount(values.length),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
        for (final (i, slice) in slices.indexed)
          if (!isGroup(slice))
            _BarRow(
              leading: AssetCategoryIcon(
                category: slice.first.category,
                marketSymbol: slice.first.marketSymbol,
                radius: 14,
              ),
              label: labels[i],
              value: values[i],
              percent: values[i] / total * 100,
              color: colors[i],
              hide: hide,
              reserveChevron: anyGroup,
              onTap: () => openAsset(slice.first),
            )
          else
            _CategoryGroup(
              expanded: _expanded.contains(slice.first.category),
              header: _BarRow(
                // Chip Kategori memakai kotak warna; di chip Aset baris Kas
                // memakai ikon supaya sejajar dengan aset lain.
                leading: _byCategory
                    ? Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: colors[i],
                          borderRadius: BorderRadius.circular(2),
                        ),
                      )
                    : AssetCategoryIcon(
                        category: slice.first.category,
                        radius: 14,
                      ),
                label: labels[i],
                value: values[i],
                percent: values[i] / total * 100,
                color: colors[i],
                hide: hide,
                expanded: _expanded.contains(slice.first.category),
                onTap: () => setState(() {
                  if (!_expanded.remove(slice.first.category)) {
                    _expanded.add(slice.first.category);
                  }
                }),
              ),
              members: [
                for (final p in slice)
                  _MemberRow(
                    position: p,
                    percent: p.currentValue / total * 100,
                    hide: hide,
                    onTap: () => openAsset(p),
                  ),
              ],
            ),
        const SizedBox(height: AppSpacing.sm),
      ],
    );
  }
}

/// Baris alokasi: penanda, nama dan nilainya, persen di kanan, lalu bar
/// tipis. [expanded] tidak `null` untuk baris kategori yang bisa dibuka.
class _BarRow extends StatelessWidget {
  const _BarRow({
    required this.leading,
    required this.label,
    required this.value,
    required this.percent,
    required this.color,
    required this.hide,
    required this.onTap,
    this.expanded,
    this.reserveChevron = false,
  });

  final Widget leading;
  final String label;
  final double value;
  final double percent;
  final Color color;
  final bool hide;
  final bool? expanded;

  /// Sisakan tempat panah walau baris ini tidak bisa dibuka, supaya persennya
  /// sejajar dengan baris yang bisa.
  final bool reserveChevron;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final strong = theme.textTheme.bodyMedium?.copyWith(
      fontWeight: FontWeight.w600,
    );
    final open = expanded;

    return Semantics(
      expanded: open,
      child: MergeSemantics(
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.page,
              vertical: AppSpacing.md,
            ),
            child: Row(
              children: [
                leading,
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: _NameAndValue(
                              name: label,
                              nameStyle: strong,
                              value: value,
                              hide: hide,
                            ),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Text(formatPercentage(percent), style: strong),
                          if (open != null) ...[
                            const SizedBox(width: AppSpacing.xs),
                            Icon(
                              open
                                  ? Icons.keyboard_arrow_up
                                  : Icons.keyboard_arrow_down,
                              size: 18,
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ] else if (reserveChevron)
                            const SizedBox(width: AppSpacing.xs + 18),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      LinearProgressIndicator(
                        value: (percent / 100).clamp(0, 1),
                        minHeight: 4,
                        borderRadius: BorderRadius.circular(2),
                        color: color,
                        backgroundColor:
                            theme.colorScheme.surfaceContainerHighest,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Kategori yang dibuka: latar sedikit terang, anggotanya di kotak
/// berbingkai di bawah baris kategori.
class _CategoryGroup extends StatelessWidget {
  const _CategoryGroup({
    required this.header,
    required this.members,
    required this.expanded,
  });

  final Widget header;
  final List<Widget> members;
  final bool expanded;

  @override
  Widget build(BuildContext context) {
    if (!expanded) {
      return header;
    }
    final theme = Theme.of(context);
    return Material(
      color: theme.colorScheme.surfaceContainerLow,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          header,
          Container(
            margin: const EdgeInsets.fromLTRB(
              AppSpacing.page,
              0,
              AppSpacing.page,
              AppSpacing.lg,
            ),
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: theme.colorScheme.outlineVariant),
            ),
            child: Material(
              type: MaterialType.transparency,
              child: Column(children: members),
            ),
          ),
        ],
      ),
    );
  }
}

class _MemberRow extends StatelessWidget {
  const _MemberRow({
    required this.position,
    required this.percent,
    required this.hide,
    required this.onTap,
  });

  final PortfolioPosition position;
  final double percent;
  final bool hide;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.bodyMedium;
    return MergeSemantics(
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 24),
            child: Row(
              children: [
                AssetCategoryIcon(
                  category: position.category,
                  marketSymbol: position.marketSymbol,
                  radius: 12,
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: _NameAndValue(
                    name: position.code,
                    nameStyle: style,
                    value: position.currentValue,
                    hide: hide,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Text(formatPercentage(percent), style: style),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Nama diikuti nilai rupiahnya yang abu; nilai bisa disembunyikan.
class _NameAndValue extends StatelessWidget {
  const _NameAndValue({
    required this.name,
    required this.nameStyle,
    required this.value,
    required this.hide,
  });

  final String name;
  final TextStyle? nameStyle;
  final double value;
  final bool hide;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Flexible(
          child: Text(
            name,
            style: nameStyle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        const SizedBox(width: AppSpacing.xs),
        BalanceVisibilityTap(
          child: Text(
            hide ? maskedBalance : formatCurrency(value),
            maxLines: 1,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      ],
    );
  }
}
