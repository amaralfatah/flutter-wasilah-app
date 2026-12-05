import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sararia_portfolio/core/database/app_database.dart';
import 'package:sararia_portfolio/features/portfolio/data/repository/drift_transaction_repository.dart';
import 'package:sararia_portfolio/features/portfolio/data/repository/transaction_repository.dart';
import 'package:sararia_portfolio/features/portfolio/domain/domain.dart';
import 'package:sararia_portfolio/features/portfolio/providers/portfolio_providers.dart';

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

/// Satu transaksi menurut id; `null` bila tidak ada.
final FutureProviderFamily<Tx?, String> transactionDetailProvider =
    FutureProvider.family<Tx?, String>((ref, txId) async {
      ref.watch(portfolioChangesProvider);
      final all = await ref
          .watch(transactionRepositoryProvider)
          .listTransactions();
      return all.where((tx) => tx.id == txId).firstOrNull;
    });

/// Pasangan kas satu transaksi ("Bayar dari kas"); `null` bila tidak ada.
final FutureProviderFamily<Tx?, String> cashLegProvider =
    FutureProvider.family<Tx?, String>((ref, txId) async {
      ref.watch(portfolioChangesProvider);
      final all = await ref
          .watch(transactionRepositoryProvider)
          .listTransactions();
      return all.where((tx) => tx.fundsTxId == txId).firstOrNull;
    });

/// Harga manual terbaru satu aset; `null` bila belum pernah dicatat.
final StreamProviderFamily<ManualPrice?, String> latestManualPriceProvider =
    StreamProvider.family<ManualPrice?, String>((ref, assetId) {
      return ref
          .watch(transactionRepositoryProvider)
          .watchManualPrices(assetId)
          .map((prices) => prices.firstOrNull);
    });

final transactionControllerProvider =
    AsyncNotifierProvider<TransactionController, void>(
      TransactionController.new,
    );

class TransactionController extends AsyncNotifier<void> {
  @override
  FutureOr<void> build() {}

  TransactionRepository get _repo => ref.read(transactionRepositoryProvider);

  /// [cashAssetId]: lihat [TransactionRepository.addTransaction].
  Future<void> add(Tx tx, {String? cashAssetId}) =>
      _run(() => _repo.addTransaction(tx, cashAssetId: cashAssetId));

  Future<void> edit(Tx tx, {String? cashAssetId}) =>
      _run(() => _repo.updateTransaction(tx, cashAssetId: cashAssetId));

  /// Menghapus dan mengembalikan transaksinya beserta pasangan kasnya,
  /// supaya UI bisa menawarkan urungkan lewat [restore]. `null` bila
  /// transaksi tidak ada.
  Future<List<Tx>?> delete(String id) => _run(() async {
    final all = await _repo.listTransactions();
    final tx = all.where((t) => t.id == id).firstOrNull;
    if (tx == null) return null;
    final legs = all.where((t) => t.fundsTxId == id);
    await _repo.deleteTransaction(id);
    return [tx, ...legs];
  });

  /// Transaksi asal dimasukkan lebih dulu, lalu pasangan kasnya.
  Future<void> restore(List<Tx> txs) => _run(() async {
    for (final tx in txs) {
      await _repo.restoreTransaction(tx);
    }
  });

  Future<void> addManualPrice({
    required String assetId,
    required double price,
    required DateTime recordedAt,
    String currency = 'IDR',
  }) => _run(
    () => _repo.addManualPrice(
      assetId: assetId,
      price: price,
      recordedAt: recordedAt,
      currency: currency,
    ),
  );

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
