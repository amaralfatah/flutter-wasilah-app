import 'package:flutter/material.dart';
import 'package:sararia_portfolio/features/portfolio/providers/hide_balance_provider.dart';

/// [Text] untuk total yang bisa disembunyikan: [maskedBalance] selalu abu,
/// apa pun warna [style].
class BalanceText extends StatelessWidget {
  const BalanceText(this.text, {this.style, this.maxLines, super.key});

  final String text;
  final TextStyle? style;
  final int? maxLines;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: text == maskedBalance
          ? (style ?? const TextStyle()).copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            )
          : style,
      maxLines: maxLines,
    );
  }
}
