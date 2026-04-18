import 'package:material_ui/material_ui.dart';
import '../bridge/rust_bridge.dart';
import '../models/moneyku_models.dart';
import '../theme/glass_theme.dart';

class StreakPage extends StatelessWidget {
  final MoneykuStateData data;
  final VoidCallback onBack;
  final VoidCallback onRefresh;

  const StreakPage({
    super.key,
    required this.data,
    required this.onBack,
    required this.onRefresh,
  });

  @override
  Widget build(BuildContext context) {
    final palette = MoneykuPalette.fromSettings(data.settings);
    final rep = data.report;
    final st = data.streak;
    final today = DateTime.now().toIso8601String().substring(0, 10);
    final noSpendDates = List<String>.from(st['no_spend_dates'] as List? ?? []);
    final isTodayNoSpend = noSpendDates.contains(today);
    final badges = List<String>.from(st['unlocked_badges'] as List? ?? []);
    final streakDays = (st['current_streak'] as num?)?.toInt() ?? 0;

    final stages = [
      ('Telur Baru', 'Lv 1–2', 1),
      ('Penjaga Muda', 'Lv 3–4', 3),
      ('Master Finansial', 'Lv 5+', 5),
    ];

    final speech = rep.monthlyExpense == 0
        ? 'Catatanmu bulan ini masih sedikit, ayo catat transaksi pertama supaya aku bisa cek kesehatan keuanganmu!'
        : 'Mantap! Skor kesehatanmu ${rep.score}/100 (${rep.grade}). Pertahankan streak $streakDays hari ini!';

    return MoneykuHeroBackdrop(
      palette: palette,
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(height: MediaQuery.of(context).padding.top + 8),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18),
              child: Row(
                children: [
                  MoneykuCircleBtn(icon: Icons.arrow_back_rounded, bg: palette.heroSurface, fg: palette.heroFg, onTap: onBack),
                  const SizedBox(width: 12),
                  Text('Moku', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: palette.heroFg)),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Text(
                        '$streakDays',
                        style: TextStyle(fontSize: 56, fontWeight: FontWeight.w900, color: palette.accent, height: 1),
                      ),
                      const SizedBox(width: 14),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                        decoration: BoxDecoration(
                          color: palette.accent,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          'HARI STREAK',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w900,
                            color: palette.accentOnColor,
                            letterSpacing: 0.4,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  _metaRow(palette, 'Tahap', 'Lv.${rep.savvyLevel} · ${rep.savvyStage}'),
                  const SizedBox(height: 6),
                  _metaRow(palette, 'Health', '${rep.score}/100 · ${rep.grade}'),
                  const SizedBox(height: 6),
                  _metaRow(palette, 'Perisai', '${st['shields_available']} sisa · ${st['xp']} XP'),
                  const SizedBox(height: 18),

                  // Moku Speech Bubble + Mascot Hero
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: palette.sheetBg,
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Text(
                      speech,
                      style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: palette.sheetFg, height: 1.4),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Center(
                    child: MokuMascotImage(level: rep.savvyLevel, size: 170),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: palette.accent,
                            foregroundColor: palette.accentOnColor,
                            padding: const EdgeInsets.symmetric(vertical: 13),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
                          ),
                          onPressed: () {
                            RustBridge.instance.call('use_shield');
                            onRefresh();
                          },
                          icon: const Icon(Icons.shield_outlined, size: 18),
                          label: const Text('Pakai Perisai', style: TextStyle(fontWeight: FontWeight.w800)),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: isTodayNoSpend ? palette.posColor : palette.heroSurface,
                            foregroundColor: isTodayNoSpend ? Colors.white : palette.heroFg,
                            padding: const EdgeInsets.symmetric(vertical: 13),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
                          ),
                          onPressed: () {
                            RustBridge.instance.call('toggle_no_spend', {'date': today});
                            onRefresh();
                          },
                          icon: Icon(isTodayNoSpend ? Icons.check_circle_rounded : Icons.event_available_rounded, size: 18),
                          label: Text(isTodayNoSpend ? 'Tanpa Belanja' : 'Tandai Hemat',
                              style: const TextStyle(fontWeight: FontWeight.w700)),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            MoneykuElevatedSheet(
              palette: palette,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('Jalur Evolusi Moku', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: palette.sheetFg)),
                  const SizedBox(height: 14),
                  Row(
                    children: stages.map((s) {
                      final unlocked = rep.savvyLevel >= s.$3;
                      return Expanded(
                        child: Opacity(
                          opacity: unlocked ? 1.0 : 0.42,
                          child: Container(
                            margin: const EdgeInsets.symmetric(horizontal: 4),
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: palette.sheetCard,
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(
                                color: unlocked ? palette.accent : Colors.transparent,
                                width: 1.5,
                              ),
                            ),
                            child: Column(
                              children: [
                                MokuMascotImage(level: s.$3, size: 62),
                                const SizedBox(height: 6),
                                Text(s.$1,
                                    textAlign: TextAlign.center,
                                    style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12, color: palette.sheetFg)),
                                Text(s.$2, style: TextStyle(fontSize: 11, color: palette.sheetMute)),
                              ],
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 16),
                  Text('Lencana Terbuka (${badges.length})',
                      style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: palette.sheetFg)),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: badges
                        .map((b) => Chip(
                              avatar: Icon(Icons.emoji_events_rounded, size: 16, color: GlassTokens.amber),
                              label: Text(b),
                            ))
                        .toList(),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _metaRow(MoneykuPalette palette, String k, String v) {
    return Row(
      children: [
        SizedBox(width: 84, child: Text(k, style: TextStyle(fontSize: 13.5, color: palette.heroMute))),
        Expanded(
          child: Text(v, style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700, color: palette.heroFg)),
        ),
      ],
    );
  }
}
