import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sararia_portfolio/core/database/app_database.dart';
import 'package:sararia_portfolio/features/portfolio/data/repository/drift_transaction_repository.dart';
import 'package:sararia_portfolio/features/portfolio/data/repository/transaction_repository.dart';
import 'package:sararia_portfolio/features/portfolio/domain/domain.dart';

final transactionRepositoryProvider = Provider<TransactionRepository>((ref) {
  return DriftTransactionRepository(ref.watch(appDatabaseProvider));
});

/// Transaksi satu aset, terbaru dulu. Ikut segar setiap ada tulis.
final StreamProviderFamily<List<Tx>, String> assetTransactionsProvider =
    StreamProvider.family<List<Tx>, String>((ref, assetId) {
      return ref
          .watch(transactionRepositoryProvider)
          .watchTransactions(assetId: assetId);
    });

final transactionControllerProvider =
    AsyncNotifierProvider<TransactionController, void>(
      TransactionController.new,
    );

class TransactionController extends AsyncNotifier<void> {
  @override
  FutureOr<void> build() {}

  TransactionRepository get _repo => ref.read(transactionRepositoryProvider);

  Future<void> add(Tx tx) => _run(() => _repo.addTransaction(tx));

  Future<void> edit(Tx tx) => _run(() => _repo.updateTransaction(tx));

  /// Menghapus dan mengembalikan transaksinya, supaya UI bisa menawarkan
  /// urungkan lewat [restore]. `null` bila transaksi tidak ada.
  Future<Tx?> delete(String id) => _run(() async {
    final all = await _repo.listTransactions();
    final tx = all.where((t) => t.id == id).firstOrNull;
    if (tx == null) return null;
    await _repo.deleteTransaction(id);
    return tx;
  });

  Future<void> restore(Tx tx) => _run(() => _repo.restoreTransaction(tx));

  Future<T> _run<T>(Future<T> Function() action) async {
    state = const AsyncLoading();
    try {
      final result = await action();
      state = const AsyncData(null);
      return result;
    } catch (error, stackTrace) {
      state = AsyncError(error, stackTrace);
      rethrow;
    }
  }
}
