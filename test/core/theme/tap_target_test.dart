import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sararia_portfolio/core/theme/app_theme.dart';
import 'package:sararia_portfolio/shared/widgets/app_section_band.dart';
import 'package:sararia_portfolio/shared/widgets/period_tabs.dart';
import 'package:sararia_portfolio/shared/widgets/see_all_link.dart';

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
              ChoiceChip(
                label: const Text('Semua'),
                selected: true,
                visualDensity: VisualDensity.standard,
                onSelected: (_) {},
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
              SeeAllLink(label: 'Semua', onTap: () {}),
            ],
          ),
        ),
      ),
    );

    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    handle.dispose();
  });
}
