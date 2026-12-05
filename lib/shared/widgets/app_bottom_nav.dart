import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

typedef AppBottomNavItem = ({Widget icon, String label});

/// Bar bawah ala Stockbit: garis pemisah 1 dp, tinggi 56 dp, ikon 8 dp dari
/// atas dengan label menempel di bawahnya, tanpa pil indikator. `NavigationBar`
/// M3 tidak bisa serapat itu karena ikonnya selalu berkotak indikator 32 dp.
/// Ukuran dan warna diambil dari `navigationBarTheme`.
class AppBottomNav extends StatelessWidget {
  const AppBottomNav({
    required this.items,
    required this.currentIndex,
    required this.onSelected,
    super.key,
  });

  final List<AppBottomNavItem> items;
  final int currentIndex;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final theme = NavigationBarTheme.of(context);
    return Material(
      color: theme.backgroundColor,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Divider(
            height: 1,
            thickness: 1,
            color: Theme.of(context).colorScheme.surfaceContainer,
          ),
          SafeArea(
            top: false,
            child: SizedBox(
              height: theme.height ?? 56,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final (index, item) in items.indexed)
                    Expanded(
                      child: _NavButton(
                        item: item,
                        selected: index == currentIndex,
                        onTap: () {
                          unawaited(HapticFeedback.selectionClick());
                          onSelected(index);
                        },
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _NavButton extends StatelessWidget {
  const _NavButton({
    required this.item,
    required this.selected,
    required this.onTap,
  });

  final AppBottomNavItem item;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = NavigationBarTheme.of(context);
    final states = {if (selected) WidgetState.selected};
    return MergeSemantics(
      child: Semantics(
        button: true,
        selected: selected,
        child: InkResponse(
          onTap: onTap,
          radius: 40,
          child: Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Column(
              children: [
                IconTheme.merge(
                  data:
                      theme.iconTheme?.resolve(states) ?? const IconThemeData(),
                  child: item.icon,
                ),
                Text(
                  item.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  // Batas yang sama dengan NavigationBar M3, supaya huruf
                  // besar tidak meluber dari bar setinggi 56 dp.
                  textScaler: MediaQuery.textScalerOf(
                    context,
                  ).clamp(maxScaleFactor: 1.3),
                  style: theme.labelTextStyle?.resolve(states),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
