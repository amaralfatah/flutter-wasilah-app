import 'package:drift/drift.dart';
import 'package:sararia_portfolio/core/database/app_database.dart';
import 'package:sararia_portfolio/core/errors/app_exceptions.dart';
import 'package:sararia_portfolio/features/market/data/fx_spike_filter.dart';
import 'package:sararia_portfolio/features/market/data/models/chart_range.dart';
import 'package:sararia_portfolio/features/market/data/models/market_quote.dart';
import 'package:sararia_portfolio/features/market/data/models/price_series.dart';
import 'package:sararia_portfolio/features/market/data/yahoo_finance_client.dart';
import 'package:sararia_portfolio/features/portfolio/domain/domain.dart'
    show DayPrice;

/// Hasil [MarketRepository.getQuote]. `oneDaySeries` adalah seri chart 1D
/// dari request yang sama, dan `null` bila `quote` datang dari cache
/// (`isStale` true) sehingga tidak ada seri baru untuk dipakai.
typedef QuoteResult = ({
  MarketQuote quote,
  PriceSeries? oneDaySeries,
  bool isStale,
});

class MarketRepository {
  MarketRepository(
    this._database,
    this._client, {
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final AppDatabase _database;
  final YahooFinanceClient _client;
  final DateTime Function() _clock;

  /// Jeda minimum antar refetch ekor (hari-hari terakhir) per simbol.
  static const _tailRefetchInterval = Duration(hours: 6);

  /// Banyak hari terakhir yang diambil ulang (koreksi telat, pergantian
  /// hari ini menjadi kemarin).
  static const _tailRefetchDays = 5;

  static int _dayInt(DateTime d) => d.year * 10000 + d.month * 100 + d.day;

  static DateTime _dayDate(int day) =>
      DateTime(day ~/ 10000, day ~/ 100 % 100, day % 100);

  /// Harga penutupan harian [symbol] dari [from] sampai kemarin, dari cache
  /// `price_history`. Hanya celah yang belum tercakup (`price_history_meta`)
  /// yang diambil dari Yahoo; lima hari terakhir diambil ulang paling
  /// sering sekali per 6 jam. Titik hari ini tidak disimpan: pemanggil
  /// memakai quote langsung. Gagal fetch (offline dll.) mengembalikan isi
  /// cache tanpa melempar. Untuk simbol kurs, penutupan yang melenceng
  /// dibuang dulu ([withoutFxSpikes]); cache tetap menyimpan data mentah.
  Future<List<DayPrice>> getDailyCloses(
    String symbol, {
    required DateTime from,
  }) async {
    final now = _clock();
    final fromDay = _dayInt(from);
    final yesterday = _dayInt(DateTime(now.year, now.month, now.day - 1));

    try {
      if (fromDay <= yesterday) {
        await _syncDaily(symbol, fromDay, yesterday, now);
      }
    } on Object {
      // Cache hanya cadangan offline: gagal fetch/tulis tidak boleh
      // membuang data yang sudah tersimpan.
    }

    try {
      final rows = await _database
          .customSelect(
            '''
        SELECT day, close FROM price_history
        WHERE symbol = ? AND day >= ? AND day <= ?
        ORDER BY day
        ''',
            variables: [
              Variable.withString(symbol),
              Variable.withInt(fromDay),
              Variable.withInt(yesterday),
            ],
          )
          .get();
      final closes = [
        for (final r in rows)
          DayPrice(r.read<int>('day'), r.read<double>('close')),
      ];
      return isFxSymbol(symbol) ? withoutFxSpikes(closes) : closes;
    } on Object {
      return const [];
    }
  }

  Future<void> _syncDaily(
    String symbol,
    int fromDay,
    int yesterday,
    DateTime now,
  ) async {
    final meta = await _database
        .customSelect(
          '''
      SELECT covered_from, covered_to, fetched_at
      FROM price_history_meta WHERE symbol = ?
      ''',
          variables: [Variable.withString(symbol)],
        )
        .getSingleOrNull();

    final nowSec = now.millisecondsSinceEpoch ~/ 1000;
    if (meta == null) {
      await _fetchAndStore(
        symbol,
        fromDay,
        yesterday,
        coveredFrom: fromDay,
        coveredTo: yesterday,
        fetchedAt: nowSec,
      );
      return;
    }

    final coveredFrom = meta.read<int>('covered_from');
    final coveredTo = meta.read<int>('covered_to');
    final fetchedAt = meta.read<int>('fetched_at');
    var newFrom = coveredFrom;

    // Celah di depan: riwayat lebih lama dari yang sudah tercakup.
    if (fromDay < coveredFrom) {
      await _fetchAndStore(
        symbol,
        fromDay,
        _dayInt(_dayDate(coveredFrom)),
        coveredFrom: fromDay,
        coveredTo: coveredTo,
        fetchedAt: fetchedAt,
      );
      newFrom = fromDay;
    }

    // Ekor: celah sampai kemarin + koreksi lima hari terakhir.
    final due =
        nowSec - fetchedAt >= _tailRefetchInterval.inSeconds ||
        fetchedAt > nowSec;
    if (due) {
      final tailStart = _dayInt(
        _dayDate(coveredTo).subtract(const Duration(days: _tailRefetchDays)),
      );
      await _fetchAndStore(
        symbol,
        tailStart < fromDay ? fromDay : tailStart,
        yesterday,
        coveredFrom: newFrom,
        coveredTo: coveredTo > yesterday ? coveredTo : yesterday,
        fetchedAt: nowSec,
      );
    }
  }

  /// Ambil [fromDay]..[toDay], simpan baris + meta dalam satu transaksi.
  /// Melempar bila fetch gagal, sehingga meta tidak berubah.
  Future<void> _fetchAndStore(
    String symbol,
    int fromDay,
    int toDay, {
    required int coveredFrom,
    required int coveredTo,
    required int fetchedAt,
  }) async {
    final result = await _client.fetchDaily(
      symbol,
      from: _dayDate(fromDay),
      to: _dayDate(toDay),
    );
    await _database.transaction(() async {
      await _database.batch((batch) {
        for (final p in result.prices) {
          if (p.day < fromDay || p.day > toDay) {
            continue;
          }
          batch.customStatement(
            'INSERT OR REPLACE INTO price_history '
            '(symbol, day, close, currency) VALUES (?, ?, ?, ?)',
            [symbol, p.day, p.close, result.currency],
          );
        }
      });
      await _database.customStatement(
        '''
        INSERT OR REPLACE INTO price_history_meta
          (symbol, covered_from, covered_to, fetched_at)
        VALUES (?, ?, ?, ?)
        ''',
        [symbol, coveredFrom, coveredTo, fetchedAt],
      );
    });
  }

  /// Fetch quote + chart 1D, upsert quote ke cache. Bila fetch gagal
  /// karena [MarketDataUnavailableException] dan cache ada, kembalikan
  /// quote cache dengan `isStale: true` dan `oneDaySeries: null`. Tanpa
  /// cache, exception itu di-rethrow. [MarketSymbolNotFoundException]
  /// selalu di-rethrow -- simbol salah tidak ada hubungannya dengan cache.
  Future<QuoteResult> getQuote(String symbol) async {
    try {
      final result = await _client.fetch(symbol, ChartRange.oneDay);
      try {
        await _upsertQuote(result.quote);
      } on Exception {
        // Cache hanya cadangan offline: gagal menulisnya tidak boleh
        // membuang quote segar yang sudah didapat.
      }
      return (
        quote: result.quote,
        oneDaySeries: result.series,
        isStale: false,
      );
    } on MarketDataUnavailableException {
      final cached = await getCachedQuote(symbol);
      if (cached == null) {
        rethrow;
      }
      return (quote: cached, oneDaySeries: null, isStale: true);
    }
  }

  /// Chart untuk range selain 1D. Tanpa cache; quote di response ini
  /// tidak menimpa cache (cache hanya diperbarui lewat [getQuote]).
  Future<PriceSeries> getChart(String symbol, ChartRange range) async {
    final result = await _client.fetch(symbol, range);
    return result.series;
  }

  Future<MarketQuote?> getCachedQuote(String symbol) async {
    final row = await _database
        .customSelect(
          '''
      SELECT symbol, currency, price, previous_close, market_time, fetched_at
      FROM market_quotes
      WHERE symbol = ?
      LIMIT 1
      ''',
          variables: [Variable.withString(symbol)],
        )
        .getSingleOrNull();

    if (row == null) {
      return null;
    }

    // Baris lama bisa tersimpan sebelum satuan minor (GBp, ZAc, ILA)
    // dinormalisasi oleh YahooFinanceClient; normalisasi ulang saat dibaca.
    final unit = majorCurrencyUnitOf(row.read<String>('currency'));
    final previousClose = row.readNullable<double>('previous_close');
    return MarketQuote(
      symbol: row.read<String>('symbol'),
      currency: unit.currency,
      price: row.read<double>('price') / unit.divisor,
      marketTime: row.read<DateTime>('market_time'),
      fetchedAt: row.read<DateTime>('fetched_at'),
      previousClose: previousClose == null
          ? null
          : previousClose / unit.divisor,
    );
  }

  Future<void> _upsertQuote(MarketQuote quote) async {
    await _database.customStatement(
      '''
      INSERT INTO market_quotes (
        symbol, currency, price, previous_close, market_time, fetched_at
      ) VALUES (?, ?, ?, ?, ?, ?)
      ON CONFLICT(symbol) DO UPDATE SET
        currency = excluded.currency,
        price = excluded.price,
        previous_close = excluded.previous_close,
        market_time = excluded.market_time,
        fetched_at = excluded.fetched_at
      ''',
      [
        quote.symbol,
        quote.currency,
        quote.price,
        quote.previousClose,
        quote.marketTime.millisecondsSinceEpoch ~/ 1000,
        quote.fetchedAt.millisecondsSinceEpoch ~/ 1000,
      ],
    );
  }
}
