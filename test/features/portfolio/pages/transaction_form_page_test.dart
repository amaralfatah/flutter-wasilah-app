import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:sararia_portfolio/core/router/route_names.dart';
import 'package:sararia_portfolio/core/storage/preferences_service.dart';
import 'package:sararia_portfolio/features/market/data/models/market_quote.dart';
import 'package:sararia_portfolio/features/market/providers/market_providers.dart';
import 'package:sararia_portfolio/features/portfolio/data/models/asset.dart';
import 'package:sararia_portfolio/features/portfolio/data/models/holding.dart';
import 'package:sararia_portfolio/features/portfolio/data/models/portfolio_position.dart';
import 'package:sararia_portfolio/features/portfolio/domain/domain.dart';
import 'package:sararia_portfolio/features/portfolio/presentation/pages/transaction_form_page.dart';
import 'package:sararia_portfolio/features/portfolio/providers/portfolio_providers.dart';
import 'package:sararia_portfolio/features/portfolio/providers/sold_position_providers.dart';
import 'package:sararia_portfolio/features/portfolio/providers/transaction_controller.dart';
import 'package:sararia_portfolio/l10n/app_localizations.dart';

import 'package:shared_preferences/shared_preferences.dart';

import '../../../helpers/memory_transaction_repository.dart';

const _btc = Asset(
  id: 'btc',
  name: 'Bitcoin',
  code: 'BTC',
  category: AssetCategory.crypto,
);
const _bbca = Asset(
  id: 'bbca',
  name: 'Bank Central Asia',
  code: 'BBCA',
  category: AssetCategory.stock,
  marketSymbol: 'BBCA.JK',
);
const _aapl = Asset(
  id: 'aapl',
  name: 'Apple',
  code: 'AAPL',
  category: AssetCategory.stock,
  marketSymbol: 'AAPL',
);
const _cash = Asset(
  id: 'kas',
  name: 'Kas',
  code: 'KAS',
  category: AssetCategory.cash,
);
const List<Asset> _assets = [_btc, _bbca, _aapl, _cash];

Tx _buy(
  String id, {
  String assetId = 'btc',
  double quantity = 2,
  double price = 150000,
  String? note,
}) => Tx(
  id: id,
  assetId: assetId,
  type: TxType.buy,
  quantity: quantity,
  pricePerUnit: price,
  amount: quantity * price,
  occurredAt: DateTime(2026, 5),
  createdAt: DateTime(2026, 5),
  note: note,
);

PortfolioPosition _position(Asset asset, double quantity, double cost) =>
    PortfolioPosition(
      asset: asset,
      holding: Holding(
        assetId: asset.id,
        currentValue: cost,
        lastUpdatedAt: DateTime(2026, 5),
        totalCost: cost,
        quantity: quantity,
      ),
      allocationPercentage: 100,
    );

MarketQuote _quote(String symbol, String currency, double price) => MarketQuote(
  symbol: symbol,
  currency: currency,
  price: price,
  marketTime: DateTime(2026, 6),
  fetchedAt: DateTime(2026, 6),
);

Future<(GoRouter, MemoryTransactionRepository)> _pump(
  WidgetTester tester, {
  List<Tx> transactions = const [],
  Map<String, PortfolioPosition> positions = const {},
}) async {
  tester.view
    ..physicalSize = const Size(800, 3000)
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  final repository = MemoryTransactionRepository(
    assets: _assets,
    transactions: transactions,
  );
  final router = GoRouter(
    routes: [
      GoRoute(
        path: '/',
        builder: (context, state) => const Scaffold(body: Text('beranda')),
      ),
      GoRoute(
        path: RouteNames.transactionNew,
        builder: (context, state) => TransactionFormPage(
          assetId: state.uri.queryParameters['assetId'],
          initialType: TxType.values
              .asNameMap()[state.uri.queryParameters['type']],
        ),
      ),
      GoRoute(
        path: RouteNames.transactionEdit,
        builder: (context, state) =>
            TransactionFormPage(txId: state.pathParameters['txId']),
      ),
    ],
  );
  addTearDown(router.dispose);

  SharedPreferences.setMockInitialValues({});
  final preferences = await SharedPreferences.getInstance();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(preferences),
        transactionRepositoryProvider.overrideWithValue(repository),
        assetListProvider.overrideWith((ref) async => _assets),
        portfolioChangesProvider.overrideWith(
          (ref) => const Stream<int>.empty(),
        ),
        holdingDetailProvider.overrideWith(
          (ref, id) async => positions[id],
        ),
        marketQuoteProvider.overrideWith(
          (ref, symbol) => Stream.value((
            quote: switch (symbol) {
              'BBCA.JK' => _quote(symbol, 'IDR', 9250),
              _ => _quote(symbol, 'USD', 200),
            },
            oneDaySeries: null,
            isStale: false,
          )),
        ),
        fxRateToIdrProvider.overrideWith(
          (ref, currency) => Stream.value(16000),
        ),
      ],
      child: MaterialApp.router(
        locale: const Locale('id'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        routerConfig: router,
      ),
    ),
  );
  await tester.pumpAndSettle();
  return (router, repository);
}

Future<void> _open(
  WidgetTester tester,
  GoRouter router,
  String location,
) async {
  unawaited(router.push(location));
  await tester.pumpAndSettle();
}

Finder _field(int index) => find.byType(TextFormField).at(index);

void main() {
  testWidgets('adds a buy and returns to the previous page', (tester) async {
    final (router, repository) = await _pump(tester);
    await _open(
      tester,
      router,
      RouteNames.transactionNewPath(assetId: 'btc', type: 'buy'),
    );

    expect(find.text('Tambah transaksi'), findsOneWidget);
    await tester.enterText(_field(0), '2');
    await tester.enterText(_field(1), '150000');
    await tester.pump();
    expect(find.text('Total dibayar'), findsOneWidget);
    expect(find.text('Rp300.000'), findsOneWidget);

    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();

    expect(find.text('beranda'), findsOneWidget);
    final saved = repository.txs.single;
    expect(saved.type, TxType.buy);
    expect(saved.assetId, 'btc');
    expect(saved.quantity, 2);
    expect(saved.pricePerUnit, 150000);
    expect(saved.amount, 300000);
  });

  testWidgets('total paid mode derives the price per share', (tester) async {
    final (router, repository) = await _pump(tester);
    await _open(
      tester,
      router,
      RouteNames.transactionNewPath(assetId: 'bbca', type: 'buy'),
    );
    await tester.enterText(_field(0), '2');
    await tester.tap(find.text('Isi total yang dibayar'));
    await tester.pump();
    await tester.enterText(_field(1), '1850000');
    await tester.pump();
    expect(find.text('Rp9.250'), findsOneWidget);

    await tester.ensureVisible(find.text('Simpan'));
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();

    final saved = repository.txs.single;
    expect(saved.quantity, 2);
    expect(saved.pricePerUnit, 9250);
    expect(saved.amount, 1850000);
  });

  testWidgets('pay from cash sends the cash account', (tester) async {
    final (router, repository) = await _pump(tester);
    await _open(
      tester,
      router,
      RouteNames.transactionNewPath(assetId: 'btc', type: 'buy'),
    );
    await tester.enterText(_field(0), '2');
    await tester.enterText(_field(1), '150000');
    await tester.pump();

    await tester.ensureVisible(find.text('Bayar dari kas'));
    await tester.pump();
    await tester.tap(find.text('Bayar dari kas'));
    await tester.pump();
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();

    expect(repository.txs.single.assetId, 'btc');
    expect(repository.lastCashAssetId, 'kas');
  });

  testWidgets('selling more than held shows a plain message', (tester) async {
    final (router, repository) = await _pump(
      tester,
      transactions: [_buy('b1', quantity: 1)],
      positions: {'btc': _position(_btc, 1, 150000)},
    );
    await _open(
      tester,
      router,
      RouteNames.transactionNewPath(assetId: 'btc', type: 'sell'),
    );

    expect(find.text('Anda punya 1'), findsOneWidget);
    await tester.enterText(_field(0), '5');
    await tester.enterText(_field(1), '100');
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();

    expect(
      find.text(
        'Jumlah yang dijual melebihi yang Anda punya pada tanggal itu '
        '(tersedia 1).',
      ),
      findsOneWidget,
    );
    expect(repository.txs, hasLength(1));
  });

  testWidgets('Jual semua fills the held quantity', (tester) async {
    final (router, _) = await _pump(
      tester,
      transactions: [_buy('b1', quantity: 3)],
      positions: {'btc': _position(_btc, 3, 450000)},
    );
    await _open(
      tester,
      router,
      RouteNames.transactionNewPath(assetId: 'btc', type: 'sell'),
    );

    await tester.tap(find.text('Jual semua'));
    await tester.pump();

    expect(
      tester.widget<TextFormField>(_field(0)).controller!.text,
      '3',
    );
  });

  testWidgets('mata uang dipilih dari sheet dan memunculkan kurs', (
    tester,
  ) async {
    final (router, _) = await _pump(tester);
    await _open(
      tester,
      router,
      RouteNames.transactionNewPath(assetId: 'btc', type: 'buy'),
    );
    expect(find.text('Kurs ke rupiah'), findsNothing);

    await tester.tap(find.text('IDR'));
    await tester.pumpAndSettle();
    expect(find.text('Mata uang'), findsOneWidget);
    await tester.tap(find.text('USD'));
    await tester.pumpAndSettle();

    expect(find.text('Mata uang'), findsNothing);
    expect(find.text('USD'), findsOneWidget);
    expect(find.text('Kurs ke rupiah'), findsOneWidget);
  });

  testWidgets('edit mode is prefilled and can delete', (tester) async {
    final (router, repository) = await _pump(
      tester,
      transactions: [_buy('b1', note: 'dari Tokocrypto')],
    );
    await _open(tester, router, RouteNames.transactionEditPath('b1'));

    expect(find.text('Ubah transaksi'), findsOneWidget);
    expect(tester.widget<TextFormField>(_field(0)).controller!.text, '2');
    expect(tester.widget<TextFormField>(_field(1)).controller!.text, '150.000');
    expect(find.text('dari Tokocrypto'), findsOneWidget);

    await tester.tap(find.text('Hapus transaksi'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Hapus'));
    await tester.pumpAndSettle();

    expect(repository.txs, isEmpty);
    expect(find.text('beranda'), findsOneWidget);
    expect(find.text('Transaksi dihapus'), findsOneWidget);
  });

  testWidgets('edit mode saves changes under the same id', (tester) async {
    final (router, repository) = await _pump(
      tester,
      transactions: [_buy('b1')],
    );
    await _open(tester, router, RouteNames.transactionEditPath('b1'));

    await tester.enterText(_field(0), '3');
    await tester.tap(find.text('Simpan perubahan'));
    await tester.pumpAndSettle();

    expect(repository.txs.single.id, 'b1');
    expect(repository.txs.single.quantity, 3);
    expect(repository.txs.single.amount, 450000);
  });

  testWidgets('cash shows Setor and Tarik but no Dividen', (tester) async {
    final (router, _) = await _pump(tester);
    await _open(
      tester,
      router,
      RouteNames.transactionNewPath(assetId: 'kas'),
    );

    expect(find.text('Setor'), findsOneWidget);
    expect(find.text('Tarik'), findsOneWidget);
    expect(find.text('Dividen'), findsNothing);
    expect(find.text('Beli'), findsNothing);
  });

  testWidgets('a regular asset shows Beli, Jual and Dividen', (tester) async {
    final (router, _) = await _pump(tester);
    await _open(tester, router, RouteNames.transactionNewPath(assetId: 'btc'));

    expect(find.text('Beli'), findsOneWidget);
    expect(find.text('Jual'), findsOneWidget);
    expect(find.text('Dividen'), findsOneWidget);

    await tester.tap(find.text('Dividen'));
    await tester.pump();
    expect(find.text('Jumlah dividen'), findsOneWidget);
    expect(find.text('Jumlah'), findsNothing);
  });

  testWidgets('IDX shares show the lot suffix and a prefilled price', (
    tester,
  ) async {
    final (router, _) = await _pump(tester);
    await _open(
      tester,
      router,
      RouteNames.transactionNewPath(assetId: 'bbca', type: 'buy'),
    );

    expect(find.text('lot'), findsOneWidget);
    expect(find.text('Harga per lembar'), findsOneWidget);
    expect(tester.widget<TextFormField>(_field(1)).controller!.text, '9.250');
    expect(find.text('Kurs ke rupiah'), findsNothing);
  });

  testWidgets('a foreign currency price shows a prefilled exchange rate', (
    tester,
  ) async {
    final (router, _) = await _pump(tester);
    await _open(
      tester,
      router,
      RouteNames.transactionNewPath(assetId: 'aapl', type: 'buy'),
    );

    expect(find.text('Kurs ke rupiah'), findsOneWidget);
    expect(tester.widget<TextFormField>(_field(1)).controller!.text, '200');
    expect(tester.widget<TextFormField>(_field(2)).controller!.text, '16.000');
  });

  testWidgets('without an asset the form asks for one first', (tester) async {
    final (router, repository) = await _pump(tester);
    await _open(tester, router, RouteNames.transactionNewPath());

    expect(find.text('Jumlah'), findsNothing);
    await tester.tap(find.byType(InputDecorator).first);
    await tester.pumpAndSettle();
    expect(find.text('Buat aset baru'), findsOneWidget);
    await tester.tap(find.text('BTC · Bitcoin'));
    await tester.pumpAndSettle();

    expect(find.text('Jumlah'), findsOneWidget);
    expect(repository.txs, isEmpty);
  });
}
