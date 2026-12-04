import 'package:sararia_portfolio/features/portfolio/providers/benchmark_providers.dart';
import 'package:sararia_portfolio/l10n/app_localizations.dart';

/// Nama baris perbandingan; [benchmark] `null` = portofolio sendiri.
String comparisonLabelOf(AppLocalizations l10n, Benchmark? benchmark) =>
    switch (benchmark) {
      null => l10n.comparisonPortfolioLabel,
      Benchmark.ihsg => l10n.comparisonIhsgLabel,
      Benchmark.sp500 => l10n.comparisonSp500Label,
      Benchmark.bitcoin => l10n.comparisonBitcoinLabel,
    };
