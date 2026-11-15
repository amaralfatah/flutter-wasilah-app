import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_wasilah_app/app.dart';
import 'package:flutter_wasilah_app/core/dev/demo_seeder.dart';
import 'package:flutter_wasilah_app/core/storage/preferences_service.dart';
import 'package:flutter_wasilah_app/features/portfolio/providers/portfolio_providers.dart';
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
