import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_wasilah_app/core/errors/app_exceptions.dart';
import 'package:flutter_wasilah_app/features/market/data/models/market_search_result.dart';
import 'package:flutter_wasilah_app/features/market/data/yahoo_finance_client.dart';
import 'package:flutter_wasilah_app/features/portfolio/data/models/asset.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

const _searchJson = '''
{
  "quotes": [
    {"symbol": "BBCA", "shortname": "JPMorgan BetaBuilders Canada ET", "longname": "JPMorgan BetaBuilders Canada ETF", "quoteType": "MUTUALFUND", "exchDisp": "NYSEArca"},
    {"symbol": "IBKD.SI", "shortname": "i BBCA ID SDR 1to2", "longname": "PT Bank Central Asia Tbk", "quoteType": "EQUITY", "exchDisp": "Singapore"},
    {"symbol": "BBCA.JK", "shortname": "Bank Central Asia Tbk", "longname": "PT Bank Central Asia Tbk", "quoteType": "EQUITY", "exchDisp": "Jakarta"},
    {"symbol": "BTC-USD", "shortname": "Bitcoin USD", "longname": "Bitcoin USD", "quoteType": "CRYPTOCURRENCY", "exchDisp": "CCC"},
    {"symbol": "BTC=F", "shortname": "Bitcoin Futures", "quoteType": "FUTURE"},
    {"shortname": "no symbol", "quoteType": "EQUITY"}
  ]
}
''';

YahooFinanceClient _client(
  http.Response response, {
  void Function(Uri)? onUri,
}) {
  return YahooFinanceClient(
    MockClient((request) async {
      onUri?.call(request.url);
      return response;
    }),
  );
}

void main() {
  group('YahooFinanceClient.search', () {
    test('maps ETFs and indices, and IHSG to ^JKSE', () async {
      late Uri uri;
      final client = _client(
        http.Response('''
{"quotes": [
  {"symbol": "^JKSE", "shortname": "IDX COMPOSITE", "longname": "IDX COMPOSITE", "quoteType": "INDEX", "exchDisp": "Jakarta"},
  {"symbol": "SPY", "longname": "State Street SPDR S&P 500 ETF Trust", "quoteType": "ETF", "exchDisp": "NYSEArca"}
]}
''', 200),
        onUri: (u) => uri = u,
      );

      final results = await client.search('ihsg');

      expect(uri.queryParameters['q'], '^JKSE');
      expect(results.map((r) => (r.code, r.category)), [
        ('JKSE', AssetCategory.indexEtf),
        ('SPY', AssetCategory.indexEtf),
      ]);
    });

    test('keeps stocks, ETFs and crypto only, IDX first', () async {
      late Uri uri;
      final client = _client(
        http.Response(_searchJson, 200),
        onUri: (u) => uri = u,
      );

      final results = await client.search(' bbca ');

      expect(uri.path, '/v1/finance/search');
      expect(uri.queryParameters['q'], 'bbca');
      expect(results, const [
        MarketSearchResult(
          symbol: 'BBCA.JK',
          name: 'Bank Central Asia Tbk',
          code: 'BBCA',
          category: AssetCategory.stock,
          exchange: 'Jakarta',
        ),
        MarketSearchResult(
          symbol: 'IBKD.SI',
          name: 'Bank Central Asia Tbk',
          code: 'IBKD',
          category: AssetCategory.stock,
          exchange: 'Singapore',
        ),
        MarketSearchResult(
          symbol: 'BTC-USD',
          name: 'Bitcoin',
          code: 'BTC',
          category: AssetCategory.crypto,
          exchange: 'CCC',
        ),
      ]);
    });

    test('empty query returns nothing without a request', () async {
      var called = false;
      final client = YahooFinanceClient(
        MockClient((_) async {
          called = true;
          return http.Response('{}', 200);
        }),
      );

      expect(await client.search('   '), isEmpty);
      expect(called, isFalse);
    });

    test('server error or bad body is unavailable', () async {
      expect(
        _client(http.Response('oops', 500)).search('btc'),
        throwsA(isA<MarketDataUnavailableException>()),
      );
      expect(
        _client(http.Response('not json', 200)).search('btc'),
        throwsA(isA<MarketDataUnavailableException>()),
      );
      expect(
        _client(http.Response('{"quotes": null}', 200)).search('btc'),
        throwsA(isA<MarketDataUnavailableException>()),
      );
    });
  });
}
