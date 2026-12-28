import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

/// Bagian form yang ingin diisi dari screenshot.
enum ScreenshotPurpose {
  /// Konfirmasi atau riwayat pembelian: total dibayar dan jumlah didapat.
  purchase,

  /// Konfirmasi atau riwayat penjualan: total diterima dan jumlah dijual.
  sale,

  /// Halaman portofolio/aset: posisi yang sedang dipegang.
  holding,
}

/// Satuan jumlah yang terbaca dari screenshot.
enum ScreenshotQuantityUnit { lot, share, unit }

/// Angka yang terbaca dari screenshot. Semua nominal dalam [currency].
class ScreenshotReading {
  const ScreenshotReading({
    required this.found,
    this.currency,
    this.amount,
    this.quantity,
    this.quantityUnit,
    this.averagePrice,
    this.totalCost,
    this.feedback,
  });

  factory ScreenshotReading.fromJson(Map<String, dynamic> json) {
    double? number(String key) => switch (json[key]) {
      final num value when value > 0 => value.toDouble(),
      _ => null,
    };
    final currency = (json['currency'] as String?)?.trim().toUpperCase();
    return ScreenshotReading(
      found: json['found'] == true,
      currency: currency == null || currency.isEmpty ? null : currency,
      amount: number('amount'),
      quantity: number('quantity'),
      quantityUnit: switch (json['quantityUnit']) {
        'lot' => ScreenshotQuantityUnit.lot,
        'share' => ScreenshotQuantityUnit.share,
        'unit' => ScreenshotQuantityUnit.unit,
        _ => null,
      },
      averagePrice: number('averagePrice'),
      totalCost: number('totalCost'),
      feedback: switch ((json['feedback'] as String?)?.trim()) {
        final text? when text.isNotEmpty => text,
        _ => null,
      },
    );
  }

  /// Aset yang dimaksud ada di screenshot.
  final bool found;

  /// Kode mata uang ISO (`IDR`, `USD`, `USDT` dibaca `USD`).
  final String? currency;

  /// Total dibayar (beli), total diterima (jual), atau nilai saat ini
  /// (holding).
  final double? amount;
  final double? quantity;
  final ScreenshotQuantityUnit? quantityUnit;

  /// Harga beli rata-rata per lembar/unit (holding).
  final double? averagePrice;

  /// Modal atau nilai investasi (holding).
  final double? totalCost;

  /// Penjelasan singkat dari AI untuk pengguna saat aset tidak ditemukan,
  /// jenis transaksinya berbeda, atau ada angka yang tidak terlihat.
  final String? feedback;

  bool get isEmpty =>
      amount == null &&
      quantity == null &&
      averagePrice == null &&
      totalCost == null;

  /// Jumlah dalam satuan yang dipakai app: lot untuk saham IDX
  /// ([lotFactor] 100), unit untuk aset lain.
  double? quantityIn(double lotFactor) {
    final quantity = this.quantity;
    if (quantity == null) {
      return null;
    }
    if (lotFactor > 1 && quantityUnit == ScreenshotQuantityUnit.share) {
      return quantity / lotFactor;
    }
    if (lotFactor == 1 && quantityUnit == ScreenshotQuantityUnit.lot) {
      // Lot hanya dikenal saham IDX; tanpa simbol .JK satuannya tak pasti.
      return null;
    }
    return quantity;
  }
}

/// Screenshot tidak bisa dibaca: jaringan, kuota, atau jawaban rusak.
/// Semua model sudah kena batas kuota (mis. 20 permintaan per hari di paket
/// gratis); baru bisa dipakai lagi setelah kuotanya pulih.
class ScreenshotQuotaException extends ScreenshotReadException {
  const ScreenshotQuotaException(super.message);
}

/// Server Gemini sedang penuh atau terlalu lama menjawab di semua model.
class ScreenshotBusyException extends ScreenshotReadException {
  const ScreenshotBusyException(super.message);
}

class ScreenshotReadException implements Exception {
  const ScreenshotReadException(this.message);

  final String message;

  @override
  String toString() => 'ScreenshotReadException: $message';
}

/// Membaca screenshot aplikasi investasi (Stockbit, Bibit, GoTrade,
/// Tokocrypto) dengan Gemini lewat REST `generateContent`.
class GeminiScreenshotReader {
  GeminiScreenshotReader(
    this._httpClient, {
    required String apiKey,
    String model = defaultModel,
  }) : _apiKey = apiKey,
       _model = model;

  static const defaultModel = 'gemini-3.5-flash-lite';

  /// Batas tunggu per model; Flash-Lite biasanya menjawab di bawah 10 detik.
  static const _timeout = Duration(seconds: 20);

  final http.Client _httpClient;
  final String _apiKey;
  final String _model;

  /// Dicoba berurutan saat model utama penuh, lambat, atau habis kuotanya.
  /// Kuota gratis tiap model terpisah.
  static const fallbackModels = [
    'gemini-3.1-flash-lite',
    'gemini-3.6-flash',
  ];

  Future<ScreenshotReading> read({
    required Uint8List image,
    required String mimeType,
    required ScreenshotPurpose purpose,
    required String assetName,
    required String assetCode,
    String? marketSymbol,
    String languageCode = 'id',
  }) async {
    final body = jsonEncode({
      'contents': [
        {
          'parts': [
            {
              'inline_data': {
                'mime_type': mimeType,
                'data': base64Encode(image),
              },
            },
            {
              'text': buildPrompt(
                purpose: purpose,
                assetName: assetName,
                assetCode: assetCode,
                marketSymbol: marketSymbol,
                languageCode: languageCode,
              ),
            },
          ],
        },
      ],
      'generationConfig': {
        'responseMimeType': 'application/json',
        'responseSchema': _responseSchema,
        // Tanpa ini 3.6 Flash berpikir dulu dan bisa lebih dari semenit.
        'thinkingConfig': {'thinkingLevel': 'minimal'},
      },
    });

    var busy = false;
    for (final model in {_model, defaultModel, ...fallbackModels}) {
      final response = await _post(model, body);
      if (response == null || response.statusCode >= 500) {
        busy = true;
        continue;
      }
      if (response.statusCode == 429) {
        continue;
      }
      if (response.statusCode != 200) {
        // Isi error ikut dicatat untuk debug; pengguna hanya melihat pesan
        // umum.
        final detail = response.body.length > 300
            ? response.body.substring(0, 300)
            : response.body;
        throw ScreenshotReadException(
          '$model HTTP ${response.statusCode}: $detail',
        );
      }
      return parseResponse(response.body);
    }
    throw busy
        ? const ScreenshotBusyException('Semua model penuh atau lambat')
        : const ScreenshotQuotaException('Kuota semua model habis');
  }

  /// `null` bila model tidak menjawab dalam [_timeout].
  Future<http.Response?> _post(String model, String body) async {
    final uri = Uri.https(
      'generativelanguage.googleapis.com',
      '/v1beta/models/$model:generateContent',
    );
    try {
      return await _httpClient
          .post(
            uri,
            headers: {
              'x-goog-api-key': _apiKey,
              'Content-Type': 'application/json',
            },
            body: body,
          )
          .timeout(_timeout);
    } on TimeoutException {
      return null;
    } on Exception catch (error) {
      throw ScreenshotReadException('Request gagal: $error');
    }
  }

  /// Ambil JSON jawaban model dari respons `generateContent`.
  static ScreenshotReading parseResponse(String body) {
    try {
      final decoded = jsonDecode(body) as Map<String, dynamic>;
      final candidates = decoded['candidates'] as List<dynamic>?;
      final content = (candidates?.firstOrNull as Map?)?['content'] as Map?;
      final parts = content?['parts'] as List<dynamic>?;
      final text = parts
          ?.whereType<Map<dynamic, dynamic>>()
          .map((part) => part['text'])
          .whereType<String>()
          .join();
      if (text == null || text.isEmpty) {
        throw const ScreenshotReadException('Jawaban kosong');
      }
      return ScreenshotReading.fromJson(
        jsonDecode(text) as Map<String, dynamic>,
      );
    } on ScreenshotReadException {
      rethrow;
    } on Object catch (error) {
      throw ScreenshotReadException('Jawaban tidak terbaca: $error');
    }
  }

  static String buildPrompt({
    required ScreenshotPurpose purpose,
    required String assetName,
    required String assetCode,
    String? marketSymbol,
    String languageCode = 'id',
  }) {
    final task = switch (purpose) {
      ScreenshotPurpose.purchase =>
        'This is a buy confirmation, order detail, or transaction history. '
            'Find the completed BUY of the asset below. amount = the final '
            'total paid AFTER adding fees (labels like Total, Net Amount, '
            'Total bayar), not the trade value before fees (Amount, Jumlah '
            'trade, Nilai transaksi). quantity = the amount received '
            '(shares, lots, coins, or fund units). If several buys are '
            'listed, use the most recent completed one.',
      ScreenshotPurpose.sale =>
        'This is a sell confirmation, order detail, or transaction history. '
            'Find the completed SELL of the asset below. amount = the final '
            'total received AFTER fees are deducted (labels like Total, Net '
            'Amount, Total diterima), not the trade value before fees '
            '(Amount, Jumlah trade, Nilai transaksi). quantity = the amount '
            'sold (shares, lots, coins, or fund units). If several sells are '
            'listed, use the most recent completed one.',
      ScreenshotPurpose.holding =>
        'This is a portfolio or asset detail page. Find the current '
            'holding of the asset below. amount = its current market value. '
            'quantity = the amount held. averagePrice = average buy price '
            'per share/unit. totalCost = the invested amount (modal / nilai '
            'investasi / total cost).',
    };
    final symbol = marketSymbol == null ? '' : ', market symbol $marketSymbol';
    final language = languageCode == 'en'
        ? 'English, addressing the user as "you"'
        : 'Indonesian, addressing the user as "Anda"';
    return '''
You read screenshots from Indonesian investment apps: Stockbit (IDX stocks), Bibit (mutual funds, SBN, stocks), GoTrade (US stocks and ETFs, in USD), and Tokocrypto (crypto, IDR or USDT).

$task

Asset: "$assetName" (code $assetCode$symbol). Match it by name, ticker, or code.

Set found to false and leave the numbers null when:
- the asset is not in the screenshot, or a different asset is shown;
- the transaction type differs (for example a SELL when a BUY was asked, or a portfolio page when a transaction was asked);
- the screenshot is not from an investment app, or it is too blurry or cropped to read.

Numbers:
- Return plain JSON numbers. "Rp", "\$", and "k/jt/M" suffixes become full numbers.
- The thousands separator depends on the app language: Stockbit in English shows 743,113 and 3,710 (comma = thousands), Indonesian settings show 743.113 or 1.234,56 (dot = thousands, comma = decimal). Decide from context: IDR amounts and IDX prices are whole rupiah, so "743,113" in IDR is 743113. USD amounts have two decimals, like 59.76. Crypto and US share quantities can have many decimals, like 0.078692669.
- Fees: when both a value before fees and a total after fees are shown, a BUY uses the larger one (fees added) and a SELL uses the smaller one (fees deducted). Examples: Stockbit buy "Amount 742,000, Total Fee 1,113, Net Amount 743,113" gives amount 743113; GoTrade "Jumlah trade \$59.76" plus fees and "Total \$60.00" gives amount 60.
- currency: ISO code of the amounts (IDR or USD). Treat USDT as USD.
- quantityUnit: "lot" when the app shows lots (Stockbit "Lot Done", IDX stocks; 1 lot = 100 shares), "share" for individual shares (GoTrade "Saham terisi"), "unit" for coins and mutual fund units.
- Leave a field null when it is not shown. Never guess or calculate a number that is not on screen.

feedback: write it in $language, one or two short plain sentences, no technical terms. Fill it when found is false, or when a number needed for this form is missing (for example the quantity is not visible). Say what you see in the screenshot and which screenshot would work, for example: "Ini screenshot penjualan BBCA, bukan pembelian Bitcoin. Pilih screenshot detail order beli Bitcoin." Leave feedback null when everything needed was read.
''';
  }

  static const Map<String, Object> _responseSchema = {
    'type': 'OBJECT',
    'properties': {
      'found': {'type': 'BOOLEAN'},
      'currency': {'type': 'STRING', 'nullable': true},
      'amount': {'type': 'NUMBER', 'nullable': true},
      'quantity': {'type': 'NUMBER', 'nullable': true},
      'quantityUnit': {
        'type': 'STRING',
        'enum': ['lot', 'share', 'unit'],
        'nullable': true,
      },
      'averagePrice': {'type': 'NUMBER', 'nullable': true},
      'totalCost': {'type': 'NUMBER', 'nullable': true},
      'feedback': {'type': 'STRING', 'nullable': true},
    },
    'required': ['found'],
  };
}
