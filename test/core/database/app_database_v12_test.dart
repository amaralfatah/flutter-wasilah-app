import 'dart:io';

import 'package:drift/drift.dart' show Variable;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sararia_portfolio/core/database/app_database.dart';
import 'package:sqlite3/sqlite3.dart' as sqlite3;

import '../../helpers/legacy_holdings.dart';

void main() {
  late Directory tempDirectory;
  late File databaseFile;

  setUp(() async {
    tempDirectory = await Directory.systemTemp.createTemp('wasilah_v12_test_');
    databaseFile = File('${tempDirectory.path}/wasilah.sqlite');
  });

  tearDown(() async {
    await tempDirectory.delete(recursive: true);
  });

  AppDatabase open() {
    final database = AppDatabase.forTesting(
      NativeDatabase.createInBackground(databaseFile),
    );
    addTearDown(database.close);
    return database;
  }

  Future<void> buildVersionEleven() async {
    final fresh = open();
    await fresh.customSelect('SELECT 1').get();
    await fresh.close();
    final raw = sqlite3.sqlite3.open(databaseFile.path);
    try {
      raw.execute('''
      $legacyHoldingsTableSql
        DROP TABLE transactions;
        DROP TABLE manual_prices;
        DROP TABLE price_history;
        DROP TABLE price_history_meta;

        INSERT INTO assets (id, name, code, category, market_symbol) VALUES
          ('cash', 'Tunai', 'IDR', 'cash', NULL),
          ('bbca', 'BBCA', 'BBCA', 'stock', 'BBCA.JK'),
          ('btc', 'Bitcoin', 'BTC', 'crypto', 'BTC-USD'),
          ('fund', 'Reksa', 'RD', 'mutualFund', NULL),
          ('depo', 'Deposito', 'DEP', 'other', NULL),
          ('gold', 'Emas', 'XAU', 'preciousMetal', NULL);

        INSERT INTO holdings (asset_id, current_value, total_cost, quantity,
          avg_buy_price, price_currency, last_updated_at) VALUES
          ('cash', 5000000, NULL, NULL, NULL, NULL, 1700000500),
          ('bbca', 10000000, 9000000, 10, 9000, 'IDR', 1700000600),
          ('btc', 32000000, 30000000, 0.5, 60000, 'USD', 1700000700),
          ('fund', 2000000, 1500000, 100, NULL, NULL, 1700000800),
          ('depo', 7000000, NULL, NULL, NULL, NULL, 1700000900),
          ('gold', 4000000, NULL, 4, NULL, NULL, 1700001000);

        INSERT INTO asset_snapshots (id, asset_id, total_value, recorded_at,
          note, total_cost, fx_currency, fx_rate) VALUES
          ('bbca-1', 'bbca', 9500000, 1690000000, NULL, 9000000, NULL, NULL),
          ('bbca-2', 'bbca', 10000000, 1695000000, NULL, 9000000, NULL, NULL),
          ('btc-1', 'btc', 31000000, 1699000000, NULL, 30000000, 'USD', 16000);

        PRAGMA user_version = 11;
      ''');
    } finally {
      raw.dispose();
    }
  }

  Future<Map<String, dynamic>> txRow(AppDatabase db, String assetId) async {
    final row = await db
        .customSelect(
          "SELECT * FROM transactions WHERE id = 'open_$assetId'",
        )
        .getSingle();
    return row.data;
  }

  group('schema v12 and v13', () {
    test('fresh install has the new tables and empty transactions', () async {
      final database = open();
      final tables = await database
          .customSelect(
            "SELECT name FROM sqlite_master WHERE type = 'table'",
          )
          .get();
      final names = tables.map((r) => r.read<String>('name')).toSet();
      expect(
        names,
        containsAll([
          'transactions',
          'manual_prices',
          'price_history',
          'price_history_meta',
        ]),
      );
      final version = await database
          .customSelect('PRAGMA user_version')
          .getSingle();
      expect(version.read<int>('user_version'), appDatabaseSchemaVersion);
      expect(names, isNot(contains('holdings')));
      final count = await database
          .customSelect('SELECT COUNT(*) AS c FROM transactions')
          .getSingle();
      expect(count.read<int>('c'), 0);
    });

    test('migrates every holding shape from v11', () async {
      await buildVersionEleven();
      final database = open();

      final cash = await txRow(database, 'cash');
      expect(cash['type'], 'buy');
      expect(cash['quantity'], 5000000);
      expect(cash['price_per_unit'], 1);
      expect(cash['price_currency'], 'IDR');
      expect(cash['fx_rate_to_idr'], 1);
      expect(cash['amount'], 5000000);
      expect(cash['occurred_at'], 1700000500);
      expect(cash['note'], 'Saldo awal');

      // Saham .JK: 10 lot x 100 lembar, tanggal = snapshot paling awal.
      final stock = await txRow(database, 'bbca');
      expect(stock['quantity'], 10);
      expect(stock['price_per_unit'], 9000);
      expect(stock['price_currency'], 'IDR');
      expect(stock['fx_rate_to_idr'], 1);
      expect(stock['amount'], 9000000);
      expect(stock['occurred_at'], 1690000000);

      // Kripto USD: kurs diturunkan dari modal (30jt / (0.5 * 60000)).
      final crypto = await txRow(database, 'btc');
      expect(crypto['quantity'], 0.5);
      expect(crypto['price_per_unit'], 60000);
      expect(crypto['price_currency'], 'USD');
      expect(crypto['fx_rate_to_idr'], closeTo(1000, 1e-6));
      expect(crypto['amount'], 30000);
      expect(crypto['occurred_at'], 1699000000);

      // Reksa dana: qty tanpa avg -> harga = modal / qty.
      final fund = await txRow(database, 'fund');
      expect(fund['quantity'], 100);
      expect(fund['price_per_unit'], 15000);
      expect(fund['price_currency'], 'IDR');
      expect(fund['fx_rate_to_idr'], 1);
      expect(fund['amount'], 1500000);

      // Emas: qty tanpa avg dan tanpa modal -> harga = nilai / qty.
      final gold = await txRow(database, 'gold');
      expect(gold['quantity'], 4);
      expect(gold['price_per_unit'], 1000000);

      // Hanya nilai: qty 1, harga = nilai.
      final depo = await txRow(database, 'depo');
      expect(depo['quantity'], 1);
      expect(depo['price_per_unit'], 7000000);
      expect(depo['amount'], 7000000);
      expect(depo['occurred_at'], 1700000900);

      final created = (await txRow(database, 'cash'))['created_at'] as int;
      expect(created, greaterThan(1700000000));
      expect(created, lessThan(10000000000), reason: 'detik, bukan ms');

      final prices = await database
          .customSelect(
            'SELECT asset_id, price, currency, recorded_at '
            'FROM manual_prices ORDER BY asset_id',
          )
          .get();
      final byAsset = {
        for (final r in prices)
          r.read<String>('asset_id'): (
            r.read<double>('price'),
            r.read<String>('currency'),
            r.read<int>('recorded_at'),
          ),
      };
      expect(byAsset.keys, unorderedEquals(['depo', 'fund', 'gold']));
      expect(byAsset['depo'], (7000000.0, 'IDR', 1700000900));
      expect(byAsset['fund'], (20000.0, 'IDR', 1700000800));
      expect(byAsset['gold'], (1000000.0, 'IDR', 1700001000));

      // v13: `holdings` sudah disalin ke transaksi lalu dihapus.
      expect(await _tableExists(database, 'holdings'), isFalse);
      expect(await _count(database, 'asset_snapshots'), 3);
      expect(await _count(database, 'transactions'), 6);
    });

    test('running the v12 copy again changes nothing', () async {
      await buildVersionEleven();
      var database = open();
      await database.customSelect('SELECT 1').get();
      await database.close();

      // Seolah-olah database v11 yang sama dibuka lagi: holdings kembali ada.
      final raw = sqlite3.sqlite3.open(databaseFile.path);
      try {
        raw.execute('''
        $legacyHoldingsTableSql
          INSERT INTO holdings (asset_id, current_value, total_cost, quantity,
            avg_buy_price, price_currency, last_updated_at) VALUES
            ('bbca', 10000000, 9000000, 10, 9000, 'IDR', 1700000600);
          PRAGMA user_version = 11;
        ''');
      } finally {
        raw.dispose();
      }
      database = open();
      expect(await _count(database, 'transactions'), 6);
      expect(await _count(database, 'manual_prices'), 3);
      expect(await _tableExists(database, 'holdings'), isFalse);
    });

    test(
      'upgrading v12 to v13 drops holdings and keeps transactions',
      () async {
        await buildVersionEleven();
        var database = open();
        await database.customSelect('SELECT 1').get();
        await database.close();

        final raw = sqlite3.sqlite3.open(databaseFile.path);
        try {
          raw.execute('''
          $legacyHoldingsTableSql
          INSERT INTO holdings (asset_id, current_value, last_updated_at)
          VALUES ('cash', 1, 1);
          PRAGMA user_version = 12;
        ''');
        } finally {
          raw.dispose();
        }
        database = open();

        expect(await _tableExists(database, 'holdings'), isFalse);
        expect(await _count(database, 'transactions'), 6);
        final version = await database
            .customSelect('PRAGMA user_version')
            .getSingle();
        expect(version.read<int>('user_version'), appDatabaseSchemaVersion);
      },
    );

    test('check constraints reject invalid transactions', () async {
      final database = open();
      await database.customStatement(
        'INSERT INTO assets (id, name, code, category) '
        "VALUES ('a', 'A', 'A', 'other')",
      );
      Future<void> insert(String type, num qty, {num fx = 1}) =>
          database.customStatement(
            'INSERT INTO transactions (id, asset_id, type, quantity, '
            'price_per_unit, fx_rate_to_idr, amount, occurred_at, created_at) '
            "VALUES ('t$type$qty$fx', 'a', '$type', $qty, 1, $fx, 1, 1, 1)",
          );

      await insert('buy', 1);
      await expectLater(insert('transfer', 1), throwsA(anything));
      await expectLater(insert('buy', -1), throwsA(anything));
      await expectLater(insert('buy', 1, fx: 0), throwsA(anything));
      await expectLater(
        database.customStatement(
          'INSERT INTO manual_prices (id, asset_id, price, recorded_at) '
          "VALUES ('m', 'a', -1, 1)",
        ),
        throwsA(anything),
      );
    });

    test('a v11 backup restored into the app is upgraded on open', () async {
      await buildVersionEleven();
      final backup = File('${tempDirectory.path}/restored.sqlite')
        ..writeAsBytesSync(databaseFile.readAsBytesSync());
      final database = AppDatabase.forTesting(
        NativeDatabase.createInBackground(backup),
      );
      addTearDown(database.close);

      expect(await _count(database, 'transactions'), 6);
      expect(minSupportedSchemaVersion, lessThanOrEqualTo(11));
      expect(appDatabaseSchemaVersion, 14);
    });
  });
}

Future<int> _count(AppDatabase database, String table) async {
  final row = await database
      .customSelect('SELECT COUNT(*) AS c FROM $table')
      .getSingle();
  return row.read<int>('c');
}

Future<bool> _tableExists(AppDatabase database, String table) async {
  final rows = await database
      .customSelect(
        'SELECT name FROM sqlite_master WHERE type = ? AND name = ?',
        variables: [Variable.withString('table'), Variable.withString(table)],
      )
      .get();
  return rows.isNotEmpty;
}
