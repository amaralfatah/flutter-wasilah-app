import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_wasilah_app/core/storage/preferences_service.dart';

/// Pengganti nominal uang dan jumlah unit saat mode sembunyikan saldo aktif.
const maskedBalance = '••••••';

/// Setelan sembunyikan nominal saldo dan jumlah unit ala Stockbit/Bibit;
/// persentase, warna untung/rugi, dan harga pasar per unit tetap ditampilkan.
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
