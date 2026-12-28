import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sararia_portfolio/core/storage/preferences_service.dart';

/// Pengganti total nilai portofolio saat mode sembunyikan saldo aktif.
const maskedBalance = '••••••';

/// Setelan sembunyikan saldo: hanya total nilai portofolio (Beranda dan tengah
/// cincin alokasi). Angka lain, termasuk nilai tiap aset dan untung/rugi,
/// tetap tampil.
final hideBalanceProvider = NotifierProvider<HideBalanceController, bool>(
  HideBalanceController.new,
);

class HideBalanceController extends Notifier<bool> {
  @override
  bool build() => ref.watch(preferencesServiceProvider).readHideBalance();

  Future<void> toggle() => setHidden(hidden: !state);

  Future<void> setHidden({required bool hidden}) async {
    state = hidden;
    await ref.read(preferencesServiceProvider).writeHideBalance(hidden: hidden);
  }
}
