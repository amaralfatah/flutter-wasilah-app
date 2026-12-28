import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sararia_portfolio/features/screenshot_import/data/gemini_screenshot_reader.dart';

String _geminiBody(Map<String, Object?> answer) => jsonEncode({
  'candidates': [
    {
      'content': {
        'role': 'model',
        'parts': [
          {'text': jsonEncode(answer)},
        ],
      },
    },
  ],
});

void main() {
  test('parses the JSON answer inside a generateContent response', () {
    final reading = GeminiScreenshotReader.parseResponse(
      _geminiBody({
        'found': true,
        'currency': 'usdt',
        'amount': 1250000.5,
        'quantity': 3,
        'quantityUnit': 'lot',
        'averagePrice': null,
        'totalCost': 0,
      }),
    );

    expect(reading.found, isTrue);
    expect(reading.currency, 'USDT');
    expect(reading.amount, 1250000.5);
    expect(reading.quantity, 3);
    expect(reading.quantityUnit, ScreenshotQuantityUnit.lot);
    expect(reading.averagePrice, isNull);
    // Nol dianggap tidak terbaca, bukan angka sungguhan.
    expect(reading.totalCost, isNull);
  });

  test('keeps the AI feedback for the user', () {
    final reading = GeminiScreenshotReader.parseResponse(
      _geminiBody({
        'found': false,
        'feedback':
            '  Ini screenshot penjualan BBCA, bukan pembelian Bitcoin. ',
      }),
    );

    expect(reading.found, isFalse);
    expect(
      reading.feedback,
      'Ini screenshot penjualan BBCA, bukan pembelian Bitcoin.',
    );
    expect(
      GeminiScreenshotReader.parseResponse(
        _geminiBody({'found': true, 'feedback': ''}),
      ).feedback,
      isNull,
    );
  });

  test('asks for feedback in the app language', () {
    String prompt(String languageCode) => GeminiScreenshotReader.buildPrompt(
      purpose: ScreenshotPurpose.sale,
      assetName: 'Bitcoin',
      assetCode: 'BTC',
      languageCode: languageCode,
    );

    expect(prompt('id'), contains('Indonesian'));
    expect(prompt('en'), contains('English'));
    // Stockbit berbahasa Inggris memakai koma sebagai pemisah ribuan.
    expect(prompt('id'), contains('743113'));
  });

  test('throws when the response has no usable answer', () {
    expect(
      () => GeminiScreenshotReader.parseResponse('{"candidates": []}'),
      throwsA(isA<ScreenshotReadException>()),
    );
    expect(
      () => GeminiScreenshotReader.parseResponse('not json'),
      throwsA(isA<ScreenshotReadException>()),
    );
  });

  group('quantityIn', () {
    ScreenshotReading reading(double quantity, ScreenshotQuantityUnit unit) =>
        ScreenshotReading(found: true, quantity: quantity, quantityUnit: unit);

    test('converts shares to lots for IDX stocks', () {
      expect(reading(500, ScreenshotQuantityUnit.share).quantityIn(100), 5);
      expect(reading(5, ScreenshotQuantityUnit.lot).quantityIn(100), 5);
    });

    test('keeps units for other assets and drops lots it cannot convert', () {
      expect(
        reading(0.0123, ScreenshotQuantityUnit.unit).quantityIn(1),
        0.0123,
      );
      expect(reading(2, ScreenshotQuantityUnit.lot).quantityIn(1), isNull);
    });
  });

  test('sends the image, asset, and API key to Gemini', () async {
    late http.Request sent;
    final client = MockClient((request) async {
      sent = request;
      return http.Response(
        _geminiBody({'found': true, 'currency': 'IDR', 'amount': 1000}),
        200,
      );
    });
    final reader = GeminiScreenshotReader(client, apiKey: 'test-key');

    final reading = await reader.read(
      image: Uint8List.fromList([1, 2, 3]),
      mimeType: 'image/png',
      purpose: ScreenshotPurpose.purchase,
      assetName: 'Bank Mandiri',
      assetCode: 'BMRI',
      marketSymbol: 'BMRI.JK',
    );

    expect(reading.amount, 1000);
    expect(sent.headers['x-goog-api-key'], 'test-key');
    expect(sent.url.path, contains('gemini-3.5-flash-lite:generateContent'));
    final body = jsonDecode(sent.body) as Map<String, dynamic>;
    final content = (body['contents'] as List<dynamic>).first as Map;
    final parts = (content['parts'] as List<dynamic>)
        .cast<Map<String, dynamic>>();
    final image = parts.first['inline_data'] as Map<String, dynamic>;
    final prompt = parts.last['text'] as String;
    expect(image['data'], base64Encode([1, 2, 3]));
    expect(prompt, contains('Bank Mandiri'));
    expect(prompt, contains('BUY'));
  });

  Future<ScreenshotReading> readWith(
    Future<http.Response> Function(String model) answer,
  ) =>
      GeminiScreenshotReader(
        MockClient(
          (request) => answer(request.url.pathSegments.last.split(':').first),
        ),
        apiKey: 'test-key',
      ).read(
        image: Uint8List(0),
        mimeType: 'image/jpeg',
        purpose: ScreenshotPurpose.purchase,
        assetName: 'BMRI',
        assetCode: 'BMRI',
      );

  for (final status in [429, 500, 503]) {
    test('tries the next model on HTTP $status', () async {
      final calledModels = <String>[];
      final reading = await readWith((model) async {
        calledModels.add(model);
        return model == 'gemini-3.5-flash-lite'
            ? http.Response('unavailable', status)
            : http.Response(_geminiBody({'found': true, 'amount': 5}), 200);
      });

      expect(reading.amount, 5);
      expect(calledModels, ['gemini-3.5-flash-lite', 'gemini-3.1-flash-lite']);
    });
  }

  testWidgets('tries the next model when one is too slow', (tester) async {
    ScreenshotReading? reading;
    unawaited(
      readWith(
        (model) => model == 'gemini-3.5-flash-lite'
            ? Completer<http.Response>().future
            : Future.value(
                http.Response(_geminiBody({'found': true, 'amount': 5}), 200),
              ),
      ).then((value) => reading = value),
    );

    await tester.pump(const Duration(seconds: 19));
    expect(reading, isNull);
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();
    expect(reading?.amount, 5);
  });

  test('reports busy, not quota, when any model was overloaded', () async {
    await expectLater(
      readWith(
        (model) async => http.Response(
          'unavailable',
          model == 'gemini-3.5-flash-lite' ? 429 : 503,
        ),
      ),
      throwsA(isA<ScreenshotBusyException>()),
    );
  });

  test('stops at the first model when there is no internet', () async {
    var calls = 0;
    await expectLater(
      readWith((_) async {
        calls++;
        throw http.ClientException('no internet');
      }),
      throwsA(
        isA<ScreenshotReadException>().having(
          (error) => error,
          'not busy',
          isNot(isA<ScreenshotBusyException>()),
        ),
      ),
    );
    expect(calls, 1);
  });

  test('reports quota when every model is exhausted', () async {
    final reader = GeminiScreenshotReader(
      MockClient((_) async => http.Response('quota', 429)),
      apiKey: 'test-key',
    );

    expect(
      () => reader.read(
        image: Uint8List(0),
        mimeType: 'image/jpeg',
        purpose: ScreenshotPurpose.holding,
        assetName: 'BTC',
        assetCode: 'BTC',
      ),
      throwsA(isA<ScreenshotQuotaException>()),
    );
  });

  test('reports HTTP errors as ScreenshotReadException', () async {
    final reader = GeminiScreenshotReader(
      MockClient((_) async => http.Response('bad key', 400)),
      apiKey: 'test-key',
    );

    expect(
      () => reader.read(
        image: Uint8List(0),
        mimeType: 'image/jpeg',
        purpose: ScreenshotPurpose.holding,
        assetName: 'BTC',
        assetCode: 'BTC',
      ),
      throwsA(isA<ScreenshotReadException>()),
    );
  });
}
