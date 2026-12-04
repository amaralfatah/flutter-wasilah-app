import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sararia_portfolio/app.dart';
import 'package:sararia_portfolio/core/dev/demo_seeder.dart';
import 'package:sararia_portfolio/core/storage/preferences_service.dart';
import 'package:sararia_portfolio/features/portfolio/providers/portfolio_providers.dart';
import 'package:sararia_portfolio/features/portfolio/providers/transaction_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> bootstrap() async {
  WidgetsFlutterBinding.ensureInitialized();

  final sharedPreferences = await SharedPreferences.getInstance();
  final container = ProviderContainer(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(sharedPreferences),
    ],
  );

  if (kDebugMode && seedDemoData) {
    final seeded = await seedDemoPortfolio(
      assets: container.read(assetRepositoryProvider),
      transactions: container.read(transactionRepositoryProvider),
      portfolio: container.read(portfolioRepositoryProvider),
    );
    debugPrint(
      seeded
          ? 'SEED_DEMO: data contoh ditulis.'
          : 'SEED_DEMO: database sudah berisi aset, data contoh dilewati.',
    );
  }

  runApp(
    UncontrolledProviderScope(
      container: container,
      child: const App(),
    ),
  );
}
