import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sararia_portfolio/core/errors/app_exceptions.dart';
import 'package:sararia_portfolio/core/utils/validators.dart';
import 'package:sararia_portfolio/features/portfolio/data/models/asset.dart';
import 'package:sararia_portfolio/features/portfolio/providers/asset_management_controller.dart';
import 'package:sararia_portfolio/features/portfolio/providers/portfolio_providers.dart';

import '../../../helpers/mock_portfolio_repository.dart';

void main() {
  late MockPortfolioRepository repository;
  late ProviderContainer container;

  setUp(() {
    repository = MockPortfolioRepository(simulatedDelay: Duration.zero);
    container = ProviderContainer(
      overrides: [
        portfolioRepositoryProvider.overrideWithValue(repository),
        assetRepositoryProvider.overrideWithValue(repository),
      ],
    );
  });

  tearDown(() => container.dispose());

  group('AssetManagementController', () {
    AssetManagementController controller() =>
        container.read(assetManagementControllerProvider.notifier);

    test('creates an asset with trimmed name and upper-case code', () async {
      final id = await controller().createAsset(
        name: '  Emas Antam ',
        code: ' lm ',
        category: AssetCategory.preciousMetal,
      );

      final asset = await repository.getAssetById(id);
      expect(id, startsWith('lm-'));
      expect(asset!.name, 'Emas Antam');
      expect(asset.code, 'LM');
    });

    test('requires a name and a code', () {
      expect(
        () => controller().createAsset(
          name: ' ',
          code: 'X',
          category: AssetCategory.other,
        ),
        throwsA(
          isA<ValidationException>().having(
            (error) => error.failure,
            'failure',
            ValidationFailure.assetNameRequired,
          ),
        ),
      );
      expect(
        () => controller().createAsset(
          name: 'X',
          code: ' ',
          category: AssetCategory.other,
        ),
        throwsA(
          isA<ValidationException>().having(
            (error) => error.failure,
            'failure',
            ValidationFailure.assetCodeRequired,
          ),
        ),
      );
    });

    test('refuses to delete an asset still in the portfolio', () async {
      await expectLater(
        controller().deleteAsset('btc'),
        throwsA(isA<AssetHasHoldingException>()),
      );
      expect(
        container.read(assetManagementControllerProvider),
        isA<AsyncError<void>>(),
      );
    });
  });
}
