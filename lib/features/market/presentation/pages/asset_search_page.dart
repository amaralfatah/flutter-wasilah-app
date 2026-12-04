import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sararia_portfolio/core/theme/app_spacing.dart';
import 'package:sararia_portfolio/features/market/data/models/market_search_result.dart';
import 'package:sararia_portfolio/features/market/providers/market_providers.dart';
import 'package:sararia_portfolio/features/portfolio/data/models/asset.dart';
import 'package:sararia_portfolio/features/portfolio/presentation/utils/asset_category_l10n.dart';
import 'package:sararia_portfolio/features/portfolio/presentation/widgets/asset_category_icon.dart';
import 'package:sararia_portfolio/l10n/l10n_extensions.dart';
import 'package:sararia_portfolio/shared/widgets/app_loading.dart';

/// Halaman cari saham & kripto, meniru layar search Stockbit: kotak cari
/// di app bar, tab per kategori, lalu daftar per bagian dengan logo,
/// kode tebal, dan nama di satu baris. Mengembalikan [MarketSearchResult]
/// yang dipilih lewat `Navigator.pop`, atau `null`.
class AssetSearchPage extends ConsumerStatefulWidget {
  const AssetSearchPage({super.key});

  /// Jeda sebelum mencari, supaya tidak ada request di tiap ketikan.
  static const debounce = Duration(milliseconds: 400);

  @override
  ConsumerState<AssetSearchPage> createState() => _AssetSearchPageState();
}

/// Tab filter; `null` = semua kategori.
const _tabs = <AssetCategory?>[
  null,
  AssetCategory.stock,
  AssetCategory.indexEtf,
  AssetCategory.crypto,
];

class _AssetSearchPageState extends ConsumerState<AssetSearchPage> {
  final _controller = TextEditingController();
  Timer? _debounce;
  String _query = '';

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _onChanged(String value) {
    // Rebuild langsung supaya tombol hapus muncul/hilang tanpa menunggu.
    setState(() {});
    _debounce?.cancel();
    _debounce = Timer(AssetSearchPage.debounce, () {
      if (mounted) {
        setState(() => _query = value.trim());
      }
    });
  }

  void _clear() {
    _debounce?.cancel();
    _controller.clear();
    setState(() => _query = '');
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    return DefaultTabController(
      length: _tabs.length,
      child: Scaffold(
        appBar: AppBar(
          titleSpacing: 0,
          toolbarHeight: 64,
          title: Padding(
            padding: const EdgeInsets.only(right: AppSpacing.lg),
            child: _SearchBox(
              controller: _controller,
              hint: l10n.assetSearchHint,
              onChanged: _onChanged,
              onSubmitted: (value) {
                _debounce?.cancel();
                setState(() => _query = value.trim());
              },
              onClear: _clear,
            ),
          ),
          bottom: TabBar(
            // Bisa digeser seperti tab search Stockbit, supaya label
            // "Indeks / ETF" tidak terpotong di layar sempit.
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            tabs: [
              for (final category in _tabs)
                Tab(
                  text: category == null
                      ? l10n.assetSearchTabAll.toUpperCase()
                      : category.localizedLabel(l10n).toUpperCase(),
                ),
            ],
          ),
        ),
        body: SafeArea(
          top: false,
          child: TabBarView(
            children: [
              for (final category in _tabs)
                _ResultsView(query: _query, category: category),
            ],
          ),
        ),
      ),
    );
  }
}

class _SearchBox extends StatelessWidget {
  const _SearchBox({
    required this.controller,
    required this.hint,
    required this.onChanged,
    required this.onSubmitted,
    required this.onClear,
  });

  final TextEditingController controller;
  final String hint;
  final ValueChanged<String> onChanged;
  final ValueChanged<String> onSubmitted;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    const noBorder = OutlineInputBorder(
      borderSide: BorderSide.none,
      borderRadius: BorderRadius.all(Radius.circular(8)),
    );

    return TextField(
      controller: controller,
      autofocus: true,
      textInputAction: TextInputAction.search,
      textCapitalization: TextCapitalization.characters,
      onChanged: onChanged,
      onSubmitted: onSubmitted,
      style: Theme.of(context).textTheme.bodyLarge,
      decoration: InputDecoration(
        isDense: true,
        filled: true,
        fillColor: colorScheme.surfaceContainerHigh,
        hintText: hint,
        border: noBorder,
        enabledBorder: noBorder,
        focusedBorder: noBorder,
        contentPadding: const EdgeInsets.symmetric(vertical: 12),
        prefixIcon: Icon(
          Icons.search,
          color: colorScheme.onSurfaceVariant,
        ),
        suffixIcon: controller.text.isEmpty
            ? null
            : IconButton(
                onPressed: onClear,
                tooltip: MaterialLocalizations.of(context).deleteButtonTooltip,
                icon: CircleAvatar(
                  radius: 10,
                  backgroundColor: colorScheme.onSurfaceVariant,
                  child: Icon(
                    Icons.close,
                    size: 14,
                    color: colorScheme.surface,
                  ),
                ),
              ),
      ),
    );
  }
}

class _ResultsView extends ConsumerWidget {
  const _ResultsView({required this.query, required this.category});

  final String query;

  /// `null` = tab Semua: hasil dikelompokkan per kategori.
  final AssetCategory? category;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    if (query.isEmpty) {
      return _Message(l10n.assetSearchIntro);
    }

    final resultsValue = ref.watch(marketSearchProvider(query));
    return resultsValue.when(
      loading: () => const AppLoading(),
      error: (_, _) => _Message(
        l10n.assetSearchFailedMessage,
        onRetry: () => ref.invalidate(marketSearchProvider(query)),
      ),
      data: (results) {
        final sections = <(AssetCategory, List<MarketSearchResult>)>[
          for (final section in _tabs.nonNulls)
            if (category == null || category == section)
              (section, results.where((r) => r.category == section).toList()),
        ].where((section) => section.$2.isNotEmpty).toList();

        if (sections.isEmpty) {
          return _Message(l10n.assetSearchEmptyMessage);
        }

        return ListView(
          padding: const EdgeInsets.only(bottom: AppSpacing.xl),
          children: [
            for (final (section, items) in sections) ...[
              _SectionHeader(section.localizedLabel(l10n)),
              for (final item in items) _ResultRow(item),
            ],
          ],
        );
      },
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.xl,
        AppSpacing.lg,
        AppSpacing.sm,
      ),
      child: Text(
        title,
        style: Theme.of(context).textTheme.titleMedium?.copyWith(
          fontSize: 18,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _ResultRow extends StatelessWidget {
  const _ResultRow(this.result);

  final MarketSearchResult result;

  /// Saham/ETF BEI dan indeks cukup kodenya (`BBRI`, `JKSE`), seperti
  /// Stockbit; selain itu simbol lengkap supaya bursa/pasangan mata uangnya
  /// terbedakan (`IBKD.SI`, `BTC-USD`).
  String get _label =>
      result.symbol.endsWith('.JK') || result.symbol.startsWith('^')
      ? result.code
      : result.symbol;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;

    return InkWell(
      onTap: () => Navigator.of(context).pop(result),
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(color: colorScheme.outlineVariant, width: 0.5),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: 14,
          ),
          child: Row(
            children: [
              AssetCategoryIcon(
                category: result.category,
                marketSymbol: result.symbol,
                radius: 16,
              ),
              const SizedBox(width: AppSpacing.md),
              Text(
                _label,
                style: textTheme.bodyLarge?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Text(
                  result.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.bodyMedium?.copyWith(
                    color: colorScheme.onSurface.withValues(alpha: 0.85),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Message extends StatelessWidget {
  const _Message(this.message, {this.onRetry});

  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        children: [
          Text(
            message,
            textAlign: TextAlign.center,
            style: textTheme.bodyMedium?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
          if (onRetry != null) ...[
            const SizedBox(height: AppSpacing.md),
            TextButton(
              onPressed: onRetry,
              child: Text(context.l10n.appErrorRetryButtonLabel),
            ),
          ],
        ],
      ),
    );
  }
}
