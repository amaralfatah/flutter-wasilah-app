import 'package:flutter/material.dart';
import 'package:sararia_portfolio/features/portfolio/providers/hide_balance_provider.dart';

/// Memecah [text] supaya titik saldo tersembunyi selalu abu, apa pun warna
/// teks di sekitarnya (putih, atau hijau/merah untung-rugi). Bagian lain,
/// misalnya persentase, tetap mengikuti gaya induknya.
List<TextSpan> balanceSpans(BuildContext context, String text) {
  final muted = TextStyle(
    color: Theme.of(context).colorScheme.onSurfaceVariant,
  );
  return [
    for (final (index, part) in text.split(maskedBalance).indexed) ...[
      if (index > 0) TextSpan(text: maskedBalance, style: muted),
      if (part.isNotEmpty) TextSpan(text: part),
    ],
  ];
}

/// [Text] untuk angka yang bisa disembunyikan; lihat [balanceSpans].
class BalanceText extends StatelessWidget {
  const BalanceText(
    this.text, {
    this.style,
    this.textAlign,
    this.maxLines,
    this.overflow,
    super.key,
  });

  final String text;
  final TextStyle? style;
  final TextAlign? textAlign;
  final int? maxLines;
  final TextOverflow? overflow;

  @override
  Widget build(BuildContext context) {
    return Text.rich(
      TextSpan(children: balanceSpans(context, text)),
      style: style,
      textAlign: textAlign,
      maxLines: maxLines,
      overflow: overflow,
    );
  }
}
