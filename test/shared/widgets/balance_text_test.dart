import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sararia_portfolio/core/theme/app_theme.dart';
import 'package:sararia_portfolio/features/portfolio/providers/hide_balance_provider.dart';
import 'package:sararia_portfolio/shared/widgets/balance_text.dart';

void main() {
  testWidgets('titik tersembunyi abu, persentasenya ikut warna induk', (
    tester,
  ) async {
    final theme = AppTheme.dark();
    await tester.pumpWidget(
      MaterialApp(
        theme: theme,
        home: const BalanceText(
          '$maskedBalance (-6,12%)',
          style: TextStyle(color: Colors.red),
        ),
      ),
    );

    final root = tester.widget<Text>(find.byType(Text)).textSpan! as TextSpan;
    final parts = root.children!.cast<TextSpan>();

    expect(parts.map((part) => part.text), [maskedBalance, ' (-6,12%)']);
    expect(parts.first.style?.color, theme.colorScheme.onSurfaceVariant);
    expect(parts.last.style, isNull);
  });
}
