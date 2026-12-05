import 'dart:async';

import 'package:sararia_portfolio/features/portfolio/data/repository/transaction_repository.dart';
import 'package:sararia_portfolio/features/portfolio/domain/domain.dart';

/// Repository transaksi in-memory untuk tes layar dan provider yang hanya
/// membaca. Penulisan sengaja tidak didukung.
class FakeTransactionRepository implements TransactionRepository {
  FakeTransactionRepository({
    List<Tx> transactions = const [],
    Map<String, List<ManualPrice>> manualPrices = const {},
  }) : _transactions = [...transactions],
       _manual = manualPrices;

  final List<Tx> _transactions;
  final Map<String, List<ManualPrice>> _manual;

  @override
  Future<List<Tx>> listTransactions({String? assetId}) async => [
    for (final tx in _transactions)
      if (assetId == null || tx.assetId == assetId) tx,
  ];

  @override
  Stream<List<Tx>> watchTransactions({String? assetId}) =>
      Stream.fromFuture(listTransactions(assetId: assetId));

  @override
  Future<List<ManualPrice>> manualPrices(String assetId) async =>
      _manual[assetId] ?? const [];

  @override
  Stream<List<ManualPrice>> watchManualPrices(String assetId) =>
      Stream.fromFuture(manualPrices(assetId));

  @override
  Future<void> addTransaction(Tx tx, {String? cashAssetId}) =>
      throw UnimplementedError();

  @override
  Future<void> updateTransaction(Tx tx, {String? cashAssetId}) =>
      throw UnimplementedError();

  @override
  Future<void> deleteTransaction(String id) => throw UnimplementedError();

  @override
  Future<void> restoreTransaction(Tx tx) => throw UnimplementedError();

  @override
  Future<void> addManualPrice({
    required String assetId,
    required double price,
    required DateTime recordedAt,
    String currency = 'IDR',
  }) => throw UnimplementedError();

  @override
  Future<void> deleteManualPrice(String id) => throw UnimplementedError();
}
