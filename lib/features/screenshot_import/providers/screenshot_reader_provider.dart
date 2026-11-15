import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_wasilah_app/features/market/providers/market_providers.dart';
import 'package:flutter_wasilah_app/features/screenshot_import/data/gemini_screenshot_reader.dart';

/// API key dan model Gemini dari `assets/secrets/gemini.json` (diabaikan
/// git; contohnya `gemini.example.json`). `null` bila file atau key-nya
/// tidak ada.
final geminiConfigProvider = FutureProvider<({String apiKey, String model})?>(
  (ref) async {
    try {
      final raw = await rootBundle.loadString('assets/secrets/gemini.json');
      final json = jsonDecode(raw) as Map<String, dynamic>;
      final apiKey = (json['apiKey'] as String?)?.trim() ?? '';
      final model = (json['model'] as String?)?.trim() ?? '';
      if (apiKey.isEmpty) {
        return null;
      }
      return (
        apiKey: apiKey,
        model: model.isEmpty ? GeminiScreenshotReader.defaultModel : model,
      );
    } on Object catch (_) {
      return null;
    }
  },
);

/// `null` tanpa API key Gemini; tombol isi dari screenshot lalu
/// disembunyikan.
final screenshotReaderProvider = Provider<GeminiScreenshotReader?>((ref) {
  final config = ref.watch(geminiConfigProvider).valueOrNull;
  if (config == null) {
    return null;
  }
  return GeminiScreenshotReader(
    ref.watch(httpClientProvider),
    apiKey: config.apiKey,
    model: config.model,
  );
});
