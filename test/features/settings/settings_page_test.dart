import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sararia_portfolio/core/storage/preferences_service.dart';
import 'package:sararia_portfolio/features/settings/presentation/pages/settings_page.dart';
import 'package:sararia_portfolio/features/settings/providers/locale_provider.dart';
import 'package:sararia_portfolio/features/settings/providers/theme_mode_provider.dart';
import 'package:sararia_portfolio/l10n/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets(
    'tema dan bahasa dipilih dari sheet, termasuk kembali ke Sistem',
    (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      final preferences = await SharedPreferences.getInstance();
      final container = ProviderContainer(
        overrides: [sharedPreferencesProvider.overrideWithValue(preferences)],
      );
      addTearDown(container.dispose);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(
            locale: Locale('id'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: SettingsPage(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      Future<void> pick(String row, String option) async {
        await tester.tap(find.text(row));
        await tester.pumpAndSettle();
        await tester.tap(find.text(option).last);
        await tester.pumpAndSettle();
      }

      await pick('Tema', 'Gelap');
      expect(container.read(themeModeProvider), ThemeMode.dark);

      await pick('Bahasa', 'English');
      expect(container.read(localeProvider), const Locale('en'));

      // Menutup sheet tanpa memilih tidak mengubah apa pun.
      await tester.tap(find.text('Bahasa'));
      await tester.pumpAndSettle();
      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();
      expect(container.read(localeProvider), const Locale('en'));

      await pick('Bahasa', 'Sistem');
      expect(container.read(localeProvider), isNull);
    },
  );
}
