import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sararia_portfolio/features/portfolio/providers/portfolio_providers.dart';
import 'package:sararia_portfolio/l10n/l10n_extensions.dart';

/// Garis progres tipis di bawah AppBar selama harga pasar diambil dari
/// Yahoo. Tingginya tetap saat tidak memuat supaya konten tidak bergeser.
class MarketPriceProgressBar extends ConsumerWidget
    implements PreferredSizeWidget {
  const MarketPriceProgressBar({super.key});

  static const double _height = 2;

  @override
  Size get preferredSize => const Size.fromHeight(_height);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final updating = ref.watch(marketPricesUpdatingProvider);
    return SizedBox(
      height: _height,
      child: AnimatedOpacity(
        opacity: updating ? 1 : 0,
        duration: const Duration(milliseconds: 200),
        child: updating
            ? LinearProgressIndicator(
                minHeight: _height,
                semanticsLabel: context.l10n.marketUpdatingPrices,
              )
            : null,
      ),
    );
  }
}
