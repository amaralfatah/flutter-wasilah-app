import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

abstract interface class PreferencesService {
  ThemeMode readThemeMode();

  Future<void> writeThemeMode(ThemeMode mode);

  DateTime? readLastBackupAt();

  Future<void> writeLastBackupAt(DateTime value);

  bool readAutoBackupEnabled();

  Future<void> writeAutoBackupEnabled({required bool enabled});

  bool readBackupConnected();

  Future<void> writeBackupConnected({required bool connected});

  String? readBackupAccountEmail();

  Future<void> writeBackupAccountEmail(String? email);

  Locale? readLocale();

  Future<void> writeLocale(Locale? locale);

  /// Akun kas terakhir untuk "Bayar dari kas"; `null` bila terakhir tidak
  /// dipakai.
  String? readTradeCashAssetId();

  Future<void> writeTradeCashAssetId(String? assetId);

  /// Form beli/jual aset [assetId] diisi dengan total, bukan harga per unit.
  bool readTradeByTotal(String assetId);

  Future<void> writeTradeByTotal(String assetId, {required bool enabled});

  /// Mata uang tampilan detail aset [assetId]; `null` berarti bawaan.
  String? readDisplayCurrency(String assetId);

  Future<void> writeDisplayCurrency(String assetId, String? currency);

  /// Sembunyikan holding bernilai di bawah 1 USD dari daftar portofolio;
  /// bawaan nonaktif.
  bool readHideSmallHoldings();

  Future<void> writeHideSmallHoldings({required bool enabled});

  /// Sembunyikan nominal saldo dan jumlah unit di layar tampilan; bawaan
  /// nonaktif.
  bool readHideBalance();

  Future<void> writeHideBalance({required bool hidden});
}

class SharedPreferencesService implements PreferencesService {
  SharedPreferencesService(this._preferences);

  static const _themeModeKey = 'theme_mode';
  static const _lastBackupAtKey = 'last_backup_at_millis';
  static const _autoBackupEnabledKey = 'auto_backup_enabled';
  static const _backupConnectedKey = 'backup_account_connected';
  static const _backupAccountEmailKey = 'backup_account_email';
  static const _localeKey = 'locale';
  static const _displayCurrencyKeyPrefix = 'display_currency_';
  static const _tradeCashAssetKey = 'trade_cash_asset_id';
  static const _tradeByTotalKeyPrefix = 'trade_by_total_';

  @override
  bool readTradeByTotal(String assetId) =>
      _preferences.getBool('$_tradeByTotalKeyPrefix$assetId') ?? false;

  @override
  Future<void> writeTradeByTotal(String assetId, {required bool enabled}) =>
      _preferences.setBool('$_tradeByTotalKeyPrefix$assetId', enabled);

  @override
  String? readTradeCashAssetId() => _preferences.getString(_tradeCashAssetKey);

  @override
  Future<void> writeTradeCashAssetId(String? assetId) => assetId == null
      ? _preferences.remove(_tradeCashAssetKey)
      : _preferences.setString(_tradeCashAssetKey, assetId);
  static const _hideSmallHoldingsKey = 'hide_small_holdings';
  static const _hideBalanceKey = 'hide_balance';

  final SharedPreferences _preferences;

  @override
  ThemeMode readThemeMode() {
    final rawValue = _preferences.getString(_themeModeKey);
    return switch (rawValue) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.system,
    };
  }

  @override
  Future<void> writeThemeMode(ThemeMode mode) {
    return _preferences.setString(_themeModeKey, mode.name);
  }

  @override
  DateTime? readLastBackupAt() {
    final millis = _preferences.getInt(_lastBackupAtKey);
    if (millis == null) {
      return null;
    }
    return DateTime.fromMillisecondsSinceEpoch(millis);
  }

  @override
  Future<void> writeLastBackupAt(DateTime value) {
    return _preferences.setInt(
      _lastBackupAtKey,
      value.millisecondsSinceEpoch,
    );
  }

  @override
  bool readAutoBackupEnabled() {
    return _preferences.getBool(_autoBackupEnabledKey) ?? true;
  }

  @override
  Future<void> writeAutoBackupEnabled({required bool enabled}) {
    return _preferences.setBool(_autoBackupEnabledKey, enabled);
  }

  @override
  bool readBackupConnected() {
    return _preferences.getBool(_backupConnectedKey) ?? false;
  }

  @override
  Future<void> writeBackupConnected({required bool connected}) {
    return _preferences.setBool(_backupConnectedKey, connected);
  }

  @override
  String? readBackupAccountEmail() {
    final email = _preferences.getString(_backupAccountEmailKey);
    if (email == null || email.isEmpty) {
      return null;
    }
    return email;
  }

  @override
  Future<void> writeBackupAccountEmail(String? email) {
    if (email == null || email.isEmpty) {
      return _preferences.remove(_backupAccountEmailKey);
    }
    return _preferences.setString(_backupAccountEmailKey, email);
  }

  @override
  Locale? readLocale() {
    final rawValue = _preferences.getString(_localeKey);
    if (rawValue == null || rawValue.isEmpty) {
      return null;
    }
    return Locale(rawValue);
  }

  @override
  Future<void> writeLocale(Locale? locale) {
    if (locale == null) {
      return _preferences.remove(_localeKey);
    }
    return _preferences.setString(_localeKey, locale.languageCode);
  }

  @override
  String? readDisplayCurrency(String assetId) =>
      _preferences.getString('$_displayCurrencyKeyPrefix$assetId');

  @override
  Future<void> writeDisplayCurrency(String assetId, String? currency) {
    final key = '$_displayCurrencyKeyPrefix$assetId';
    return currency == null
        ? _preferences.remove(key)
        : _preferences.setString(key, currency);
  }

  @override
  bool readHideSmallHoldings() =>
      _preferences.getBool(_hideSmallHoldingsKey) ?? false;

  @override
  Future<void> writeHideSmallHoldings({required bool enabled}) =>
      _preferences.setBool(_hideSmallHoldingsKey, enabled);

  @override
  bool readHideBalance() => _preferences.getBool(_hideBalanceKey) ?? false;

  @override
  Future<void> writeHideBalance({required bool hidden}) =>
      _preferences.setBool(_hideBalanceKey, hidden);
}

final sharedPreferencesProvider = Provider<SharedPreferences>((ref) {
  throw UnimplementedError('SharedPreferences belum diinisialisasi.');
});

final preferencesServiceProvider = Provider<PreferencesService>((ref) {
  return SharedPreferencesService(ref.watch(sharedPreferencesProvider));
});
