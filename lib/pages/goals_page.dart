import 'package:material_ui/material_ui.dart';
import '../bridge/rust_bridge.dart';
import '../models/moneyku_models.dart';
import '../theme/glass_theme.dart';
import '../widgets/custom_icons.dart';

class GoalsPage extends StatelessWidget {
  final MoneykuStateData data;
  final String mode;
  final VoidCallback onBack;
  final VoidCallback onRefresh;

  const GoalsPage({
    super.key,
    required this.data,
    required this.mode,
    required this.onBack,
    required this.onRefresh,
  });

  static const _goalIcons = [
    ('holiday', 'Liburan'),
    ('emergency', 'Darurat'),
    ('home', 'Rumah'),
    ('gadget', 'Gadget'),
    ('vehicle', 'Kendaraan'),
    ('wedding', 'Nikah'),
    ('target', 'Lainnya'),
  ];

  Future<void> _openAddGoal(BuildContext context, MoneykuPalette palette) async {
    final nameCtrl = TextEditingController();
    final targetCtrl = TextEditingController();
    final dateCtrl = TextEditingController(text: '2027-12-31');
    String selIcon = 'target';
    bool autoFree = true;

    await showMoneykuSheet<void>(
      context: context,
      palette: palette,
      title: 'Target baru',
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _goalIcons.map((item) {
                final active = item.$1 == selIcon;
                return InkWell(
                  onTap: () => setS(() => selIcon = item.$1),
                  borderRadius: BorderRadius.circular(14),
                  child: Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: active ? palette.accent.withValues(alpha: 0.22) : palette.sheetCard,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: active ? palette.accent : Colors.transparent, width: 2),
                    ),
                    child: Center(
                      child: Tooltip(
                        message: item.$2,
                        child: MoneykuCustomIcon(
                          iconKey: item.$1,
                          size: 24,
                          color: active ? palette.accent : palette.sheetFg,
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 14),
            Text('Nama', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: palette.sheetFg)),
            const SizedBox(height: 6),
            TextField(
              controller: nameCtrl,
              style: TextStyle(color: palette.sheetFg),
              decoration: InputDecoration(
                hintText: 'cth. Liburan ke Bali',
                filled: true,
                fillColor: palette.sheetCard,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
              ),
            ),
            const SizedBox(height: 12),
            Text('Jumlah target', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: palette.sheetFg)),
            const SizedBox(height: 6),
            TextField(
              controller: targetCtrl,
              keyboardType: TextInputType.number,
              style: TextStyle(color: palette.sheetFg),
              decoration: InputDecoration(
                hintText: '0',
                filled: true,
                fillColor: palette.sheetCard,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
              ),
            ),
            const SizedBox(height: 12),
            Text('Tenggat (opsional)', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: palette.sheetFg)),
            const SizedBox(height: 6),
            TextField(
              controller: dateCtrl,
              style: TextStyle(color: palette.sheetFg),
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.calendar_today_rounded, size: 18),
                filled: true,
                fillColor: palette.sheetCard,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
              ),
            ),
            const SizedBox(height: 14),
            Text('Sumber dana', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: palette.sheetFg)),
            const SizedBox(height: 8),
            InkWell(
              onTap: () => setS(() => autoFree = true),
              borderRadius: BorderRadius.circular(16),
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: autoFree ? palette.sheetFg : palette.sheetCard,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Otomatis dari dana bebas',
                        style: TextStyle(fontWeight: FontWeight.w800, color: autoFree ? palette.sheetBg : palette.sheetFg)),
                    const SizedBox(height: 2),
                    Text('Dibagi dari kas yang tersisa setelah dana darurat & target terkunci.',
                        style: TextStyle(fontSize: 12, color: autoFree ? palette.sheetBg.withValues(alpha: 0.78) : palette.sheetMute)),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: palette.accent,
                foregroundColor: palette.accentOnColor,
                padding: const EdgeInsets.symmetric(vertical: 15),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
              ),
            onPressed: () {
              final cleanName = nameCtrl.text.trim();
              final target = int.tryParse(targetCtrl.text.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;
              if (cleanName.isEmpty || target <= 0) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Isi nama target dan nominal lebih dari Rp 0')),
                );
                return;
              }
              RustBridge.instance.call('create_goal', {
                'name': cleanName,
                'icon': selIcon,
                'target_amount': target,
                'deadline': dateCtrl.text.trim().isEmpty ? '2027-12-31' : dateCtrl.text.trim(),
                'mode': mode,
              });
              onRefresh();
              Navigator.pop(ctx);
            },
              child: const Text('Simpan Target', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openEmergencySettings(BuildContext context, MoneykuPalette palette) async {
    int mult = (data.settings['emergency_multiplier'] as num?)?.toInt() ?? 3;
    await showMoneykuSheet<void>(
      context: context,
      palette: palette,
      title: 'Pengaturan Dana Darurat',
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Metode Perhitungan', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: palette.sheetMute)),
            const SizedBox(height: 10),
            for (final opt in [
              (3, '3× Pengeluaran (Default)', 'Cocok untuk kebutuhan umum'),
              (6, '6× Pengeluaran', 'Lebih konservatif, untuk keamanan ekstra'),
            ]) ...[
              InkWell(
                onTap: () {
                  setS(() => mult = opt.$1);
                  final next = Map<String, dynamic>.from(data.settings)..['emergency_multiplier'] = opt.$1;
                  RustBridge.instance.call('update_settings', next);
                  onRefresh();
                  Navigator.pop(ctx);
                },
                borderRadius: BorderRadius.circular(18),
                child: Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: mult == opt.$1 ? palette.sheetFg : palette.sheetCard,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(opt.$2,
                          style: TextStyle(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w800,
                            color: mult == opt.$1 ? palette.sheetBg : palette.sheetFg,
                          )),
                      const SizedBox(height: 3),
                      Text(opt.$3,
                          style: TextStyle(
                            fontSize: 12.5,
                            color: mult == opt.$1 ? palette.sheetBg.withValues(alpha: 0.78) : palette.sheetMute,
                          )),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _contribute(BuildContext context, MoneykuPalette palette, GoalItem g) async {
    final ctrl = TextEditingController(text: '500000');
    String? err;
    await showMoneykuSheet<void>(
      context: context,
      palette: palette,
      title: 'Nabung · ${g.name}',
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: ctrl,
              keyboardType: TextInputType.number,
              onChanged: (_) {
                if (err != null) setS(() => err = null);
              },
              style: TextStyle(color: palette.sheetFg, fontSize: 20, fontWeight: FontWeight.w800),
              decoration: InputDecoration(
                labelText: 'Nominal Setoran (Rp)',
                errorText: err,
                filled: true,
                fillColor: palette.sheetCard,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
              ),
            ),
            const SizedBox(height: 14),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: palette.accent,
                foregroundColor: palette.accentOnColor,
                padding: const EdgeInsets.symmetric(vertical: 15),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
              ),
              onPressed: () {
                final raw = ctrl.text.trim();
                final amt = raw.startsWith('-')
                    ? 0
                    : (int.tryParse(raw.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0);
                if (amt <= 0) {
                  setS(() => err = 'Nominal setoran harus lebih dari Rp 0');
                  return;
                }
                RustBridge.instance.call('contribute_goal', {'id': g.id, 'amount': amt});
                onRefresh();
                Navigator.pop(ctx);
              },
              child: const Text('Tambah Tabungan', style: TextStyle(fontWeight: FontWeight.w800)),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = MoneykuPalette.fromSettings(data.settings);
    final hidden = data.settings['balance_hidden'] == true;
    final rep = data.report;
    final goals = data.goals.where((g) => g.mode == mode).toList();
    final totalSaved = goals.fold<int>(0, (a, g) => a + g.currentAmount);
    final locked = goals.fold<int>(0, (a, g) => a + g.lockedAmount);
    final free = (rep.liquidAssets - locked).clamp(0, 1 << 60);
    final mult = (data.settings['emergency_multiplier'] as num?)?.toInt() ?? 3;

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
                  Expanded(
                    child: Text('Target',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: palette.heroFg)),
                  ),
                  MoneykuCircleBtn(
                    icon: Icons.add_rounded,
                    bg: palette.heroSurface,
                    fg: palette.heroFg,
                    onTap: () => _openAddGoal(context, palette),
                  ),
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
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Total ditabung', style: TextStyle(fontSize: 13.5, color: palette.heroMute)),
                      MoneykuCircleBtn(
                        icon: Icons.settings_outlined,
                        bg: palette.heroSurface,
                        fg: palette.heroFg,
                        size: 38,
                        onTap: () => _openEmergencySettings(context, palette),
                      ),
                    ],
                  ),
                  Text(fmtRp(totalSaved, hidden: hidden),
                      style: TextStyle(fontSize: 34, fontWeight: FontWeight.w800, color: palette.heroFg)),
                  Text('${goals.length} target aktif', style: TextStyle(fontSize: 13, color: palette.heroMute)),
                  const SizedBox(height: 14),
                  Divider(color: palette.heroBorder, height: 1),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Dana darurat', style: TextStyle(fontSize: 12.5, color: palette.heroMute)),
                            const SizedBox(height: 2),
                            Text(fmtRp(rep.emergencyFundCovered, hidden: hidden),
                                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: palette.heroFg)),
                            Text('$mult× Pengeluaran Bulan Lalu',
                                style: TextStyle(fontSize: 11, color: palette.heroMute)),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Dana bebas', style: TextStyle(fontSize: 12.5, color: palette.heroMute)),
                            const SizedBox(height: 2),
                            Text(fmtRp(free, hidden: hidden),
                                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: palette.accent)),
                            Text('Setelah dana darurat & terkunci',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(fontSize: 11, color: palette.heroMute)),
                          ],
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
                  Text('Target aktif', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: palette.sheetFg)),
                  const SizedBox(height: 14),
                  if (goals.isEmpty)
                    Container(
                      padding: const EdgeInsets.symmetric(vertical: 34, horizontal: 16),
                      decoration: BoxDecoration(color: palette.sheetCard, borderRadius: BorderRadius.circular(22)),
                      child: Column(
                        children: [
                          Icon(Icons.track_changes_rounded, size: 42, color: GlassTokens.neg),
                          const SizedBox(height: 10),
                          Text('Belum ada target', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: palette.sheetFg)),
                          const SizedBox(height: 4),
                          Text('Buat target tabungan pertama Anda untuk memulai',
                              textAlign: TextAlign.center,
                              style: TextStyle(fontSize: 13, color: palette.sheetMute)),
                        ],
                      ),
                    )
                  else
                    for (final g in goals) ...[
                      Builder(builder: (_) {
                        final pct = g.targetAmount > 0 ? g.currentAmount / g.targetAmount : 0.0;
                        final isLocked = g.lockedAmount > 0;
                        return Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(color: palette.sheetCard, borderRadius: BorderRadius.circular(20)),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    width: 42,
                                    height: 42,
                                    decoration: BoxDecoration(
                                      color: palette.sheetBg,
                                      borderRadius: BorderRadius.circular(13),
                                    ),
                                    child: Center(
                                      child: MoneykuCustomIcon(
                                        iconKey: g.icon,
                                        size: 24,
                                        color: parseHexColor(g.color),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(g.name, style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15.5, color: palette.sheetFg)),
                                        Text('Tenggat ${g.deadline} · ${(pct * 100).round()}%',
                                            style: TextStyle(fontSize: 12, color: palette.sheetMute)),
                                      ],
                                    ),
                                  ),
                                  IconButton(
                                    icon: Icon(Icons.delete_outline_rounded, size: 19, color: palette.sheetMute),
                                    onPressed: () {
                                      RustBridge.instance.call('delete_goal', {'id': g.id});
                                      onRefresh();
                                    },
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              GlassProgressBar(progress: pct, color: parseHexColor(g.color)),
                              const SizedBox(height: 8),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text('${fmtRp(g.currentAmount, hidden: hidden)} / ${fmtRp(g.targetAmount, hidden: hidden)}',
                                      style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: palette.sheetFg)),
                                  if (isLocked)
                                    Text('Terkunci', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: GlassTokens.amber)),
                                ],
                              ),
                              const SizedBox(height: 12),
                              Row(
                                children: [
                                  Expanded(
                                    child: FilledButton.icon(
                                      style: FilledButton.styleFrom(
                                        backgroundColor: palette.accent,
                                        foregroundColor: palette.accentOnColor,
                                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
                                      ),
                                      onPressed: () => _contribute(context, palette, g),
                                      icon: const Icon(Icons.add_rounded, size: 17),
                                      label: const Text('Nabung', style: TextStyle(fontWeight: FontWeight.w800)),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  OutlinedButton.icon(
                                    onPressed: () {
                                      RustBridge.instance.call('toggle_goal_lock', {'id': g.id});
                                      onRefresh();
                                    },
                                    icon: Icon(isLocked ? Icons.lock_rounded : Icons.lock_open_rounded, size: 16),
                                    label: Text(isLocked ? 'Buka' : 'Kunci'),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        );
                      }),
                    ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
