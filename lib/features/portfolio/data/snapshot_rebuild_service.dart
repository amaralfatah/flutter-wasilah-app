import 'package:drift/drift.dart';
import 'package:sararia_portfolio/core/database/app_database.dart';
import 'package:sararia_portfolio/core/errors/app_exceptions.dart';
import 'package:sararia_portfolio/features/market/data/market_repository.dart';
import 'package:sararia_portfolio/features/portfolio/data/market_valuation.dart';
import 'package:sararia_portfolio/features/portfolio/data/models/asset.dart';
import 'package:sararia_portfolio/features/portfolio/data/repository/drift_asset_repository.dart';
import 'package:sararia_portfolio/features/portfolio/domain/domain.dart';

/// Satu aset yang transaksinya masih "Saldo awal" hasil migrasi, beserta
/// rencana penggantinya dari catatan bulanan.
class RebuildCandidate {
  const RebuildCandidate({
    required this.asset,
    required this.opening,
    required this.snapshotCount,
    required this.plan,
  });

  final Asset asset;
  final Tx opening;
  final int snapshotCount;
  final RebuildPlan plan;
}

/// Id transaksi "Saldo awal" yang dibuat migrasi v12 (`open_<aset>`).
String openingTxIdOf(String assetId) => 'open_$assetId';

const _openingNote = 'Saldo awal';

/// Membangun ulang riwayat transaksi dari catatan bulanan lama
/// (`asset_snapshots`) untuk aset yang masih memakai "Saldo awal".
class SnapshotRebuildService {
  SnapshotRebuildService(this._database, this._market);

  final AppDatabase _database;
  final MarketRepository _market;

  static const Set<AssetCategory> _marketCategories = {
    AssetCategory.stock,
    AssetCategory.crypto,
    AssetCategory.indexEtf,
  };

  Future<List<RebuildCandidate>> candidates() async {
    final rows = await _database
        .customSelect(
          '''
      SELECT a.id, a.name, a.code, a.category, a.market_symbol,
             t.quantity, t.price_per_unit, t.price_currency, t.fx_rate_to_idr,
             t.fee, t.amount, t.occurred_at, t.created_at,
             (SELECT m.price FROM manual_prices m WHERE m.id = 'open_' || a.id)
               AS opening_manual_price
      FROM assets a
      JOIN transactions t ON t.id = 'open_' || a.id
      WHERE t.note = ? AND t.type = 'buy'
      ORDER BY a.name
      ''',
          variables: [Variable.withString(_openingNote)],
        )
        .get();

    final result = <RebuildCandidate>[];
    for (final row in rows) {
      final asset = mapAssetRow(row);
      final opening = Tx(
        id: openingTxIdOf(asset.id),
        assetId: asset.id,
        type: TxType.buy,
        quantity: row.read<double>('quantity'),
        pricePerUnit: row.read<double>('price_per_unit'),
        priceCurrency: row.read<String>('price_currency'),
        fxRateToIdr: row.read<double>('fx_rate_to_idr'),
        fee: row.read<double>('fee'),
        amount: row.read<double>('amount'),
        occurredAt: _date(row.read<int>('occurred_at')),
        createdAt: _date(row.read<int>('created_at')),
        note: _openingNote,
      );
      final snapshots = await _snapshots(asset.id);
      if (snapshots.isEmpty) {
        continue;
      }
      final symbol = asset.marketSymbol?.trim();
      final kind = asset.category == AssetCategory.cash
          ? RebuildKind.cash
          : (symbol != null &&
                symbol.isNotEmpty &&
                _marketCategories.contains(asset.category))
          ? RebuildKind.market
          : RebuildKind.manual;
      final lot = lotToShareFactor(symbol);
      final manualPrice = row.readNullable<double>('opening_manual_price');

      var closes = const <DayPrice>[];
      var fxCloses = const <DayPrice>[];
      if (kind == RebuildKind.market) {
        final from = snapshots
            .map((s) => s.at)
            .reduce((a, b) => a.isBefore(b) ? a : b)
            .subtract(const Duration(days: 10));
        closes = await _market.getDailyCloses(symbol!, from: from);
        if (opening.priceCurrency != 'IDR') {
          fxCloses = await _market.getDailyCloses(
            fxSymbolOf(opening.priceCurrency),
            from: from,
          );
        }
      }

      final plan = rebuildFromSnapshots(
        opening: opening,
        kind: kind,
        snapshots: snapshots,
        lotFactor: lot,
        finalValueIdr: manualPrice == null
            ? null
            : manualPrice * opening.quantity * lot,
        closeAt: (d) => closeOn(closes, d),
        fxAt: (d) => closeOn(fxCloses, d),
      );
      if (plan.isOk && plan.txs.isEmpty) {
        continue;
      }
      result.add(
        RebuildCandidate(
          asset: asset,
          opening: opening,
          snapshotCount: snapshots.length,
          plan: plan,
        ),
      );
    }
    return result;
  }

  /// Mengganti "Saldo awal" tiap kandidat dengan rencananya, dalam satu
  /// transaksi database. Ditolak seluruhnya bila ada linimasa yang jadi
  /// tidak sah (mis. jual sesudahnya melebihi jumlah).
  Future<void> apply(List<RebuildCandidate> candidates) =>
      _database.writePortfolio(() async {
        for (final c in candidates) {
          final plan = c.plan;
          if (!plan.isOk) {
            continue;
          }
          final openingId = c.opening.id;
          final stillThere = await _database
              .customSelect(
                'SELECT 1 FROM transactions WHERE id = ? AND note = ?',
                variables: [
                  Variable.withString(openingId),
                  Variable.withString(_openingNote),
                ],
              )
              .getSingleOrNull();
          if (stillThere == null) {
            continue;
          }
          await _database.customStatement(
            'DELETE FROM transactions WHERE id = ?',
            [openingId],
          );
          for (final tx in plan.txs) {
            await _insertTx(tx);
          }
          if (plan.manualPrices.isNotEmpty) {
            await _database.customStatement(
              'DELETE FROM manual_prices WHERE id = ?',
              [openingId],
            );
            for (final (i, p) in plan.manualPrices.indexed) {
              await _database.customStatement(
                '''
                INSERT INTO manual_prices
                  (id, asset_id, price, currency, recorded_at)
                VALUES (?, ?, ?, ?, ?)
                ''',
                [
                  '${openingId}_price_$i',
                  c.asset.id,
                  p.price,
                  p.currency,
                  _sec(p.recordedAt),
                ],
              );
            }
          }
          var isCash = c.asset.category == AssetCategory.cash;
          if (plan.becomesFund) {
            await _database.customStatement(
              'UPDATE assets SET category = ? WHERE id = ?',
              [AssetCategory.mutualFund.name, c.asset.id],
            );
            isCash = false;
          }
          final issues = validateTimeline(
            await _assetTxs(c.asset.id),
            lotFactor: lotToShareFactor(c.asset.marketSymbol),
            isCash: isCash,
          );
          if (issues.isNotEmpty) {
            throw OversoldTransactionException(issues);
          }
        }
      });

  Future<List<SnapshotPoint>> _snapshots(String assetId) async {
    final rows = await _database
        .customSelect(
          '''
      SELECT total_value, total_cost, recorded_at, fx_rate
      FROM asset_snapshots WHERE asset_id = ?
      ORDER BY recorded_at
      ''',
          variables: [Variable.withString(assetId)],
        )
        .get();
    return [
      for (final r in rows)
        SnapshotPoint(
          at: r.read<DateTime>('recorded_at'),
          valueIdr: r.read<double>('total_value'),
          costIdr: r.readNullable<double>('total_cost'),
          fxRate: r.readNullable<double>('fx_rate'),
        ),
    ];
  }

  static const _columns =
      'id, asset_id, type, quantity, price_per_unit, price_currency, '
      'fx_rate_to_idr, fee, amount, occurred_at, note, created_at';

  Future<List<Tx>> _assetTxs(String assetId) async {
    final rows = await _database
        .customSelect(
          'SELECT $_columns FROM transactions WHERE asset_id = ?',
          variables: [Variable.withString(assetId)],
        )
        .get();
    return [
      for (final r in rows)
        Tx(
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
          createdAt: _date(r.read<int>('created_at')),
        ),
    ];
  }

  Future<void> _insertTx(Tx t) => _database.customStatement(
    'INSERT INTO transactions ($_columns) '
    'VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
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
    ],
  );
}

int _sec(DateTime v) => v.millisecondsSinceEpoch ~/ 1000;

DateTime _date(int seconds) =>
    DateTime.fromMillisecondsSinceEpoch(seconds * 1000);
