import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sararia_portfolio/features/screenshot_import/data/gemini_screenshot_reader.dart';
import 'package:sararia_portfolio/features/screenshot_import/presentation/screenshot_fill_button.dart';
import 'package:sararia_portfolio/features/screenshot_import/providers/screenshot_reader_provider.dart';
import 'package:sararia_portfolio/l10n/app_localizations.dart';

void main() {
  const channel = MethodChannel('plugins.flutter.io/image_picker');

  Future<void> pickWith(WidgetTester tester, MockClient client) async {
    final dir = Directory.systemTemp.createTempSync('screenshot_test');
    addTearDown(() => dir.deleteSync(recursive: true));
    final image = File('${dir.path}/shot.jpg')..writeAsBytesSync([1, 2, 3]);
    final messenger = tester.binding.defaultBinaryMessenger
      ..setMockMethodCallHandler(channel, (_) async => image.path);
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          screenshotReaderProvider.overrideWithValue(
            GeminiScreenshotReader(client, apiKey: 'test-key'),
          ),
        ],
        child: MaterialApp(
          locale: const Locale('id'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: ScreenshotFillButton(
              purpose: ScreenshotPurpose.purchase,
              assetName: 'Bitcoin',
              assetCode: 'BTC',
              onRead: (_) => true,
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.byType(ScreenshotFillButton));
    // Berkasnya dibaca sungguhan, jadi tunggu sampai pesannya tampil.
    final texts = find.byType(Text);
    for (var i = 0; i < 100 && texts.evaluate().length < 2; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump();
    }
  }

  testWidgets('says the service is busy when Gemini is overloaded', (
    tester,
  ) async {
    await pickWith(
      tester,
      MockClient((_) async => http.Response('overloaded', 503)),
    );

    expect(find.textContaining('sedang sibuk'), findsOneWidget);
    expect(find.textContaining('koneksi internet'), findsNothing);
  });

  testWidgets('asks to check the connection when offline', (tester) async {
    await pickWith(
      tester,
      MockClient((_) => throw http.ClientException('no internet')),
    );

    expect(find.textContaining('koneksi internet'), findsOneWidget);
  });
}
