import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sararia_portfolio/features/portfolio/data/models/asset.dart';
import 'package:sararia_portfolio/features/portfolio/presentation/widgets/manual_price_sheet.dart';
import 'package:sararia_portfolio/features/portfolio/providers/transaction_controller.dart';
import 'package:sararia_portfolio/l10n/app_localizations.dart';

import '../../../helpers/memory_transaction_repository.dart';

const _gold = Asset(
  id: 'gold',
  name: 'Emas Antam',
  code: 'ANTAM',
  category: AssetCategory.preciousMetal,
);

void main() {
  testWidgets('saves the typed price as a manual price', (tester) async {
    tester.view
      ..physicalSize = const Size(800, 2000)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final repository = MemoryTransactionRepository(assets: [_gold]);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          transactionRepositoryProvider.overrideWithValue(repository),
        ],
        child: MaterialApp(
          locale: const Locale('id'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => showManualPriceSheet(context, asset: _gold),
                child: const Text('buka'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('buka'));
    await tester.pumpAndSettle();
    expect(find.text('Perbarui harga'), findsOneWidget);

    // Kosong ditolak dengan pesan biasa.
    await tester.tap(find.text('Simpan'));
    await tester.pump();
    expect(find.text('Isi harganya dulu.'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField), '1.350.000');
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();

    final saved = repository.manual['gold']!.single;
    expect(saved.price, 1350000);
    expect(saved.currency, 'IDR');
    expect(find.text('Perbarui harga'), findsNothing);
  });
}
