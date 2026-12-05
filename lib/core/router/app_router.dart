import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:sararia_portfolio/core/router/route_names.dart';
import 'package:sararia_portfolio/features/backup/presentation/pages/restore_page.dart';
import 'package:sararia_portfolio/features/market/presentation/pages/market_detail_page.dart';
import 'package:sararia_portfolio/features/portfolio/domain/domain.dart'
    show TxType;
import 'package:sararia_portfolio/features/portfolio/presentation/pages/asset_form_page.dart';
import 'package:sararia_portfolio/features/portfolio/presentation/pages/comparison_page.dart';
import 'package:sararia_portfolio/features/portfolio/presentation/pages/dashboard_page.dart';
import 'package:sararia_portfolio/features/portfolio/presentation/pages/holding_detail_page.dart';
import 'package:sararia_portfolio/features/portfolio/presentation/pages/master_asset_list_page.dart';
import 'package:sararia_portfolio/features/portfolio/presentation/pages/portfolio_page.dart';
import 'package:sararia_portfolio/features/portfolio/presentation/pages/rebuild_history_page.dart';
import 'package:sararia_portfolio/features/portfolio/presentation/pages/returns_page.dart';
import 'package:sararia_portfolio/features/portfolio/presentation/pages/sold_assets_page.dart';
import 'package:sararia_portfolio/features/portfolio/presentation/pages/transaction_form_page.dart';
import 'package:sararia_portfolio/features/settings/presentation/pages/settings_page.dart';
import 'package:sararia_portfolio/features/target/presentation/pages/target_detail_page.dart';
import 'package:sararia_portfolio/features/target/presentation/pages/target_form_page.dart';
import 'package:sararia_portfolio/features/target/presentation/pages/target_page.dart';
import 'package:sararia_portfolio/l10n/l10n_extensions.dart';

final appRouterProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: RouteNames.dashboard,
    routes: [
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return _AppShellScaffold(navigationShell: navigationShell);
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: RouteNames.dashboard,
                builder: (context, state) => const DashboardPage(),
                routes: [
                  GoRoute(
                    path: RouteNames.returnsSegment,
                    builder: (context, state) => const ReturnsPage(),
                  ),
                  GoRoute(
                    path: RouteNames.compareSegment,
                    builder: (context, state) => const ComparisonPage(),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: RouteNames.portfolio,
                builder: (context, state) => const PortfolioPage(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: RouteNames.target,
                builder: (context, state) => const TargetPage(),
              ),
            ],
          ),
        ],
      ),
      // ======================= PORTOFOLIO ========================
      GoRoute(
        path: RouteNames.soldAssets,
        builder: (context, state) => const SoldAssetsPage(),
      ),
      GoRoute(
        path: '${RouteNames.portfolio}/:id',
        builder: (context, state) {
          final assetId = state.pathParameters['id']!;
          return HoldingDetailPage(assetId: assetId);
        },
        routes: [
          GoRoute(
            path: RouteNames.portfolioMarketSegment,
            builder: (context, state) {
              final assetId = state.pathParameters['id']!;
              return MarketDetailPage(assetId: assetId);
            },
          ),
        ],
      ),

      // ======================= TRANSAKSI =========================
      // `/transaction/new` harus didaftarkan sebelum `/transaction/:txId`.
      GoRoute(
        path: RouteNames.transactionNew,
        builder: (context, state) => TransactionFormPage(
          assetId: state.uri.queryParameters['assetId'],
          initialType: TxType.values
              .asNameMap()[state.uri.queryParameters['type']],
        ),
      ),
      GoRoute(
        path: RouteNames.transactionEdit,
        builder: (context, state) =>
            TransactionFormPage(txId: state.pathParameters['txId']),
      ),

      // Dibuka dari ikon gerigi di Beranda, bukan tab.
      GoRoute(
        path: RouteNames.settings,
        builder: (context, state) => const SettingsPage(),
      ),

      // ======================= MASTER ASET =======================
      // Identitas aset (nama, kode, kategori, simbol pasar), dari Pengaturan.
      GoRoute(
        path: RouteNames.masterAssets,
        builder: (context, state) => const MasterAssetListPage(),
      ),
      GoRoute(
        path: RouteNames.masterAssetCreate,
        builder: (context, state) => const AssetFormPage(),
      ),
      GoRoute(
        path: '${RouteNames.masterAssets}/:id',
        builder: (context, state) {
          final assetId = state.pathParameters['id']!;
          return AssetFormPage(assetId: assetId);
        },
      ),

      GoRoute(
        path: RouteNames.targetCreate,
        builder: (context, state) => const TargetFormPage(),
      ),
      GoRoute(
        path: RouteNames.backupRestore,
        builder: (context, state) => const RestorePage(),
      ),
      GoRoute(
        path: RouteNames.rebuildHistory,
        builder: (context, state) => const RebuildHistoryPage(),
      ),
      GoRoute(
        path: '${RouteNames.target}/:id',
        builder: (context, state) {
          final targetId = state.pathParameters['id']!;
          return TargetDetailPage(targetId: targetId);
        },
        routes: [
          GoRoute(
            path: 'edit',
            builder: (context, state) {
              final targetId = state.pathParameters['id']!;
              return TargetFormPage(targetId: targetId);
            },
          ),
        ],
      ),
    ],
  );
});

class _AppShellScaffold extends StatelessWidget {
  const _AppShellScaffold({required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  static List<NavigationDestination> _destinations(BuildContext context) {
    final l10n = context.l10n;
    // Ikon garis tetap garis saat terpilih, hanya warnanya yang hijau —
    // seperti bar bawah Stockbit.
    NavigationDestination destination(IconData icon, String label) =>
        NavigationDestination(icon: Icon(icon), label: label);

    return [
      destination(Icons.home_outlined, l10n.navDashboardLabel),
      destination(Icons.pie_chart_outline, l10n.portfolioTitle),
      destination(Icons.track_changes, l10n.targetTitle),
    ];
  }

  void _onDestinationSelected(int index) {
    navigationShell.goBranch(
      index,
      initialLocation: index == navigationShell.currentIndex,
    );
  }

  @override
  Widget build(BuildContext context) {
    // Material 3 memindahkan navigasi ke sisi kiri mulai lebar 600dp. Di
    // tablet dan ponsel landscape, bar bawah memakan tinggi layar yang justru
    // paling langka di sana.
    if (MediaQuery.sizeOf(context).width < 600) {
      return Scaffold(
        body: navigationShell,
        bottomNavigationBar: Container(
          decoration: BoxDecoration(
            border: Border(
              top: BorderSide(
                color: Theme.of(context).colorScheme.outlineVariant,
                width: 0,
              ),
            ),
          ),
          child: NavigationBar(
            selectedIndex: navigationShell.currentIndex,
            onDestinationSelected: _onDestinationSelected,
            destinations: _destinations(context),
          ),
        ),
      );
    }

    return Scaffold(
      body: Row(
        children: [
          NavigationRail(
            selectedIndex: navigationShell.currentIndex,
            onDestinationSelected: _onDestinationSelected,
            labelType: NavigationRailLabelType.all,
            destinations: [
              for (final destination in _destinations(context))
                NavigationRailDestination(
                  icon: destination.icon,
                  selectedIcon: destination.selectedIcon,
                  label: Text(destination.label),
                ),
            ],
          ),
          const VerticalDivider(width: 1),
          Expanded(child: navigationShell),
        ],
      ),
    );
  }
}
