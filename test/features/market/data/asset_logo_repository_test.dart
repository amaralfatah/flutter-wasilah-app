import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_wasilah_app/features/market/data/asset_logo_repository.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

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

      final first = await repo.logoFor('BBCA.JK');
      final second = await repo.logoFor('BBCA.JK');

      expect(first?.readAsBytesSync(), _png);
      expect(second?.path, first?.path);
      expect(requests, hasLength(1));
      expect(
        requests.single.toString(),
        'https://financialmodelingprep.com/image-stock/BBCA.JK.png',
      );
    });

    test('remembers a missing logo for a week', () async {
      var now = DateTime(2026, 11, 15);
      final repo = repository(
        (_) => http.Response('', 404),
        clock: () => now,
      );

      expect(await repo.logoFor('ZZZZ.JK'), isNull);
      expect(await repo.logoFor('ZZZZ.JK'), isNull);
      expect(requests, hasLength(1));

      now = now.add(AssetLogoRepository.missingRetryAfter * 2);
      expect(await repo.logoFor('ZZZZ.JK'), isNull);
      expect(requests, hasLength(2));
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
