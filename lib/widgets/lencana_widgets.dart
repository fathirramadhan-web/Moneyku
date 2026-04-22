import 'package:material_ui/material_ui.dart';
import '../bridge/rust_bridge.dart';
import '../models/moneyku_models.dart';
import '../theme/glass_theme.dart';

class BadgeDef {
  final String id;
  final String glyph;
  final String tier; // 'bronze' | 'silver' | 'gold'
  final String rack; // 'milestone' | 'special' | 'rapor'
  final String name;
  final String description;

  const BadgeDef({
    required this.id,
    required this.glyph,
    required this.tier,
    required this.rack,
    required this.name,
    required this.description,
  });

  String get rackLabel => switch (rack) {
        'milestone' => 'Konsistensi',
        'special' => 'Spesial',
        _ => 'Rapor',
      };
}

const List<BadgeDef> kBadgeCatalog = [
  BadgeDef(
    id: 'first_step',
    glyph: '1',
    tier: 'bronze',
    rack: 'milestone',
    name: 'Langkah Pertama',
    description: 'Memulai streak pertama',
  ),
  BadgeDef(
    id: 'one_week',
    glyph: '7',
    tier: 'bronze',
    rack: 'milestone',
    name: 'Satu Minggu',
    description: 'Streak 7 hari',
  ),
  BadgeDef(
    id: 'two_weeks',
    glyph: '14',
    tier: 'silver',
    rack: 'milestone',
    name: 'Dua Minggu',
    description: 'Streak 14 hari',
  ),
  BadgeDef(
    id: 'one_month',
    glyph: '30',
    tier: 'silver',
    rack: 'milestone',
    name: 'Satu Bulan',
    description: 'Streak 30 hari',
  ),
  BadgeDef(
    id: 'quarter',
    glyph: '90',
    tier: 'gold',
    rack: 'milestone',
    name: 'Kuartal',
    description: 'Streak 90 hari',
  ),
  BadgeDef(
    id: 'half_year',
    glyph: '180',
    tier: 'gold',
    rack: 'milestone',
    name: 'Setengah Tahun',
    description: 'Streak 180 hari',
  ),
  BadgeDef(
    id: 'full_year',
    glyph: '365',
    tier: 'gold',
    rack: 'milestone',
    name: 'Satu Tahun',
    description: 'Streak 365 hari',
  ),
  BadgeDef(
    id: 'comeback',
    glyph: 'RE',
    tier: 'silver',
    rack: 'special',
    name: 'Comeback',
    description: 'Mencapai level 5 setelah reset',
  ),
  BadgeDef(
    id: 'night_owl',
    glyph: '00',
    tier: 'bronze',
    rack: 'special',
    name: 'Burung Hantu',
    description: 'Aktivitas jam 00:00-05:00',
  ),
  BadgeDef(
    id: 'early_bird',
    glyph: '05',
    tier: 'bronze',
    rack: 'special',
    name: 'Burung Pagi',
    description: 'Aktivitas jam 05:00-07:00',
  ),
  BadgeDef(
    id: 'rapor_biru',
    glyph: 'A',
    tier: 'silver',
    rack: 'rapor',
    name: 'Rapor Biru',
    description: 'Satu rapor tanpa nilai merah: semua mapel 65 ke atas',
  ),
  BadgeDef(
    id: 'naik_kelas',
    glyph: '+10',
    tier: 'silver',
    rack: 'rapor',
    name: 'Naik Kelas',
    description: 'Health naik 10 poin atau lebih dari bulan sebelumnya',
  ),
  BadgeDef(
    id: 'juara',
    glyph: '3x',
    tier: 'gold',
    rack: 'rapor',
    name: 'Juara Bertahan',
    description: '3 rapor berturut-turut dengan health 65 ke atas',
  ),
  BadgeDef(
    id: 'hadir',
    glyph: '100%',
    tier: 'silver',
    rack: 'rapor',
    name: 'Hadir Penuh',
    description: 'Aktif setiap hari dalam satu siklus, tanpa memakai perisai',
  ),
  BadgeDef(
    id: 'lulus',
    glyph: '12',
    tier: 'gold',
    rack: 'rapor',
    name: 'Lulus Setahun',
    description: 'Ada rapor di 12 bulan dalam satu tahun kalender',
  ),
];

const Map<String, String> _kLegacyAliases = {
  'first_tx': 'first_step',
  'week_warrior': 'one_week',
  'month_master': 'one_month',
  'budget_keeper': 'rapor_biru',
  'quarter_pro': 'quarter',
  'year_legend': 'full_year',
  'no_spend_hero': 'hadir',
  'health_a': 'rapor_biru',
};

BadgeDef? findBadgeById(String? id) {
  if (id == null) return null;
  final canonical = _kLegacyAliases[id] ?? id;
  for (final b in kBadgeCatalog) {
    if (b.id == canonical) return b;
  }
  return null;
}

Set<String> resolveEarnedBadgeIds(MoneykuStateData data) {
  final raw = List<String>.from(data.streak['unlocked_badges'] as List? ?? []);
  final out = <String>{};
  for (final id in raw) {
    final mapped = _kLegacyAliases[id] ?? id;
    if (kBadgeCatalog.any((b) => b.id == mapped)) {
      out.add(mapped);
    }
  }
  final streak = (data.streak['current_streak'] as num?)?.toInt() ?? 0;
  final longest = (data.streak['longest_streak'] as num?)?.toInt() ?? streak;
  final bestStreak = streak > longest ? streak : longest;
  if (bestStreak >= 1 || data.transactions.isNotEmpty) out.add('first_step');
  if (bestStreak >= 7) out.add('one_week');
  if (bestStreak >= 14) out.add('two_weeks');
  if (bestStreak >= 30) out.add('one_month');
  if (bestStreak >= 90) out.add('quarter');
  if (bestStreak >= 180) out.add('half_year');
  if (bestStreak >= 365) out.add('full_year');

  for (final tx in data.transactions) {
    final hour = int.tryParse(tx.time.split(':').first) ?? 12;
    if (hour >= 0 && hour < 5) out.add('night_owl');
    if (hour >= 5 && hour < 7) out.add('early_bird');
  }
  if (data.report.score >= 80) out.add('rapor_biru');
  return out;
}

List<String> resolveShowcaseIds(MoneykuStateData data, Set<String> earned) {
  final raw = List<String>.from(data.streak['showcase'] as List? ?? []);
  final out = <String>[];
  for (final id in raw) {
    final c = _kLegacyAliases[id] ?? id;
    if (earned.contains(c) && !out.contains(c)) {
      out.add(c);
    }
  }
  return out.take(3).toList();
}

/// Renders SAVVR's 28-point stepped pixel octagon coin badge with bronze/silver/gold/locked styling.
class OctagonCoinBadge extends StatelessWidget {
  final BadgeDef badge;
  final bool earned;
  final double size;

  const OctagonCoinBadge({
    super.key,
    required this.badge,
    this.earned = true,
    this.size = 56,
  });

  Color get _tierColor => switch (badge.tier) {
        'gold' => const Color(0xFFE0AD12),
        'silver' => const Color(0xFFC5CAD1),
        _ => const Color(0xFFB5733A),
      };

  @override
  Widget build(BuildContext context) {
    final len = badge.glyph.length;
    final fontSize = size * (len <= 2 ? 0.38 : (len == 3 ? 0.28 : 0.20));
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _OctagonCoinPainter(
          outerColor: earned ? _tierColor : const Color(0xFFD1D5DB),
          innerColor: earned ? const Color(0xFF121212) : const Color(0xFFE5E7EB),
        ),
        child: Center(
          child: Text(
            badge.glyph,
            style: TextStyle(
              fontSize: fontSize,
              fontWeight: FontWeight.w800,
              color: earned ? Colors.white : const Color(0xFF9CA3AF),
              height: 1.0,
              letterSpacing: -0.4,
            ),
          ),
        ),
      ),
    );
  }
}

class _OctagonCoinPainter extends CustomPainter {
  final Color outerColor;
  final Color innerColor;

  const _OctagonCoinPainter({
    required this.outerColor,
    required this.innerColor,
  });

  static const List<(double, double)> _poly = [
    (25, 0),
    (75, 0),
    (75, 6.25),
    (87.5, 6.25),
    (87.5, 12.5),
    (93.75, 12.5),
    (93.75, 25),
    (100, 25),
    (100, 75),
    (93.75, 75),
    (93.75, 87.5),
    (87.5, 87.5),
    (87.5, 93.75),
    (75, 93.75),
    (75, 100),
    (25, 100),
    (25, 93.75),
    (12.5, 93.75),
    (12.5, 87.5),
    (6.25, 87.5),
    (6.25, 75),
    (0, 75),
    (0, 25),
    (6.25, 25),
    (6.25, 12.5),
    (12.5, 12.5),
    (12.5, 6.25),
    (25, 6.25),
  ];

  void _drawOctagon(Canvas canvas, double size, double offset, Color color) {
    final path = Path();
    for (int i = 0; i < _poly.length; i++) {
      final (px, py) = _poly[i];
      final x = offset + px * size / 100.0;
      final y = offset + py * size / 100.0;
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    path.close();
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final side = size.shortestSide;
    _drawOctagon(canvas, side, 0, outerColor);
    final inner = side * 0.84;
    _drawOctagon(canvas, inner, (side - inner) / 2, innerColor);
  }

  @override
  bool shouldRepaint(covariant _OctagonCoinPainter old) =>
      old.outerColor != outerColor || old.innerColor != innerColor;
}

class LencanaRackSection extends StatelessWidget {
  final MoneykuStateData data;
  final MoneykuPalette palette;
  final VoidCallback onRefresh;
  final ValueChanged<String>? onShareBadge;

  const LencanaRackSection({
    super.key,
    required this.data,
    required this.palette,
    required this.onRefresh,
    this.onShareBadge,
  });

  void _togglePin(BuildContext context, BadgeDef badge, List<String> currentShowcase) {
    final next = List<String>.from(currentShowcase);
    if (next.contains(badge.id)) {
      next.remove(badge.id);
    } else {
      if (next.length >= 3) {
        next.removeAt(0);
      }
      next.add(badge.id);
    }
    try {
      RustBridge.instance.call('set_badge_showcase', {'showcase': next});
      onRefresh();
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Gagal memasang etalase: $e')));
    }
  }

  void _openBadgeDetail(
    BuildContext context,
    BadgeDef badge,
    bool earned,
    List<String> currentShowcase,
  ) {
    final isPinned = currentShowcase.contains(badge.id);
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: palette.sheetBg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 14, 22, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Lencana',
                      style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: palette.sheetFg),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(ctx).pop(),
                    icon: Icon(Icons.close_rounded, color: palette.sheetFg),
                  ),
                ],
              ),
              OctagonCoinBadge(badge: badge, earned: earned, size: 88),
              const SizedBox(height: 10),
              Text(
                badge.name,
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: palette.sheetFg),
              ),
              const SizedBox(height: 6),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: earned ? palette.posColor.withValues(alpha: 0.14) : palette.sheetCard,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      earned ? 'Terbuka' : 'Terkunci',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: earned ? palette.posColor : palette.sheetMute,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: palette.sheetCard,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      'Rak ${badge.rackLabel}',
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: palette.sheetMute),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: palette.sheetCard,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Syarat', style: TextStyle(fontSize: 12, color: palette.sheetMute)),
                    const SizedBox(height: 4),
                    Text(
                      badge.description,
                      style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: palette.sheetFg),
                    ),
                  ],
                ),
              ),
              if (earned) ...[
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () {
                          Navigator.of(ctx).pop();
                          _togglePin(context, badge, currentShowcase);
                        },
                        style: OutlinedButton.styleFrom(
                          foregroundColor: palette.sheetFg,
                          side: BorderSide(color: palette.sheetLine),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        ),
                        child: Text(
                          isPinned ? 'Lepas dari profil' : 'Pasang di profil',
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () {
                          Navigator.of(ctx).pop();
                          onShareBadge?.call(badge.id);
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: palette.accent,
                          foregroundColor: palette.accentOnColor,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        ),
                        child: const Text(
                          'Pamerkan',
                          style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final earnedIds = resolveEarnedBadgeIds(data);
    final showcaseIds = resolveShowcaseIds(data, earnedIds);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Text(
              'Lencana',
              style: TextStyle(fontSize: 16.5, fontWeight: FontWeight.w700, color: palette.sheetFg),
            ),
            const SizedBox(width: 8),
            Text(
              '${earnedIds.length}/${kBadgeCatalog.length}',
              style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: palette.sheetMute),
            ),
          ],
        ),
        const SizedBox(height: 10),
        // 3-slot Etalase / Showcase Row
        Row(
          children: [
            for (int slot = 0; slot < 3; slot++) ...[
              if (slot > 0) const SizedBox(width: 8),
              Expanded(
                child: () {
                  final b = slot < showcaseIds.length ? findBadgeById(showcaseIds[slot]) : null;
                  if (b == null) {
                    return Container(
                      height: 92,
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: palette.sheetMute.withValues(alpha: 0.25)),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        'Slot kosong',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 11.5, color: palette.sheetMute),
                      ),
                    );
                  }
                  return InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () => _openBadgeDetail(context, b, true, showcaseIds),
                    child: Container(
                      height: 92,
                      padding: const EdgeInsets.fromLTRB(6, 10, 6, 8),
                      decoration: BoxDecoration(
                        color: palette.sheetCard,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          OctagonCoinBadge(badge: b, earned: true, size: 48),
                          const SizedBox(height: 6),
                          Text(
                            b.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: palette.sheetFg,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }(),
              ),
            ],
          ],
        ),
        const SizedBox(height: 10),
        // 5-column 15-coin Badge Grid matching base
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: kBadgeCatalog.length,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 5,
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
            childAspectRatio: 1.0,
          ),
          itemBuilder: (context, idx) {
            final badge = kBadgeCatalog[idx];
            final isEarned = earnedIds.contains(badge.id);
            return InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: () => _openBadgeDetail(context, badge, isEarned, showcaseIds),
              child: Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: palette.sheetCard,
                  borderRadius: BorderRadius.circular(16),
                ),
                alignment: Alignment.center,
                child: OctagonCoinBadge(badge: badge, earned: isEarned, size: 44),
              ),
            );
          },
        ),
      ],
    );
  }
}
