import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_wasilah_app/core/storage/preferences_service.dart';

/// Setelan "catat nilai pasar otomatis": saat app dibuka dan ada holding
/// bernilai pasar yang belum dicatat bulan ini, nilainya langsung dicatat
/// (lihat `pendingMarketRecordsProvider`).
final autoRecordMarketValuesProvider =
    NotifierProvider<AutoRecordMarketValuesController, bool>(
      AutoRecordMarketValuesController.new,
    );

class AutoRecordMarketValuesController extends Notifier<bool> {
  @override
  bool build() =>
      ref.watch(preferencesServiceProvider).readAutoRecordMarketValues();

  Future<void> setEnabled({required bool enabled}) async {
    state = enabled;
    await ref
        .read(preferencesServiceProvider)
        .writeAutoRecordMarketValues(enabled: enabled);
  }
}
