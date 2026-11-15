import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_wasilah_app/core/router/app_router.dart';
import 'package:flutter_wasilah_app/core/theme/app_theme.dart';
import 'package:flutter_wasilah_app/features/backup/providers/backup_controller.dart';
import 'package:flutter_wasilah_app/features/portfolio/data/repository/portfolio_repository.dart';
import 'package:flutter_wasilah_app/features/portfolio/providers/auto_market_record_provider.dart';
import 'package:flutter_wasilah_app/features/portfolio/providers/portfolio_providers.dart';
import 'package:flutter_wasilah_app/features/portfolio/providers/update_asset_value_controller.dart';
import 'package:flutter_wasilah_app/features/settings/providers/locale_provider.dart';
import 'package:flutter_wasilah_app/features/settings/providers/theme_mode_provider.dart';
import 'package:flutter_wasilah_app/l10n/app_localizations.dart';
import 'package:flutter_wasilah_app/l10n/l10n_extensions.dart';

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

  /// Pencatatan otomatis yang gagal tidak diulang sampai app dibuka lagi,
  /// supaya tidak berputar terus; tombol catat manual tetap tersedia.
  bool _autoRecordBlocked = false;
  bool _autoRecording = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(ref.read(backupControllerProvider.notifier).maybeAutoBackup());
    });
    // Mendengarkan juga membuat harga pasar dimuat walau halaman portofolio
    // belum dibuka.
    ref.listenManual(
      pendingMarketRecordsProvider,
      (_, records) => unawaited(_maybeAutoRecord(records)),
      fireImmediately: true,
    );
  }

  /// Catat nilai pasar holding yang belum dicatat bulan ini, sekali per
  /// pembukaan app, bila setelannya aktif.
  Future<void> _maybeAutoRecord(List<AssetValueRecord> records) async {
    if (records.isEmpty ||
        _autoRecording ||
        _autoRecordBlocked ||
        !ref.read(autoRecordMarketValuesProvider)) {
      return;
    }
    _autoRecording = true;
    try {
      await ref
          .read(updateAssetValueControllerProvider.notifier)
          .recordMarketValues(records);
      final messengerContext = _messengerKey.currentContext;
      if (messengerContext != null && messengerContext.mounted) {
        _messengerKey.currentState?.showSnackBar(
          SnackBar(
            content: Text(
              messengerContext.l10n.autoRecordMarketValuesSuccess(
                records.length,
              ),
            ),
          ),
        );
      }
    } on Object catch (_) {
      _autoRecordBlocked = true;
    } finally {
      _autoRecording = false;
    }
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
      _autoRecordBlocked = false;
      // Bisa sudah ganti bulan sejak app terakhir dibuka.
      ref.invalidate(pendingMarketRecordsProvider);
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
