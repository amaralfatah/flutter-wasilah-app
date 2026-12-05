import 'dart:async';

import 'package:drift/drift.dart';
import 'package:sararia_portfolio/core/database/app_database.dart';
import 'package:sararia_portfolio/core/errors/app_exceptions.dart';
import 'package:sararia_portfolio/features/portfolio/data/market_valuation.dart';
import 'package:sararia_portfolio/features/portfolio/data/repository/transaction_repository.dart';
import 'package:sararia_portfolio/features/portfolio/domain/domain.dart';
import 'package:uuid/uuid.dart';

class DriftTransactionRepository implements TransactionRepository {
  DriftTransactionRepository(this._database);

  final AppDatabase _database;

  static const _uuid = Uuid();

  static const _columns =
      'id, asset_id, type, quantity, price_per_unit, price_currency, '
      'fx_rate_to_idr, fee, amount, occurred_at, note, created_at, '
      'funds_tx_id';

  @override
  Stream<List<Tx>> watchTransactions({String? assetId}) =>
      _watch(() => listTransactions(assetId: assetId));

  @override
  Future<List<Tx>> listTransactions({String? assetId}) async {
    final rows = await _database
        .customSelect(
          '''
      SELECT $_columns FROM transactions
      ${assetId == null ? '' : 'WHERE asset_id = ?'}
      ORDER BY occurred_at DESC, created_at DESC, id DESC
      ''',
          variables: [if (assetId != null) Variable.withString(assetId)],
        )
        .get();
    return rows.map(_mapTx).toList(growable: false);
  }

  @override
  Future<void> addTransaction(Tx tx, {String? cashAssetId}) =>
      _database.writePortfolio(() async {
        final asset = await _requireAsset(tx.assetId);
        final normalized = _normalize(tx, asset);
        final existing = await _assetTxs(tx.assetId);
        if (existing.any((t) => t.id == tx.id)) {
          throw const InvalidTransactionException();
        }
        _ensureValid([...existing, normalized], asset);
        await _insert(normalized);
        if (cashAssetId != null) {
          await _addCashLeg(normalized, cashAssetId);
        }
      });

  @override
  Future<void> restoreTransaction(Tx tx) => addTransaction(tx);

  @override
  Future<void> updateTransaction(Tx tx, {String? cashAssetId}) =>
      _database.writePortfolio(() async {
        final old = await _findTx(tx.id);
        if (old == null) throw const InvalidTransactionException();

        final asset = await _requireAsset(tx.assetId);
        final normalized = _normalize(tx, asset);

        if (old.assetId != tx.assetId) {
          final oldAsset = await _requireAsset(old.assetId);
          final oldTxs = (await _assetTxs(
            old.assetId,
          )).where((t) => t.id != tx.id).toList();
          _ensureValid(oldTxs, oldAsset);
        }

        final others = (await _assetTxs(
          tx.assetId,
        )).where((t) => t.id != tx.id).toList();
        _ensureValid([...others, normalized], asset);

        await _database.customStatement(
          'DELETE FROM transactions WHERE id = ?',
          [
            tx.id,
          ],
        );
        await _insert(normalized);
        await _removeCashLegs(tx.id);
        if (cashAssetId != null) {
          await _addCashLeg(normalized, cashAssetId);
        }
      });

  @override
  Future<void> deleteTransaction(String id) =>
      _database.writePortfolio(() async {
        final old = await _findTx(id);
        if (old == null) return;
        final asset = await _requireAsset(old.assetId);
        final remaining = (await _assetTxs(
          old.assetId,
        )).where((t) => t.id != id).toList();
        _ensureValid(remaining, asset);
        await _database.customStatement(
          'DELETE FROM transactions WHERE id = ?',
          [id],
        );
        await _removeCashLegs(id);
      });

  @override
  Future<void> addManualPrice({
    required String assetId,
    required double price,
    required DateTime recordedAt,
    String currency = 'IDR',
  }) {
    if (!price.isFinite || price < 0) {
      throw const InvalidTransactionException();
    }
    return _database.writePortfolio(
      () => _database.customStatement(
        '''
        INSERT INTO manual_prices (id, asset_id, price, currency, recorded_at)
        VALUES (?, ?, ?, ?, ?)
        ''',
        [
          _uuid.v4(),
          assetId,
          price,
          currency.trim().toUpperCase(),
          _sec(recordedAt),
        ],
      ),
    );
  }

  @override
  Future<List<ManualPrice>> manualPrices(String assetId) async {
    final rows = await _database
        .customSelect(
          '''
      SELECT id, price, currency, recorded_at FROM manual_prices
      WHERE asset_id = ?
      ORDER BY recorded_at DESC, id DESC
      ''',
          variables: [Variable.withString(assetId)],
        )
        .get();
    return rows
        .map(
          (r) => ManualPrice(
            _date(r.read<int>('recorded_at')),
            r.read<double>('price'),
            r.read<String>('currency'),
            id: r.read<String>('id'),
          ),
        )
        .toList(growable: false);
  }

  @override
  Stream<List<ManualPrice>> watchManualPrices(String assetId) =>
      _watch(() => manualPrices(assetId));

  @override
  Future<void> deleteManualPrice(String id) => _database.writePortfolio(
    () => _database.customStatement('DELETE FROM manual_prices WHERE id = ?', [
      id,
    ]),
  );

  // ---------------------------------------------------------------------

  /// Memuat saat dilanggan lalu setiap kali ada tulis. Berlangganan lebih
  /// dulu supaya tulis yang terjadi saat muat awal tidak terlewat.
  Stream<T> _watch<T>(Future<T> Function() load) {
    late final StreamController<T> controller;
    StreamSubscription<void>? sub;
    var chain = Future<void>.value();

    void emit() {
      chain = chain.then((_) async {
        if (controller.isClosed) return;
        try {
          controller.add(await load());
        } on Object catch (error, stackTrace) {
          controller.addError(error, stackTrace);
        }
      });
    }

    controller = StreamController<T>(
      onListen: () {
        sub = _database.portfolioChanges.listen((_) => emit());
        emit();
      },
      onCancel: () async {
        await sub?.cancel();
        await controller.close();
      },
    );
    return controller.stream;
  }

  /// Tarik kas sebesar total beli, atau setor kas sebesar hasil jual, ke
  /// [cashAssetId]. Saldo kas yang kurang ditolak seperti jual berlebih.
  Future<void> _addCashLeg(Tx trade, String cashAssetId) async {
    if (trade.type == TxType.dividend || trade.assetId == cashAssetId) {
      throw const InvalidTransactionException();
    }
    final cash = await _requireAsset(cashAssetId);
    if (!cash.isCash) {
      throw const InvalidTransactionException();
    }
    final isBuy = trade.type == TxType.buy;
    // Rupiah disimpan bulat.
    final idr =
        ((isBuy ? trade.amount + trade.fee : trade.amount - trade.fee) *
                trade.fxRateToIdr)
            .roundToDouble();
    if (idr <= 0) {
      return;
    }
    final leg = Tx(
      id: cashLegIdOf(trade.id),
      assetId: cashAssetId,
      type: isBuy ? TxType.sell : TxType.buy,
      quantity: idr,
      pricePerUnit: 1,
      amount: idr,
      occurredAt: trade.occurredAt,
      createdAt: trade.createdAt,
      fundsTxId: trade.id,
    );
    final existing = (await _assetTxs(
      cashAssetId,
    )).where((t) => t.id != leg.id).toList();
    _ensureValid([...existing, leg], cash);
    await _insert(leg);
  }

  /// Menghapus pasangan kas [tradeId]; ditolak bila saldo kas sesudahnya
  /// jadi kurang (mis. setoran hasil jual yang sudah dipakai).
  Future<void> _removeCashLegs(String tradeId) async {
    final rows = await _database
        .customSelect(
          'SELECT id, asset_id FROM transactions WHERE funds_tx_id = ?',
          variables: [Variable.withString(tradeId)],
        )
        .get();
    for (final row in rows) {
      final legId = row.read<String>('id');
      final cashAssetId = row.read<String>('asset_id');
      final cash = await _requireAsset(cashAssetId);
      final remaining = (await _assetTxs(
        cashAssetId,
      )).where((t) => t.id != legId).toList();
      _ensureValid(remaining, cash);
      await _database.customStatement(
        'DELETE FROM transactions WHERE id = ?',
        [legId],
      );
    }
  }

  Future<({double lotFactor, bool isCash})> _requireAsset(
    String assetId,
  ) async {
    final row = await _database
        .customSelect(
          'SELECT category, market_symbol FROM assets WHERE id = ?',
          variables: [Variable.withString(assetId)],
        )
        .getSingleOrNull();
    if (row == null) throw const InvalidTransactionException();
    return (
      lotFactor: lotToShareFactor(row.readNullable<String>('market_symbol')),
      isCash: row.read<String>('category') == 'cash',
    );
  }

  void _ensureValid(
    List<Tx> txs,
    ({double lotFactor, bool isCash}) asset,
  ) {
    final issues = validateTimeline(
      txs,
      lotFactor: asset.lotFactor,
      isCash: asset.isCash,
    );
    if (issues.isNotEmpty) throw OversoldTransactionException(issues);
  }

  /// Memeriksa input dan menghitung ulang `amount` supaya selalu konsisten.
  Tx _normalize(Tx tx, ({double lotFactor, bool isCash}) asset) {
    bool bad(double v) => !v.isFinite;
    if (bad(tx.quantity) ||
        bad(tx.pricePerUnit) ||
        bad(tx.amount) ||
        bad(tx.fee) ||
        bad(tx.fxRateToIdr) ||
        tx.fee < 0 ||
        tx.fxRateToIdr <= 0 ||
        tx.pricePerUnit < 0) {
      throw const InvalidTransactionException();
    }

    switch (tx.type) {
      case TxType.dividend:
        if (asset.isCash || tx.amount <= 0) {
          throw const InvalidTransactionException();
        }
        return _copy(tx, quantity: 0, pricePerUnit: 0, amount: tx.amount);
      case TxType.buy:
      case TxType.sell:
        if (tx.quantity <= 0) throw const InvalidTransactionException();
        if (asset.isCash) {
          return _copy(
            tx,
            pricePerUnit: 1,
            amount: tx.quantity,
            fee: 0,
            currency: 'IDR',
            fx: 1,
          );
        }
        return _copy(
          tx,
          amount: tx.quantity * asset.lotFactor * tx.pricePerUnit,
        );
    }
  }

  Tx _copy(
    Tx t, {
    double? quantity,
    double? pricePerUnit,
    double? amount,
    double? fee,
    String? currency,
    double? fx,
  }) => Tx(
    id: t.id,
    assetId: t.assetId,
    type: t.type,
    quantity: quantity ?? t.quantity,
    pricePerUnit: pricePerUnit ?? t.pricePerUnit,
    amount: amount ?? t.amount,
    occurredAt: t.occurredAt,
    createdAt: t.createdAt,
    priceCurrency: (currency ?? t.priceCurrency).trim().toUpperCase(),
    fxRateToIdr: fx ?? t.fxRateToIdr,
    fee: fee ?? t.fee,
    note: t.note,
    fundsTxId: t.fundsTxId,
  );

  Future<List<Tx>> _assetTxs(String assetId) async {
    final rows = await _database
        .customSelect(
          'SELECT $_columns FROM transactions WHERE asset_id = ?',
          variables: [Variable.withString(assetId)],
        )
        .get();
    return rows.map(_mapTx).toList();
  }

  Future<Tx?> _findTx(String id) async {
    final row = await _database
        .customSelect(
          'SELECT $_columns FROM transactions WHERE id = ?',
          variables: [Variable.withString(id)],
        )
        .getSingleOrNull();
    return row == null ? null : _mapTx(row);
  }

  Future<void> _insert(Tx t) => _database.customStatement(
    'INSERT INTO transactions ($_columns) '
    'VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
    [
      t.id,
      t.assetId,
      t.type.dbValue,
      t.quantity,
      t.pricePerUnit,
      t.priceCurrency,
      t.fxRateToIdr,
      t.fee,
      t.amount,
      _sec(t.occurredAt),
      t.note,
      _sec(t.createdAt),
      t.fundsTxId,
    ],
  );

  Tx _mapTx(QueryRow r) => Tx(
    id: r.read<String>('id'),
    assetId: r.read<String>('asset_id'),
    type: TxType.fromDb(r.read<String>('type')),
    quantity: r.read<double>('quantity'),
    pricePerUnit: r.read<double>('price_per_unit'),
    priceCurrency: r.read<String>('price_currency'),
    fxRateToIdr: r.read<double>('fx_rate_to_idr'),
    fee: r.read<double>('fee'),
    amount: r.read<double>('amount'),
    occurredAt: _date(r.read<int>('occurred_at')),
    note: r.readNullable<String>('note'),
    createdAt: _date(r.read<int>('created_at')),
    fundsTxId: r.readNullable<String>('funds_tx_id'),
  );
}

int _sec(DateTime v) => v.millisecondsSinceEpoch ~/ 1000;

DateTime _date(int seconds) =>
    DateTime.fromMillisecondsSinceEpoch(seconds * 1000);
