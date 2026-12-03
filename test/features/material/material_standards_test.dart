import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_wasilah_app/core/storage/preferences_service.dart';
import 'package:flutter_wasilah_app/core/theme/app_spacing.dart';
import 'package:flutter_wasilah_app/features/portfolio/data/models/asset.dart';
import 'package:flutter_wasilah_app/features/portfolio/presentation/pages/dashboard_page.dart';
import 'package:flutter_wasilah_app/features/portfolio/presentation/pages/portfolio_history_page.dart';
import 'package:flutter_wasilah_app/features/portfolio/presentation/pages/portfolio_page.dart';
import 'package:flutter_wasilah_app/features/portfolio/providers/portfolio_providers.dart';
import 'package:flutter_wasilah_app/features/settings/presentation/pages/settings_page.dart';
import 'package:flutter_wasilah_app/features/target/presentation/pages/target_detail_page.dart';
import 'package:flutter_wasilah_app/features/target/presentation/pages/target_form_page.dart';
import 'package:flutter_wasilah_app/features/target/presentation/pages/target_page.dart';
import 'package:flutter_wasilah_app/features/target/presentation/widgets/target_allocation_item.dart';
import 'package:flutter_wasilah_app/l10n/app_localizations.dart';
import 'package:flutter_wasilah_app/shared/widgets/app_primary_button.dart';
import 'package:flutter_wasilah_app/shared/widgets/app_select_field.dart';

import '../../helpers/mock_portfolio_repository.dart';

void main() {
  testWidgets('dashboard uses pull-to-refresh for top-level content', (
    tester,
  ) async {
    await tester.pumpWidget(
      _buildApp(
        child: const DashboardPage(),
        repository: MockPortfolioRepository(simulatedDelay: Duration.zero),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.byType(RefreshIndicator), findsOneWidget);
  });

  testWidgets('history uses pull-to-refresh for top-level content', (
    tester,
  ) async {
    await tester.pumpWidget(
      _buildApp(
        child: const PortfolioHistoryPage(),
        repository: MockPortfolioRepository(simulatedDelay: Duration.zero),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.byType(RefreshIndicator), findsOneWidget);
  });

  testWidgets('portfolio page uses pull-to-refresh for top-level content', (
    tester,
  ) async {
    await tester.pumpWidget(
      _buildApp(
        child: const PortfolioPage(),
        repository: MockPortfolioRepository(simulatedDelay: Duration.zero),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.byType(RefreshIndicator), findsOneWidget);
    expect(_scrollPadding(tester).bottom, greaterThan(AppSpacing.xl));
  });

  testWidgets('target page shows allocation progress indicators', (
    tester,
  ) async {
    await tester.pumpWidget(
      _buildApp(
        child: const TargetPage(),
        repository: MockPortfolioRepository(simulatedDelay: Duration.zero),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.byType(RefreshIndicator), findsOneWidget);
    expect(find.byType(TargetAllocationItem), findsWidgets);
    expect(_scrollPadding(tester).bottom, greaterThan(AppSpacing.xl));
  });

  testWidgets('target detail shows values derived from target percentages', (
    tester,
  ) async {
    await tester.pumpWidget(
      _buildApp(
        child: const TargetDetailPage(targetId: 'target-crypto'),
        repository: MockPortfolioRepository(simulatedDelay: Duration.zero),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('Nilai target'), findsOneWidget);
    expect(find.text('19.250.000'), findsOneWidget);
    // Kepala halaman: nilai aktual besar dan selisihnya dari target.
    expect(find.text('Rp18.200.000'), findsOneWidget);
    expect(find.textContaining('-1.050.000'), findsOneWidget);
    expect(find.text('Perlu ditambah'), findsOneWidget);
  });

  testWidgets('target form follows the same Material pattern as asset form', (
    tester,
  ) async {
    await tester.pumpWidget(
      _buildApp(
        child: const TargetFormPage(targetId: 'target-crypto'),
        repository: MockPortfolioRepository(simulatedDelay: Duration.zero),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.byType(AppPrimaryButton), findsOneWidget);
    expect(find.text('Simpan perubahan'), findsOneWidget);
    expect(find.widgetWithText(OutlinedButton, 'Hapus target'), findsOneWidget);

    // Kategori dikunci saat edit: id target diturunkan dari kategori.
    expect(find.text('Kripto'), findsOneWidget);
    final lockedField = tester.widget<AppSelectField<AssetCategory>>(
      find.byType(AppSelectField<AssetCategory>),
    );
    expect(lockedField.enabled, isFalse);
  });

  testWidgets('target form in add mode only offers categories without target', (
    tester,
  ) async {
    await tester.pumpWidget(
      _buildApp(
        child: const TargetFormPage(),
        repository: MockPortfolioRepository(simulatedDelay: Duration.zero),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.byType(AppPrimaryButton), findsOneWidget);
    expect(find.widgetWithText(OutlinedButton, 'Hapus target'), findsNothing);

    await tester.tap(find.byType(AppSelectField<AssetCategory>));
    await tester.pumpAndSettle();

    expect(find.text('Logam Mulia'), findsOneWidget);
    expect(find.text('Indeks / ETF'), findsWidgets);
    expect(find.text('Kripto'), findsNothing);
  });

  testWidgets('settings uses the standard Material about dialog flow', (
    tester,
  ) async {
    await tester.pumpWidget(
      _buildApp(
        child: const SettingsPage(),
        repository: MockPortfolioRepository(simulatedDelay: Duration.zero),
      ),
    );

    await tester.pumpAndSettle();
    // Master aset dikelola dari Setelan, terpisah dari tab Portofolio.
    expect(find.text('Daftar aset'), findsOneWidget);
    // ListView lazy: baris paling bawah baru dibangun setelah digulir.
    await tester.scrollUntilVisible(find.text('Tentang aplikasi'), 200);
    expect(find.text('Tentang aplikasi'), findsOneWidget);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tentang aplikasi'));
    await tester.pumpAndSettle();

    expect(find.text('Sararia Portfolio'), findsOneWidget);
    expect(find.text('1.3.0+6'), findsWidgets);
  });
}

Widget _buildApp({
  required Widget child,
  required MockPortfolioRepository repository,
}) {
  return ProviderScope(
    overrides: [
      portfolioRepositoryProvider.overrideWithValue(repository),
      assetRepositoryProvider.overrideWithValue(repository),
      preferencesServiceProvider.overrideWithValue(_FakePreferencesService()),
    ],
    child: MaterialApp(
      locale: const Locale('id'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: child,
    ),
  );
}

class _FakePreferencesService implements PreferencesService {
  final _displayCurrencies = <String, String>{};

  @override
  String? readDisplayCurrency(String assetId) => _displayCurrencies[assetId];

  @override
  Future<void> writeDisplayCurrency(String assetId, String? currency) async {
    if (currency == null) {
      _displayCurrencies.remove(assetId);
    } else {
      _displayCurrencies[assetId] = currency;
    }
  }

  bool _autoRecordMarketValues = true;

  @override
  bool readAutoRecordMarketValues() => _autoRecordMarketValues;

  @override
  Future<void> writeAutoRecordMarketValues({required bool enabled}) async {
    _autoRecordMarketValues = enabled;
  }

  bool _hideSmallHoldings = false;

  @override
  bool readHideSmallHoldings() => _hideSmallHoldings;

  @override
  Future<void> writeHideSmallHoldings({required bool enabled}) async {
    _hideSmallHoldings = enabled;
  }

  bool _hideBalance = false;

  @override
  bool readHideBalance() => _hideBalance;

  @override
  Future<void> writeHideBalance({required bool hidden}) async {
    _hideBalance = hidden;
  }

  ThemeMode _themeMode = ThemeMode.system;
  DateTime? _lastBackupAt;
  bool _autoBackupEnabled = true;
  bool _backupConnected = false;
  String? _backupAccountEmail;

  @override
  ThemeMode readThemeMode() => _themeMode;

  @override
  Future<void> writeThemeMode(ThemeMode mode) async {
    _themeMode = mode;
  }

  @override
  DateTime? readLastBackupAt() => _lastBackupAt;

  @override
  Future<void> writeLastBackupAt(DateTime value) async {
    _lastBackupAt = value;
  }

  @override
  bool readAutoBackupEnabled() => _autoBackupEnabled;

  @override
  Future<void> writeAutoBackupEnabled({required bool enabled}) async {
    _autoBackupEnabled = enabled;
  }

  @override
  bool readBackupConnected() => _backupConnected;

  @override
  Future<void> writeBackupConnected({required bool connected}) async {
    _backupConnected = connected;
  }

  @override
  String? readBackupAccountEmail() => _backupAccountEmail;

  @override
  Future<void> writeBackupAccountEmail(String? email) async {
    _backupAccountEmail = email;
  }

  Locale? _locale;

  @override
  Locale? readLocale() => _locale;

  @override
  Future<void> writeLocale(Locale? locale) async {
    _locale = locale;
  }
}

EdgeInsets _scrollPadding(WidgetTester tester) {
  final scrollView = tester.widget<SingleChildScrollView>(
    find.byType(SingleChildScrollView),
  );

  return scrollView.padding! as EdgeInsets;
}
