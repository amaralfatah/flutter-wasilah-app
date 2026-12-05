import 'dart:async';

import 'package:sararia_portfolio/core/errors/app_exceptions.dart';
import 'package:sararia_portfolio/features/portfolio/data/market_valuation.dart';
import 'package:sararia_portfolio/features/portfolio/data/models/asset.dart';
import 'package:sararia_portfolio/features/portfolio/data/repository/transaction_repository.dart';
import 'package:sararia_portfolio/features/portfolio/domain/domain.dart';

/// Repository transaksi in-memory yang menulis dan memvalidasi seperti yang
/// asli (jual berlebih ditolak), tanpa database. Untuk tes layar.
class MemoryTransactionRepository implements TransactionRepository {
  MemoryTransactionRepository({
    required List<Asset> assets,
    List<Tx> transactions = const [],
  }) : _assets = {for (final a in assets) a.id: a},
       txs = [...transactions];

  final Map<String, Asset> _assets;
  final List<Tx> txs;
  final Map<String, List<ManualPrice>> manual = {};
  final _changes = StreamController<void>.broadcast(sync: true);

  List<Tx> _sorted([String? assetId]) =>
      [
        for (final tx in txs)
          if (assetId == null || tx.assetId == assetId) tx,
      ]..sort(
        (a, b) => compareTx(b, a),
      );

  void _validate(String assetId, List<Tx> timeline) {
    final asset = _assets[assetId];
    if (asset == null) {
      throw const InvalidTransactionException();
    }
    final issues = validateTimeline(
      timeline,
      lotFactor: lotToShareFactor(asset.marketSymbol),
      isCash: asset.category == AssetCategory.cash,
    );
    if (issues.isNotEmpty) {
      throw OversoldTransactionException(issues);
    }
  }

  List<Tx> _of(String assetId) => [
    for (final tx in txs)
      if (tx.assetId == assetId) tx,
  ];

  /// Akun kas yang dikirim pada tulis terakhir ("Bayar dari kas").
  String? lastCashAssetId;

  @override
  Future<void> addTransaction(Tx tx, {String? cashAssetId}) async {
    lastCashAssetId = cashAssetId;
    if (tx.type != TxType.dividend && tx.quantity <= 0) {
      throw const InvalidTransactionException();
    }
    _validate(tx.assetId, [..._of(tx.assetId), tx]);
    txs.add(tx);
    _changes.add(null);
  }

  @override
  Future<void> updateTransaction(Tx tx, {String? cashAssetId}) async {
    lastCashAssetId = cashAssetId;
    final others = _of(tx.assetId).where((t) => t.id != tx.id).toList();
    _validate(tx.assetId, [...others, tx]);
    txs
      ..removeWhere((t) => t.id == tx.id)
      ..add(tx);
    _changes.add(null);
  }

  @override
  Future<void> deleteTransaction(String id) async {
    final tx = txs.where((t) => t.id == id).firstOrNull;
    if (tx == null) {
      return;
    }
    _validate(tx.assetId, _of(tx.assetId).where((t) => t.id != id).toList());
    txs.removeWhere((t) => t.id == id);
    _changes.add(null);
  }

  @override
  Future<void> restoreTransaction(Tx tx) => addTransaction(tx);

  @override
  Future<List<Tx>> listTransactions({String? assetId}) async =>
      _sorted(assetId);

  @override
  Stream<List<Tx>> watchTransactions({String? assetId}) async* {
    yield _sorted(assetId);
    await for (final _ in _changes.stream) {
      yield _sorted(assetId);
    }
  }

  @override
  Future<void> addManualPrice({
    required String assetId,
    required double price,
    required DateTime recordedAt,
    String currency = 'IDR',
  }) async {
    (manual[assetId] ??= []).insert(
      0,
      ManualPrice(recordedAt, price, currency),
    );
    _changes.add(null);
  }

  @override
  Future<List<ManualPrice>> manualPrices(String assetId) async =>
      manual[assetId] ?? const [];

  @override
  Stream<List<ManualPrice>> watchManualPrices(String assetId) async* {
    yield await manualPrices(assetId);
    await for (final _ in _changes.stream) {
      yield await manualPrices(assetId);
    }
  }

  @override
  Future<void> deleteManualPrice(String id) async {}
}
