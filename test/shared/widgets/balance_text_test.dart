import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sararia_portfolio/core/theme/app_theme.dart';
import 'package:sararia_portfolio/features/portfolio/providers/hide_balance_provider.dart';
import 'package:sararia_portfolio/shared/widgets/balance_text.dart';

void main() {
  testWidgets('titik tersembunyi abu, angka biasa ikut gayanya', (
    tester,
  ) async {
    final theme = AppTheme.dark();
    const style = TextStyle(color: Colors.red);
    await tester.pumpWidget(
      MaterialApp(
        theme: theme,
        home: const Column(
          children: [
            BalanceText(maskedBalance, style: style),
            BalanceText('Rp10', style: style),
          ],
        ),
      ),
    );

    Color? colorOf(String text) =>
        tester.widget<Text>(find.text(text)).style?.color;
    expect(colorOf(maskedBalance), theme.colorScheme.onSurfaceVariant);
    expect(colorOf('Rp10'), Colors.red);
  });
}
