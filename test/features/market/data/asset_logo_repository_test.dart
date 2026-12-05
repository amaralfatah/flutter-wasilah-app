import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sararia_portfolio/features/market/data/asset_logo_repository.dart';

final _png = List<int>.filled(8, 1);

void main() {
  late Directory temp;
  late List<Uri> requests;

  setUp(() {
    temp = Directory.systemTemp.createTempSync('asset_logo_test');
    requests = [];
  });
  tearDown(() => temp.deleteSync(recursive: true));

  AssetLogoRepository repository(
    http.Response Function(Uri) respond, {
    DateTime Function()? clock,
  }) {
    return AssetLogoRepository(
      MockClient((request) async {
        requests.add(request.url);
        return respond(request.url);
      }),
      directory: () async => temp,
      clock: clock,
    );
  }

  group('fmpLogoName', () {
    test('maps Yahoo symbols to FMP names', () {
      expect(fmpLogoName('bbca.jk'), 'BBCA.JK');
      expect(fmpLogoName('AAPL'), 'AAPL');
      expect(fmpLogoName('BTC-USD'), 'BTCUSD');
      expect(fmpLogoName('^JKSE'), isNull);
      expect(fmpLogoName('USDIDR=X'), isNull);
      expect(fmpLogoName('  '), isNull);
    });
  });

  group('AssetLogoRepository.logoFor', () {
    test('downloads once, then serves the saved file', () async {
      final repo = repository(
        (_) => http.Response.bytes(
          _png,
          200,
          headers: {'content-type': 'image/png'},
        ),
      );

      final first = await repo.logoFor('AAPL');
      final second = await repo.logoFor('AAPL');

      expect(first?.file.readAsBytesSync(), _png);
      expect(first?.round, isFalse);
      expect(second?.file.path, first?.file.path);
      expect(requests, hasLength(1));
      expect(
        requests.single.toString(),
        'https://financialmodelingprep.com/image-stock/AAPL.png',
      );
    });

    test('takes IDX logos from Stockbit as round images', () async {
      final repo = repository(
        (_) => http.Response.bytes(
          _png,
          200,
          headers: {'content-type': 'image/png'},
        ),
      );

      final logo = await repo.logoFor('bbri.jk');

      expect(logo?.round, isTrue);
      expect(
        requests.single.toString(),
        'https://assets.stockbit.com/logos/companies/BBRI.png',
      );
    });

    test('falls back to FMP when Stockbit has no logo', () async {
      final repo = repository(
        (url) => url.host == 'assets.stockbit.com'
            ? http.Response('', 403)
            : http.Response.bytes(
                _png,
                200,
                headers: {'content-type': 'image/png'},
              ),
      );

      final first = await repo.logoFor('ZZZZ.JK');
      final second = await repo.logoFor('ZZZZ.JK');

      expect(first?.round, isFalse);
      expect(second?.file.path, first?.file.path);
      expect(requests.map((url) => url.host), [
        'assets.stockbit.com',
        'financialmodelingprep.com',
      ]);
    });

    test('remembers a missing logo for a week', () async {
      var now = DateTime(2026, 11, 15);
      final repo = repository(
        (_) => http.Response('', 404),
        clock: () => now,
      );

      expect(await repo.logoFor('ZZZZ.JK'), isNull);
      expect(await repo.logoFor('ZZZZ.JK'), isNull);
      // Satu permintaan per sumber.
      expect(requests, hasLength(2));

      now = now.add(AssetLogoRepository.missingRetryAfter * 2);
      expect(await repo.logoFor('ZZZZ.JK'), isNull);
      expect(requests, hasLength(4));
    });

    test('does not remember temporary failures', () async {
      final repo = repository((_) => http.Response('busy', 503));

      expect(await repo.logoFor('BTC-USD'), isNull);
      expect(await repo.logoFor('BTC-USD'), isNull);
      expect(requests, hasLength(2));
    });

    test('rejects non-image responses', () async {
      final repo = repository(
        (_) => http.Response(
          '<html></html>',
          200,
          headers: {'content-type': 'text/html'},
        ),
      );

      expect(await repo.logoFor('AAPL'), isNull);
    });

    test('never throws when storage is unavailable', () async {
      final repo = AssetLogoRepository(
        MockClient((_) async => http.Response('', 200)),
        directory: () async => throw const FileSystemException('no dir'),
      );

      expect(await repo.logoFor('AAPL'), isNull);
    });
  });
}
