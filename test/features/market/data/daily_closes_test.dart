import 'dart:convert';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sararia_portfolio/core/database/app_database.dart';
import 'package:sararia_portfolio/core/errors/app_exceptions.dart';
import 'package:sararia_portfolio/features/market/data/market_repository.dart';
import 'package:sararia_portfolio/features/market/data/yahoo_finance_client.dart';

String _json({
  required List<int> timestamps,
  required List<Object?> closes,
  String currency = 'IDR',
  int gmtoffset = 25200,
}) => jsonEncode({
  'chart': {
    'result': [
      {
        'meta': {'currency': currency, 'gmtoffset': gmtoffset},
        'timestamp': timestamps,
        'indicators': {
          'quote': [
            {'close': closes},
          ],
        },
      },
    ],
    'error': null,
  },
});

void main() {
  group('YahooFinanceClient.fetchDaily', () {
    test('memakai tanggal lokal bursa (gmtoffset +7), bukan UTC', () async {
      // 2026-12-01 02:00 UTC = 09:00 WIB (hari yang sama);
      // 2026-11-30 17:00 UTC = 2026-12-01 00:00 WIB.
      final a = DateTime.utc(2026, 12, 1, 2).millisecondsSinceEpoch ~/ 1000;
      final b = DateTime.utc(2026, 11, 30, 17).millisecondsSinceEpoch ~/ 1000;
      final c = DateTime.utc(2026, 12, 2, 2).millisecondsSinceEpoch ~/ 1000;
      Uri? seen;
      final client = YahooFinanceClient(
        MockClient((request) async {
          seen = request.url;
          return http.Response(
            _json(timestamps: [b, a, c], closes: [100.0, null, 120]),
            200,
          );
        }),
      );

      final result = await client.fetchDaily(
        'BBCA.JK',
        from: DateTime(2026, 11, 30),
        to: DateTime(2026, 12, 3),
      );

      expect(result.currency, 'IDR');
      expect(result.prices.map((p) => p.day), [20261201, 20261202]);
      expect(result.prices.map((p) => p.close), [100.0, 120.0]);
      expect(seen!.queryParameters['interval'], '1d');
      expect(seen!.queryParameters, contains('period1'));
      expect(seen!.queryParameters, contains('period2'));
    });

    test('response tak terduga menjadi MarketDataUnavailableException', () {
      final client = YahooFinanceClient(
        MockClient((_) async => http.Response('[1,2]', 200)),
      );
      expect(
        client.fetchDaily(
          'BBCA.JK',
          from: DateTime(2026, 11),
          to: DateTime(2026, 12),
        ),
        throwsA(isA<MarketDataUnavailableException>()),
      );
    });
  });

  group('MarketRepository.getDailyCloses', () {
    late AppDatabase database;
    late DateTime now;
    late List<({DateTime from, DateTime to})> calls;
    late Object? failure;
    late MarketRepository repository;

    int ts(int y, int m, int d) =>
        DateTime.utc(y, m, d, 2).millisecondsSinceEpoch ~/ 1000;

    setUp(() {
      database = AppDatabase.forTesting(NativeDatabase.memory());
      now = DateTime(2026, 12, 4, 10);
      calls = [];
      failure = null;
      final http = MockClient((request) async {
        final p1 = int.parse(request.url.queryParameters['period1']!);
        final p2 = int.parse(request.url.queryParameters['period2']!);
        final start = DateTime.fromMillisecondsSinceEpoch(
          p1 * 1000,
          isUtc: true,
        ).add(const Duration(days: 1));
        final end = DateTime.fromMillisecondsSinceEpoch(
          p2 * 1000,
          isUtc: true,
        ).subtract(const Duration(days: 2));
        calls.add((from: start, to: end));
        if (failure != null) {
          throw Exception('offline');
        }
        final stamps = <int>[];
        final closes = <Object?>[];
        for (
          var d = start;
          !d.isAfter(end.add(const Duration(days: 1)));
          d = d.add(const Duration(days: 1))
        ) {
          stamps.add(ts(d.year, d.month, d.day));
          closes.add(d.day * 100.0);
        }
        return httpResponse(stamps, closes);
      });
      repository = MarketRepository(
        database,
        YahooFinanceClient(http),
        clock: () => now,
      );
    });

    tearDown(() => database.close());

    Future<List<List<Object?>>> meta() async {
      final rows = await database
          .customSelect('SELECT * FROM price_history_meta')
          .get();
      return [
        for (final r in rows)
          [
            r.read<String>('symbol'),
            r.read<int>('covered_from'),
            r.read<int>('covered_to'),
            r.read<int>('fetched_at'),
          ],
      ];
    }

    test('fetch pertama: simpan sampai kemarin, tanpa hari ini', () async {
      final prices = await repository.getDailyCloses(
        'BBCA.JK',
        from: DateTime(2026, 12),
      );

      expect(prices.map((p) => p.day), [20261201, 20261202, 20261203]);
      expect(prices.first.close, 100);
      expect(calls, hasLength(1));
      final stored = await database
          .customSelect('SELECT COUNT(*) AS n FROM price_history')
          .getSingle();
      expect(stored.read<int>('n'), 3);
      expect(await meta(), [
        [
          'BBCA.JK',
          20261201,
          20261203,
          now.millisecondsSinceEpoch ~/ 1000,
        ],
      ]);
    });

    test('dalam 6 jam: cache hit tanpa jaringan', () async {
      await repository.getDailyCloses('BBCA.JK', from: DateTime(2026, 12));
      calls.clear();
      now = now.add(const Duration(hours: 2));

      final prices = await repository.getDailyCloses(
        'BBCA.JK',
        from: DateTime(2026, 12),
      );

      expect(calls, isEmpty);
      expect(prices, hasLength(3));
    });

    test('setelah 6 jam: ambil ulang 5 hari terakhir saja', () async {
      await repository.getDailyCloses('BBCA.JK', from: DateTime(2026, 11));
      calls.clear();
      now = DateTime(2026, 12, 5, 10);

      final prices = await repository.getDailyCloses(
        'BBCA.JK',
        from: DateTime(2026, 11),
      );

      expect(calls, hasLength(1));
      expect(calls.single.from, DateTime.utc(2026, 11, 28));
      expect(calls.single.to, DateTime.utc(2026, 12, 4));
      expect(prices.last.day, 20261204);
      expect((await meta()).single[2], 20261204);
    });

    test('from lebih lama: hanya celah di depan yang diambil', () async {
      await repository.getDailyCloses('BBCA.JK', from: DateTime(2026, 12));
      calls.clear();
      now = now.add(const Duration(hours: 1));

      final prices = await repository.getDailyCloses(
        'BBCA.JK',
        from: DateTime(2026, 11, 25),
      );

      expect(calls, hasLength(1));
      expect(calls.single.from, DateTime.utc(2026, 11, 25));
      expect(calls.single.to, DateTime.utc(2026, 12));
      expect(prices.first.day, 20261125);
      expect((await meta()).single[1], 20261125);
    });

    test('gagal fetch: kembalikan cache tanpa melempar, meta tetap', () async {
      await repository.getDailyCloses('BBCA.JK', from: DateTime(2026, 12));
      final before = await meta();
      now = now.add(const Duration(hours: 7));
      failure = true;

      final prices = await repository.getDailyCloses(
        'BBCA.JK',
        from: DateTime(2026, 12),
      );

      expect(prices, hasLength(3));
      expect(await meta(), before);
    });

    test('offline tanpa cache: daftar kosong', () async {
      failure = true;
      expect(
        await repository.getDailyCloses('USDIDR=X', from: DateTime(2026, 12)),
        isEmpty,
      );
      expect(await meta(), isEmpty);
    });

    test('simbol forex memakai jalur yang sama', () async {
      final prices = await repository.getDailyCloses(
        'USDIDR=X',
        from: DateTime(2026, 12, 2),
      );
      expect(prices.map((p) => p.day), [20261202, 20261203]);
    });
  });
}

http.Response httpResponse(List<int> stamps, List<Object?> closes) =>
    http.Response(_json(timestamps: stamps, closes: closes), 200);
