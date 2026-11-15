import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_wasilah_app/core/storage/preferences_service.dart';

/// Mata uang yang dipilih untuk menampilkan detail satu aset (`IDR`/`USD`);
/// `null` berarti mengikuti mata uang harga beli aset. Diingat per aset.
final NotifierProviderFamily<DisplayCurrencyController, String?, String>
displayCurrencyProvider =
    NotifierProvider.family<DisplayCurrencyController, String?, String>(
      DisplayCurrencyController.new,
    );

class DisplayCurrencyController extends FamilyNotifier<String?, String> {
  @override
  String? build(String assetId) =>
      ref.watch(preferencesServiceProvider).readDisplayCurrency(assetId);

  Future<void> select(String currency) async {
    state = currency;
    await ref
        .read(preferencesServiceProvider)
        .writeDisplayCurrency(
          arg,
          currency,
        );
  }
}
