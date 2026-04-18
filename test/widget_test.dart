import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moneyku/theme/glass_theme.dart';
import 'package:moneyku/widgets/glass_charts.dart';

void main() {
  test('fmtRp formats Indonesian Rupiah cleanly', () {
    expect(fmtRp(35354500), 'Rp 35.354.500');
    expect(fmtRp(-45000), '-Rp 45.000');
    expect(fmtRp(1000, hidden: true), 'Rp ••••••');
  });

  test('MoneykuPalette switches dual-tone, light, and dark modes cleanly', () {
    final dual = MoneykuPalette.fromSettings({'display_mode': 'dua_warna', 'accent_theme': 'mint'});
    expect(dual.heroIsDark, true);
    expect(dual.sheetIsDark, false);

    final light = MoneykuPalette.fromSettings({'display_mode': 'terang', 'accent_theme': 'ocean'});
    expect(light.heroIsDark, false);
    expect(light.sheetIsDark, false);

    final dark = MoneykuPalette.fromSettings({'display_mode': 'gelap', 'accent_theme': 'amber'});
    expect(dark.heroIsDark, true);
    expect(dark.sheetIsDark, true);
  });

  testWidgets('GlassCard renders child widget inside BackdropFilter', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: GlassCard(child: Text('Moneyku Glass')),
        ),
      ),
    );
    expect(find.text('Moneyku Glass'), findsOneWidget);
    expect(find.byType(BackdropFilter), findsOneWidget);
  });

  testWidgets('MoneykuSegmentedPill updates selection and MokuMascotImage renders', (tester) async {
    String selected = 'expense';
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StatefulBuilder(
            builder: (_, setS) => Column(
              children: [
                const MokuMascotImage(level: 5, size: 64),
                const HeroDonutRing(
                  slices: [],
                  topLabel: 'Pengeluaran',
                  centerAmount: 'Rp 0',
                  bottomLabel: '0 kategori',
                  trackColor: Colors.grey,
                  fgColor: Colors.white,
                  muteColor: Colors.white54,
                ),
                MoneykuSegmentedPill(
                  items: const [('expense', 'Keluar'), ('income', 'Masuk')],
                  value: selected,
                  onChanged: (v) => setS(() => selected = v),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    expect(find.text('Keluar'), findsOneWidget);
    expect(find.text('Masuk'), findsOneWidget);
    await tester.tap(find.text('Masuk'));
    await tester.pump();
    expect(selected, 'income');
  });
}
