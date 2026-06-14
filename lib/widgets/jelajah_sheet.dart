import 'package:material_ui/material_ui.dart';
import '../models/moneyku_models.dart';
import '../theme/glass_theme.dart';

Future<void> showJelajahSheet({
  required BuildContext context,
  required MoneykuStateData data,
  required String mode,
  required ValueChanged<String> onNavigate,
  required VoidCallback onOpenModeSwitch,
}) async {
  final palette = MoneykuPalette.fromSettings(data.settings);
  final name = data.settings['full_name']?.toString() ?? 'Pengguna';
  final initials = name.trim().isNotEmpty ? name.trim()[0].toUpperCase() : 'M';
  final streak = data.streak['current_streak'] ?? 0;
  final plan = data.settings['plan']?.toString() ?? 'Pro';
  final stage = data.report.mokuStage;

  final modeTitle = mode == 'couple'
      ? 'Mode Couple'
      : mode == 'business'
          ? 'Mode Bisnis'
          : 'Mode Personal';
  final modeSub = mode == 'couple'
      ? '${data.couple['name'] ?? 'Ruang Couple'} · Ganti ke Personal/Bisnis'
      : mode == 'business'
          ? '${data.business['name'] ?? 'Organisasi'} · Ganti ke Personal/Couple'
          : 'Ganti ke Bisnis atau Couple';

  await showMoneykuSheet<void>(
    context: context,
    palette: palette,
    title: 'Jelajah',
    builder: (ctx) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Profile card
        InkWell(
          onTap: () {
            Navigator.pop(ctx);
            onNavigate('/profile');
          },
          borderRadius: BorderRadius.circular(20),
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: palette.sheetCard,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: palette.accent,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: palette.accent.withValues(alpha: 0.4), width: 3),
                  ),
                  child: Center(
                    child: Text(
                      initials,
                      style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: palette.accentOnColor),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(name, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: palette.sheetFg)),
                      const SizedBox(height: 2),
                      Row(
                        children: [
                          Text('$plan · ', style: TextStyle(fontSize: 12.5, color: palette.sheetMute)),
                          Icon(Icons.local_fire_department_rounded, size: 14, color: GlassTokens.amber),
                          const SizedBox(width: 2),
                          Expanded(
                            child: Text(
                              '$streak hari · $stage',
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(fontSize: 12.5, color: palette.sheetMute),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(shape: BoxShape.circle, color: palette.sheetBg),
                  child: Icon(Icons.chevron_right_rounded, color: palette.sheetFg, size: 20),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),

        // Mode switcher banner
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: palette.sheetCard,
            borderRadius: BorderRadius.circular(18),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(modeTitle, style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5, color: palette.sheetFg)),
                    const SizedBox(height: 2),
                    Text(modeSub, style: TextStyle(fontSize: 12, color: palette.sheetMute)),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              InkWell(
                onTap: () {
                  Navigator.pop(ctx);
                  onOpenModeSwitch();
                },
                borderRadius: BorderRadius.circular(999),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(
                    color: palette.sheetBg,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: palette.sheetLine),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text('Ganti', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: palette.sheetFg)),
                      const SizedBox(width: 4),
                      Icon(Icons.keyboard_arrow_down_rounded, size: 18, color: palette.sheetFg),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        if (mode == 'couple') ...[
          _sectionTitle(palette, 'Ruang Couple'),
          const SizedBox(height: 8),
          _grid2(ctx, palette, [
            (Icons.fact_check_outlined, 'Konfirmasi', '/couple/review'),
            (Icons.favorite_outline_rounded, 'Ruang Couple', '/couple/team'),
          ], onNavigate),
          const SizedBox(height: 14),
        ] else if (mode == 'business') ...[
          _sectionTitle(palette, 'Operasional Bisnis'),
          const SizedBox(height: 8),
          _grid2(ctx, palette, [
            (Icons.verified_outlined, 'Persetujuan', '/business/approvals'),
            (Icons.swap_horiz_rounded, 'Prive Pemilik', '/business/prive'),
            (Icons.groups_outlined, 'Tim & Peran', '/business/team'),
          ], onNavigate),
          const SizedBox(height: 14),
        ],

        _sectionTitle(palette, 'Rencana & aset'),
        const SizedBox(height: 8),
        _grid2(ctx, palette, [
          (Icons.track_changes_rounded, 'Target', '/goals'),
          (Icons.handshake_outlined, 'Hutang & Piutang', '/debts'),
          (Icons.groups_2_outlined, 'Patungan', '/patungan'),
          (Icons.repeat_rounded, 'Rutin & Cicilan', '/subscriptions'),
          (Icons.inventory_2_outlined, 'Aset', '/assets'),
          (Icons.auto_awesome_rounded, 'Moku AI', '/moku-ai'),
        ], onNavigate),

        const SizedBox(height: 16),
        _sectionTitle(palette, 'Akun'),
        const SizedBox(height: 8),
        _grid2(ctx, palette, [
          (Icons.settings_outlined, 'Pengaturan', '/settings'),
          (Icons.workspace_premium_outlined, 'Langganan Pro', '/billing'),
          (Icons.card_giftcard_rounded, 'Referral', '/referral'),
          (Icons.support_outlined, 'Bantuan', '/support'),
        ], onNavigate),
      ],
    ),
  );
}

Widget _sectionTitle(MoneykuPalette palette, String title) {
  return Text(
    title,
    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: palette.sheetMute),
  );
}

Widget _grid2(
  BuildContext ctx,
  MoneykuPalette palette,
  List<(IconData, String, String)> items,
  ValueChanged<String> onNavigate,
) {
  final rows = <Widget>[];
  for (int i = 0; i < items.length; i += 2) {
    final left = items[i];
    final right = i + 1 < items.length ? items[i + 1] : null;
    rows.add(
      Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Row(
          children: [
            Expanded(child: _tile(ctx, palette, left.$1, left.$2, left.$3, onNavigate)),
            const SizedBox(width: 10),
            Expanded(
              child: right != null
                  ? _tile(ctx, palette, right.$1, right.$2, right.$3, onNavigate)
                  : const SizedBox.shrink(),
            ),
          ],
        ),
      ),
    );
  }
  return Column(children: rows);
}

Widget _tile(
  BuildContext ctx,
  MoneykuPalette palette,
  IconData icon,
  String label,
  String route,
  ValueChanged<String> onNavigate,
) {
  return InkWell(
    onTap: () {
      Navigator.pop(ctx);
      onNavigate(route);
    },
    borderRadius: BorderRadius.circular(18),
    child: Container(
      height: 62,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: palette.sheetCard,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          Icon(icon, size: 22, color: palette.sheetFg),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              label,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: palette.sheetFg),
            ),
          ),
        ],
      ),
    ),
  );
}

Future<void> showModeSwitcherModal({
  required BuildContext context,
  required MoneykuStateData data,
  required String currentMode,
  required ValueChanged<String> onSelectMode,
  required ValueChanged<String> onNavigate,
}) async {
  final palette = MoneykuPalette.fromSettings(data.settings);
  final name = data.settings['full_name']?.toString() ?? 'M';
  final initial = name.trim().isNotEmpty ? name.trim()[0].toUpperCase() : 'M';

  await showMoneykuSheet<void>(
    context: context,
    palette: palette,
    title: 'Ganti mode',
    builder: (ctx) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Data tiap mode terpisah. Dompet dan transaksi personal tidak ikut terlihat di Bisnis atau Couple.',
          style: TextStyle(fontSize: 13.5, color: palette.sheetMute, height: 1.4),
        ),
        const SizedBox(height: 14),
        _modeCard(
          palette: palette,
          selected: currentMode == 'personal',
          leading: Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(color: palette.accent, borderRadius: BorderRadius.circular(14)),
            child: Center(
              child: Text(initial, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: palette.accentOnColor)),
            ),
          ),
          title: 'Personal',
          subtitle: 'Keuangan pribadi lengkap',
          onTap: () {
            Navigator.pop(ctx);
            onSelectMode('personal');
          },
        ),
        const SizedBox(height: 10),
        _modeCard(
          palette: palette,
          selected: currentMode == 'business',
          leading: Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: const Color(0xFFE0ECFF),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(Icons.apartment_rounded, color: Color(0xFF1E40AF)),
          ),
          title: 'Bisnis',
          badge: 'BIZ',
          subtitle: '${data.business['name'] ?? 'Organisasi'} · Tim & persetujuan',
          onTap: () {
            Navigator.pop(ctx);
            onSelectMode('business');
          },
        ),
        const SizedBox(height: 10),
        _modeCard(
          palette: palette,
          selected: currentMode == 'couple',
          leading: Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: const Color(0xFFFDE8EC),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(Icons.favorite_border_rounded, color: Color(0xFFBE123C)),
          ),
          title: 'Couple',
          badge: 'Baru',
          badgeAccent: true,
          subtitle: '${data.couple['name'] ?? 'Ruang bersama'} · Keuangan pasangan',
          onTap: () {
            Navigator.pop(ctx);
            onSelectMode('couple');
          },
        ),
      ],
    ),
  );
}

Widget _modeCard({
  required MoneykuPalette palette,
  required bool selected,
  required Widget leading,
  required String title,
  String? badge,
  bool badgeAccent = false,
  required String subtitle,
  required VoidCallback onTap,
}) {
  return InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(20),
    child: Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: selected ? palette.sheetBg : palette.sheetCard,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: selected ? palette.sheetFg : Colors.transparent,
          width: 1.8,
        ),
      ),
      child: Row(
        children: [
          leading,
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(title, style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800, color: palette.sheetFg)),
                    if (badge != null) ...[
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: badgeAccent ? palette.accent : palette.sheetCard,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          badge,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: badgeAccent ? palette.accentOnColor : palette.sheetMute,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 2),
                Text(subtitle, style: TextStyle(fontSize: 12.5, color: palette.sheetMute)),
              ],
            ),
          ),
          Icon(
            selected ? Icons.check_circle_outline_rounded : Icons.chevron_right_rounded,
            color: selected ? palette.sheetFg : palette.sheetMute,
          ),
        ],
      ),
    ),
  );
}
