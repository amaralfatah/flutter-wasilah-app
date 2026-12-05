import 'package:drift/drift.dart';
import 'package:sararia_portfolio/core/database/app_database.dart';
import 'package:sararia_portfolio/features/market/data/yahoo_finance_client.dart';
import 'package:sararia_portfolio/features/portfolio/data/market_valuation.dart';
import 'package:sararia_portfolio/features/portfolio/data/models/allocation_target.dart';
import 'package:sararia_portfolio/features/portfolio/data/models/asset.dart';
import 'package:sararia_portfolio/features/portfolio/data/models/asset_snapshot.dart';
import 'package:sararia_portfolio/features/portfolio/data/models/holding.dart';
import 'package:sararia_portfolio/features/portfolio/data/models/portfolio_position.dart';
import 'package:sararia_portfolio/features/portfolio/data/models/portfolio_snapshot.dart';
import 'package:sararia_portfolio/features/portfolio/data/models/portfolio_summary.dart';
import 'package:sararia_portfolio/features/portfolio/data/repository/drift_asset_repository.dart';
import 'package:sararia_portfolio/features/portfolio/data/repository/portfolio_repository.dart';
import 'package:sararia_portfolio/features/portfolio/domain/domain.dart';

class DriftPortfolioRepository implements PortfolioRepository {
  DriftPortfolioRepository(this._database);

  final AppDatabase _database;

  @override
  Future<List<AllocationTarget>> getAllocationTargets() async {
    final rows = await _database.customSelect('''
      SELECT id, category, target_percentage
      FROM allocation_targets
      ORDER BY category ASC
      ''').get();

    // Target berkategori tak dikenal dilewati, bukan dijadikan `other`, agar
    // tidak bertumpuk dengan target `other` yang sudah ada.
    final categories = AssetCategory.values.asNameMap();
    return [
      for (final row in rows)
        if (categories[row.read<String>('category')] case final category?)
          AllocationTarget(
            id: row.read<String>('id'),
            category: category,
            targetPercentage: row.read<double>('target_percentage'),
          ),
    ]..sort(
      (left, right) => left.category.index.compareTo(right.category.index),
    );
  }

  /// Posisi dihitung dari transaksi (replay) setiap kali dibaca. Aset masuk
  /// portofolio bila punya transaksi dan jumlahnya lebih dari nol; yang sudah
  /// terjual habis keluar dari daftar, transaksinya tetap tersimpan.
  ///
  /// Nilai: kas = saldo; aset lain = jumlah x faktor lot x harga. Harga
  /// diambil dari yang lebih baru antara harga manual terbaru dan harga
  /// beli/jual terakhir. Harga pasar menimpanya kemudian lewat `applyMarketPrices`.
  @override
  Future<List<PortfolioPosition>> getPositions() async {
    final assetRows = await _database.customSelect('''
      SELECT id, name, code, category, market_symbol
      FROM assets
      ''').get();
    final txsByAsset = await _transactionsByAsset();
    final manualByAsset = await _latestManualPrices();
    final quoteCurrencies = await _quoteCurrencies();

    final entries = <({Asset asset, Holding holding})>[];
    for (final row in assetRows) {
      final asset = mapAssetRow(row);
      final txs = txsByAsset[asset.id];
      if (txs == null || txs.isEmpty) {
        continue;
      }
      final holding = _deriveHolding(
        asset,
        txs,
        manualByAsset[asset.id],
        quoteCurrency: quoteCurrencies[asset.marketSymbol],
      );
      if (holding != null) {
        entries.add((asset: asset, holding: holding));
      }
    }
    entries.sort((left, right) {
      final byValue = right.holding.currentValue.compareTo(
        left.holding.currentValue,
      );
      return byValue != 0
          ? byValue
          : left.asset.name.compareTo(right.asset.name);
    });

    final total = entries.fold<double>(
      0,
      (sum, entry) => sum + entry.holding.currentValue,
    );
    return entries
        .map(
          (entry) => PortfolioPosition(
            asset: entry.asset,
            holding: entry.holding,
            allocationPercentage: total == 0
                ? 0
                : entry.holding.currentValue / total * 100,
          ),
        )
        .toList(growable: false);
  }

  @override
  Future<PortfolioPosition?> getPositionByAssetId(String assetId) async {
    final positions = await getPositions();
    return positions.where((position) => position.id == assetId).firstOrNull;
  }

  Future<Map<String, List<Tx>>> _transactionsByAsset() async {
    final rows = await _database.customSelect('''
      SELECT id, asset_id, type, quantity, price_per_unit, price_currency,
        fx_rate_to_idr, fee, amount, occurred_at, note, created_at
      FROM transactions
      ''').get();
    final result = <String, List<Tx>>{};
    for (final row in rows) {
      final tx = Tx(
        id: row.read<String>('id'),
        assetId: row.read<String>('asset_id'),
        type: TxType.fromDb(row.read<String>('type')),
        quantity: row.read<double>('quantity'),
        pricePerUnit: row.read<double>('price_per_unit'),
        priceCurrency: row.read<String>('price_currency'),
        fxRateToIdr: row.read<double>('fx_rate_to_idr'),
        fee: row.read<double>('fee'),
        amount: row.read<double>('amount'),
        occurredAt: row.read<DateTime>('occurred_at'),
        note: row.readNullable<String>('note'),
        createdAt: row.read<DateTime>('created_at'),
      );
      (result[tx.assetId] ??= []).add(tx);
    }
    return result;
  }

  Future<Map<String, ManualPrice>> _latestManualPrices() async {
    final rows = await _database.customSelect('''
      SELECT id, asset_id, price, currency, recorded_at
      FROM manual_prices
      ORDER BY recorded_at DESC, id DESC
      ''').get();
    final result = <String, ManualPrice>{};
    for (final row in rows) {
      result.putIfAbsent(
        row.read<String>('asset_id'),
        () => ManualPrice(
          row.read<DateTime>('recorded_at'),
          row.read<double>('price'),
          row.read<String>('currency'),
          id: row.read<String>('id'),
        ),
      );
    }
    return result;
  }

  /// Mata uang quote pasar yang tersimpan, per simbol (BTC-USD = USD).
  Future<Map<String, String>> _quoteCurrencies() async {
    final rows = await _database
        .customSelect('SELECT symbol, currency FROM market_quotes')
        .get();
    return {
      for (final row in rows)
        row.read<String>('symbol'): majorCurrencyUnitOf(
          row.read<String>('currency'),
        ).currency.trim().toUpperCase(),
    };
  }

  Holding? _deriveHolding(
    Asset asset,
    List<Tx> txs,
    ManualPrice? manual, {
    String? quoteCurrency,
  }) {
    final isCash = asset.category == AssetCategory.cash;
    final lot = lotToShareFactor(asset.marketSymbol);
    // Harga rata-rata mengikuti mata uang harga pasar (BTC tetap USD walau
    // ada pembelian dalam rupiah); tanpa quote, mengikuti harga manual.
    final position = replay(
      txs,
      lotFactor: lot,
      isCash: isCash,
      preferredCurrency: quoteCurrency ?? manual?.currency,
    );
    if (position.quantity <= 0) {
      return null;
    }

    var lastChange = txs
        .map((tx) => tx.occurredAt)
        .reduce((a, b) => a.isAfter(b) ? a : b);
    if (manual != null && manual.recordedAt.isAfter(lastChange)) {
      lastChange = manual.recordedAt;
    }

    final String priceCurrency;
    final double value;
    if (isCash) {
      priceCurrency = 'IDR';
      value = position.quantity;
    } else {
      final trades = txs.where((tx) => tx.type != TxType.dividend).toList()
        ..sort(compareTx);
      priceCurrency = position.priceCurrency;
      final units = position.quantity * lot;
      // Yang paling baru menang: harga manual hanya dipakai bila dicatat
      // sesudah (atau pada saat) beli/jual terakhir.
      final lastTradeAt = trades.lastOrNull?.occurredAt;
      if (manual != null &&
          (lastTradeAt == null || !manual.recordedAt.isBefore(lastTradeAt))) {
        final manualCurrency = manual.currency.trim().toUpperCase();
        final fx = manualCurrency == 'IDR' ? 1 : (position.lastFxRate ?? 1);
        value = units * manual.price * fx;
      } else {
        value =
            units * (position.lastTxPrice ?? 0) * (position.lastFxRate ?? 1);
      }
    }

    return Holding(
      assetId: asset.id,
      currentValue: value,
      lastUpdatedAt: lastChange,
      totalCost: position.costBasisIdr,
      quantity: position.quantity,
      avgBuyPrice: isCash ? null : position.avgPrice,
      priceCurrency: priceCurrency,
      realizedPnl: position.realizedIdr,
      dividends: position.dividendsIdr,
      totalBought: position.totalBoughtIdr,
    );
  }

  @override
  Future<List<AssetSnapshot>> getAssetHistory(String assetId) async {
    final rows = await _database
        .customSelect(
          '''
      SELECT rowid AS row_id, id, asset_id, total_value, recorded_at, note,
        total_cost, fx_currency, fx_rate
      FROM asset_snapshots
      WHERE asset_id = ?
      ORDER BY recorded_at DESC, row_id DESC
      ''',
          variables: [Variable.withString(assetId)],
        )
        .get();

    return rows.map(_mapSnapshot).toList(growable: false);
  }

  @override
  Future<List<PortfolioSnapshot>> getPortfolioHistory() async {
    final rows = await _database.customSelect('''
      SELECT rowid AS row_id, id, total_value, recorded_at, note, total_cost
      FROM portfolio_snapshots
      ORDER BY recorded_at DESC, row_id DESC
      ''').get();

    return rows
        .map(
          (row) => PortfolioSnapshot(
            id: row.read<String>('id'),
            totalValue: row.read<double>('total_value'),
            recordedAt: row.read<DateTime>('recorded_at'),
            note: row.readNullable<String>('note'),
            totalCost: row.readNullable<double>('total_cost'),
          ),
        )
        .toList(growable: false);
  }

  @override
  Future<void> recordMonthlySnapshot({
    required double totalValue,
    required double? totalCost,
    DateTime? now,
  }) async {
    final at = now ?? DateTime.now();
    final id = _buildSnapshotId(_portfolioSnapshotPrefix, at);
    // Nominal rupiah disimpan bulat.
    final value = totalValue.roundToDouble();
    final cost = totalCost?.roundToDouble();

    final existing = await _database
        .customSelect(
          'SELECT total_value, total_cost FROM portfolio_snapshots '
          'WHERE id = ?',
          variables: [Variable.withString(id)],
        )
        .getSingleOrNull();
    if (existing != null &&
        existing.read<double>('total_value') == value &&
        existing.readNullable<double>('total_cost') == cost) {
      // Tidak ada yang berubah: jangan menulis, supaya tidak memicu
      // perhitungan ulang yang menulis lagi.
      return;
    }

    await _database.writePortfolio(
      () => _database.customStatement(
        '''
        INSERT INTO portfolio_snapshots (id, total_value, total_cost, recorded_at)
        VALUES (?, ?, ?, ?)
        ON CONFLICT (id) DO UPDATE SET
          total_value = excluded.total_value,
          total_cost = excluded.total_cost,
          recorded_at = excluded.recorded_at
        ''',
        [id, value, cost, _dateToSql(at)],
      ),
    );
  }

  @override
  Future<PortfolioSummary> getPortfolioSummary() async {
    return PortfolioSummary.fromPositions(
      await getPositions(),
      await getAllocationTargets(),
      monthlyChangePercentage: _calculateMonthlyChange(
        await getPortfolioHistory(),
      ),
    );
  }

  @override
  Future<void> saveAllocationTarget(AllocationTarget target) async {
    await _database.writePortfolio(() async {
      // Sisa bug lama (kategori target bisa diubah saat edit): baris kategori
      // lain yang memakai id ini dipindah ke id kategorinya sendiri, bukan
      // dihapus seperti `DELETE ... WHERE id = ?` dulu.
      await _database.customStatement(
        "UPDATE allocation_targets SET id = 'target-' || category "
        'WHERE id = ? AND category <> ?',
        [target.id, target.category.name],
      );
      // Satu target per kategori (indeks UNIQUE): target kategori yang sudah
      // ada diganti di tempat.
      await _database.customStatement(
        '''
        INSERT INTO allocation_targets (id, category, target_percentage)
        VALUES (?, ?, ?)
        ON CONFLICT (category) DO UPDATE SET
          id = excluded.id,
          target_percentage = excluded.target_percentage
        ''',
        [target.id, target.category.name, target.targetPercentage],
      );
    });
  }

  @override
  Future<void> deleteAllocationTarget(String targetId) async {
    await _database.writePortfolio(
      () => _database.customStatement(
        'DELETE FROM allocation_targets WHERE id = ?',
        [targetId],
      ),
    );
  }

  @override
  Stream<void> get changes => _database.portfolioChanges;

  double _calculateMonthlyChange(List<PortfolioSnapshot> history) {
    if (history.length < 2) {
      return 0;
    }

    final latest = history.first.totalValue;
    final previous = history[1].totalValue;
    if (previous == 0) {
      return 0;
    }

    return ((latest - previous) / previous) * 100;
  }

  AssetSnapshot _mapSnapshot(QueryRow row) {
    return AssetSnapshot(
      id: row.read<String>('id'),
      assetId: row.read<String>('asset_id'),
      totalValue: row.read<double>('total_value'),
      recordedAt: row.read<DateTime>('recorded_at'),
      note: row.readNullable<String>('note'),
      totalCost: row.readNullable<double>('total_cost'),
      fxCurrency: row.readNullable<String>('fx_currency'),
      fxRate: row.readNullable<double>('fx_rate'),
    );
  }
}

String _buildSnapshotId(String prefix, DateTime recordedAt) {
  final month = recordedAt.month.toString().padLeft(2, '0');
  return '$prefix-${recordedAt.year}-$month';
}

int _dateToSql(DateTime value) => value.millisecondsSinceEpoch ~/ 1000;

/// Prefix id snapshot portofolio; sama dengan id sentinel lama supaya baris
/// hasil migrasi v8 tetap ter-dedup per bulan.
const _portfolioSnapshotPrefix = 'portfolio';
