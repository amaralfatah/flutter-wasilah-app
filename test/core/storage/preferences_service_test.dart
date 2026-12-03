import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_wasilah_app/core/storage/preferences_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('SharedPreferencesService backup preferences', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
    });

    test('defaults to no last backup time and auto backup enabled', () async {
      final preferences = SharedPreferencesService(
        await SharedPreferences.getInstance(),
      );

      expect(preferences.readLastBackupAt(), isNull);
      expect(preferences.readAutoBackupEnabled(), isTrue);
      expect(preferences.readBackupConnected(), isFalse);
    });

    test('persists last backup time and auto backup toggle', () async {
      final preferences = SharedPreferencesService(
        await SharedPreferences.getInstance(),
      );
      final backupTime = DateTime(2026, 7, 18, 9, 30);

      await preferences.writeLastBackupAt(backupTime);
      await preferences.writeAutoBackupEnabled(enabled: false);

      expect(preferences.readLastBackupAt(), backupTime);
      expect(preferences.readAutoBackupEnabled(), isFalse);
    });

    test(
      'persists backup connected flag across connect and disconnect',
      () async {
        final preferences = SharedPreferencesService(
          await SharedPreferences.getInstance(),
        );

        await preferences.writeBackupConnected(connected: true);
        expect(preferences.readBackupConnected(), isTrue);

        await preferences.writeBackupConnected(connected: false);
        expect(preferences.readBackupConnected(), isFalse);
      },
    );

    test('defaults hide balance to false and persists toggle', () async {
      final preferences = SharedPreferencesService(
        await SharedPreferences.getInstance(),
      );

      expect(preferences.readHideBalance(), isFalse);

      await preferences.writeHideBalance(hidden: true);
      expect(preferences.readHideBalance(), isTrue);

      await preferences.writeHideBalance(hidden: false);
      expect(preferences.readHideBalance(), isFalse);
    });
  });
}
