import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sararia_portfolio/core/database/app_database.dart';
import 'package:sararia_portfolio/core/errors/app_exceptions.dart';
import 'package:sararia_portfolio/features/portfolio/data/models/asset.dart';
import 'package:sararia_portfolio/features/portfolio/data/repository/drift_asset_repository.dart';
import 'package:sararia_portfolio/features/portfolio/data/repository/drift_transaction_repository.dart';
import 'package:sararia_portfolio/features/portfolio/domain/domain.dart';

void main() {
  group('DriftAssetRepository', () {
    late AppDatabase database;
    late DriftAssetRepository repository;

    setUp(() {
      database = AppDatabase.forTesting(NativeDatabase.memory());
      repository = DriftAssetRepository(database);
    });

    tearDown(() => database.close());

    test(
      'reads an unknown category (e.g. from a newer app backup) as other',
      () async {
        await database.customStatement(
          'INSERT INTO assets (id, name, code, category) '
          "VALUES ('sbn', 'SBN', 'ORI', 'bond')",
        );

        final asset = await repository.getAssetById('sbn');
        expect(asset!.category, AssetCategory.other);
        expect(await repository.getAssets(), hasLength(1));
      },
    );

    test('creates, edits, and deletes a master asset', () async {
      await repository.createAsset(_gold);

      var asset = await repository.getAssetById('gold');
      expect(asset, _gold);

      await repository.updateAsset(
        asset!.copyWith(name: 'Logam Mulia', code: 'LM'),
      );
      asset = await repository.getAssetById('gold');
      expect(asset!.name, 'Logam Mulia');
      expect(asset.code, 'LM');
      expect(asset.category, AssetCategory.preciousMetal);

      await repository.deleteAsset('gold');
      expect(await repository.getAssetById('gold'), isNull);
      expect(await repository.getAssets(), isEmpty);
    });

    test(
      'normalizes and persists marketSymbol, and clears it back to null',
      () async {
        await repository.createAsset(
          const Asset(
            id: 'bmri',
            name: 'Bank Mandiri',
            code: 'BMRI',
            category: AssetCategory.stock,
            // Lowercase and padded with whitespace on purpose: the
            // repository must normalize it to trimmed, uppercase.
            marketSymbol: '  bmri.jk  ',
          ),
        );

        var asset = await repository.getAssetById('bmri');
        expect(asset?.marketSymbol, 'BMRI.JK');

        await repository.updateAsset(asset!.copyWith(marketSymbol: ''));

        asset = await repository.getAssetById('bmri');
        expect(asset?.marketSymbol, isNull);
      },
    );

    test('refuses to delete an asset that has transactions', () async {
      await repository.createAsset(_gold);
      final transactions = DriftTransactionRepository(database);
      await transactions.addTransaction(
        Tx(
          id: 'b1',
          assetId: 'gold',
          type: TxType.buy,
          quantity: 1,
          pricePerUnit: 12000000,
          amount: 12000000,
          occurredAt: DateTime(2026, 7, 16),
          createdAt: DateTime(2026, 7, 16),
        ),
      );

      await expectLater(
        repository.deleteAsset('gold'),
        throwsA(isA<AssetHasHoldingException>()),
      );
      expect(await repository.getAssetById('gold'), isNotNull);

      await transactions.deleteTransaction('b1');
      await repository.deleteAsset('gold');
      expect(await repository.getAssetById('gold'), isNull);
    });
  });
}

const _gold = Asset(
  id: 'gold',
  name: 'Emas',
  code: 'XAU',
  category: AssetCategory.preciousMetal,
);
