import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sararia_portfolio/core/router/app_router.dart';
import 'package:sararia_portfolio/core/theme/app_theme.dart';
import 'package:sararia_portfolio/features/backup/providers/backup_controller.dart';
import 'package:sararia_portfolio/features/portfolio/domain/domain.dart'
    show dayKeyOf;
import 'package:sararia_portfolio/features/portfolio/providers/overview_providers.dart'
    show nowProvider;
import 'package:sararia_portfolio/features/portfolio/providers/portfolio_providers.dart';
import 'package:sararia_portfolio/features/settings/providers/locale_provider.dart';
import 'package:sararia_portfolio/features/settings/providers/theme_mode_provider.dart';
import 'package:sararia_portfolio/l10n/app_localizations.dart';

class App extends ConsumerStatefulWidget {
  const App({super.key});

  @override
  ConsumerState<App> createState() => _AppState();
}

class _AppState extends ConsumerState<App> with WidgetsBindingObserver {
  // `resumed` juga terpicu saat kembali dari dialog sistem — termasuk bottom
  // sheet Google Sign-In dan share sheet. Hanya perlakukan sebagai "buka
  // aplikasi" kalau app benar-benar sempat masuk background.
  bool _wasPaused = false;

  final _messengerKey = GlobalKey<ScaffoldMessengerState>();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(ref.read(backupControllerProvider.notifier).maybeAutoBackup());
    });
    // Menyimpan titik histori bulan ini setiap kali nilai portofolio
    // berubah. Mendengarkan juga membuat harga pasar dimuat walau halaman
    // portofolio belum dibuka.
    ref.listenManual(monthlySnapshotProvider, (_, _) {}, fireImmediately: true);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached ||
        state == AppLifecycleState.hidden) {
      _wasPaused = true;
      return;
    }
    if (state == AppLifecycleState.resumed && _wasPaused) {
      _wasPaused = false;
      // Bisa sudah ganti bulan sejak app terakhir dibuka.
      ref.invalidate(monthlySnapshotProvider);
      // Ganti hari: grafik, return 1H, dan pembanding memakai tanggal baru.
      if (dayKeyOf(ref.read(nowProvider)) != dayKeyOf(DateTime.now())) {
        ref.invalidate(nowProvider);
      }
      unawaited(ref.read(backupControllerProvider.notifier).maybeAutoBackup());
    }
  }

  @override
  Widget build(BuildContext context) {
    final router = ref.watch(appRouterProvider);
    final themeMode = ref.watch(themeModeProvider);
    final locale = ref.watch(localeProvider);

    return MaterialApp.router(
      title: 'Sararia Portfolio',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: themeMode,
      locale: locale,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      scaffoldMessengerKey: _messengerKey,
      routerConfig: router,
    );
  }
}
