import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sararia_portfolio/core/theme/app_theme.dart';
import 'package:sararia_portfolio/shared/widgets/app_section_band.dart';
import 'package:sararia_portfolio/shared/widgets/period_tabs.dart';

void main() {
  testWidgets('komponen bersama punya area sentuh minimal 48 dp', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark(),
        home: Scaffold(
          body: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              FilledButton(onPressed: () {}, child: const Text('Simpan')),
              OutlinedButton(onPressed: () {}, child: const Text('Batal')),
              TextButton(onPressed: () {}, child: const Text('Ubah')),
              IconButton(
                onPressed: () {},
                tooltip: 'Info',
                icon: const Icon(Icons.info_outline),
              ),
              SegmentedButton<int>(
                segments: const [
                  ButtonSegment(value: 1, label: Text('Beli')),
                  ButtonSegment(value: 2, label: Text('Jual')),
                ],
                selected: const {1},
                onSelectionChanged: (_) {},
              ),
              ListTile(title: const Text('Bahasa'), onTap: () {}),
              PeriodTabs<int>(
                options: const [1, 2],
                selected: 1,
                labelOf: (value) => '${value}M',
                onSelected: (_) {},
              ),
              AppSectionBand(
                label: 'Aset',
                actionLabel: 'Atur',
                onAction: () {},
              ),
            ],
          ),
        ),
      ),
    );

    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    handle.dispose();
  });

  testWidgets('chip setinggi Stockbit dengan area sentuh 40 dp', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark(),
        home: Scaffold(
          body: Center(
            child: ChoiceChip(
              label: const Text('Semua'),
              selected: true,
              onSelected: (_) {},
            ),
          ),
        ),
      ),
    );

    expect(tester.getSize(find.byType(ChoiceChip)).height, 40);
  });
}
