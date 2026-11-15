import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_wasilah_app/core/storage/preferences_service.dart';

/// Setelan "sembunyikan aset di bawah 1 USD": holding yang nilainya lebih
/// dari 0 tapi kurang dari 1 USD tidak ditampilkan di daftar portofolio.
/// Nilainya tetap ikut total; ini hanya soal tampilan.
final hideSmallHoldingsProvider =
    NotifierProvider<HideSmallHoldingsController, bool>(
      HideSmallHoldingsController.new,
    );

class HideSmallHoldingsController extends Notifier<bool> {
  @override
  bool build() => ref.watch(preferencesServiceProvider).readHideSmallHoldings();

  Future<void> setEnabled({required bool enabled}) async {
    state = enabled;
    await ref
        .read(preferencesServiceProvider)
        .writeHideSmallHoldings(enabled: enabled);
  }
}
