import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:sararia_portfolio/features/market/providers/market_providers.dart';
import 'package:sararia_portfolio/features/portfolio/data/models/asset.dart';

/// Logo per simbol pasar (prefix sebelum `.` atau `-`, mis. `BTC-USD` ->
/// `BTC`).
/// Logo bawaan ini didahulukan; aset lain memakai logo unduhan
/// ([assetLogoProvider]) dan jatuh ke icon kategori bila tidak ada.
const Map<String, String> _logoAssetBySymbol = {
  'BTC': 'assets/logos/btc.svg',
  'SPY': 'assets/logos/spy.svg',
};

class AssetCategoryIcon extends ConsumerWidget {
  const AssetCategoryIcon({
    required this.category,
    super.key,
    this.marketSymbol,
    this.color,
    this.radius = 20,
  });

  /// Ukuran di kepala halaman detail; baris daftar memakai bawaannya.
  static const double headerRadius = 24;

  final AssetCategory category;

  /// Simbol Yahoo Finance aset (mis. `BMRI.JK`, `BTC-USD`); dipakai mencari
  /// logo di [_logoAssetBySymbol] sebelum jatuh ke icon kategori.
  final String? marketSymbol;

  /// Warna latar; default abu netral.
  final Color? color;
  final double radius;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Tanpa logo: lingkaran abu netral dengan ikon kategori, supaya warna
    // tetap tenang seperti Stockbit (warna hanya untuk naik/turun).
    final colorScheme = Theme.of(context).colorScheme;
    final background = color ?? colorScheme.surfaceContainerHighest;
    final foreground = color == null
        ? colorScheme.onSurface
        : ThemeData.estimateBrightnessForColor(background) == Brightness.dark
        ? Colors.white
        : Colors.black87;

    final fallback = CircleAvatar(
      radius: radius,
      backgroundColor: background,
      foregroundColor: foreground,
      child: Icon(_iconForCategory(category), size: radius),
    );

    final symbol = marketSymbol;
    final logoAsset = _logoAssetForSymbol(symbol);
    if (logoAsset != null) {
      return _logoCircle(SvgPicture.asset(logoAsset));
    }
    if (symbol == null || symbol.trim().isEmpty) {
      return fallback;
    }

    // Selama logo diunduh, atau bila tidak ada, ikon kategori tetap tampil.
    final logo = ref.watch(assetLogoProvider(symbol)).valueOrNull;
    if (logo == null) {
      return fallback;
    }
    final image = Image.file(
      logo.file,
      fit: logo.round ? BoxFit.cover : BoxFit.contain,
      errorBuilder: (_, _, _) => fallback,
    );
    if (logo.round) {
      return ClipOval(
        child: SizedBox.square(dimension: radius * 2, child: image),
      );
    }
    return _logoCircle(image);
  }

  // Logo brand didesain untuk latar putih; paksa putih terlepas dari tema
  // agar warna aslinya (mis. biru Mandiri, oranye BTC) tidak bentrok.
  Widget _logoCircle(Widget logo) {
    return CircleAvatar(
      radius: radius,
      backgroundColor: Colors.white,
      child: Padding(padding: EdgeInsets.all(radius * 0.2), child: logo),
    );
  }

  static String? _logoAssetForSymbol(String? marketSymbol) {
    if (marketSymbol == null) return null;
    final ticker = marketSymbol.split('.').first.split('-').first;
    return _logoAssetBySymbol[ticker.toUpperCase()];
  }

  IconData _iconForCategory(AssetCategory category) {
    switch (category) {
      case AssetCategory.crypto:
        return Icons.currency_bitcoin;
      case AssetCategory.stock:
        return Icons.show_chart;
      case AssetCategory.mutualFund:
        return Icons.pie_chart_outline;
      case AssetCategory.indexEtf:
        return Icons.stacked_line_chart;
      case AssetCategory.preciousMetal:
        return Icons.diamond_outlined;
      case AssetCategory.cash:
        return Icons.account_balance_wallet_outlined;
      case AssetCategory.other:
        return Icons.category_outlined;
    }
  }
}
