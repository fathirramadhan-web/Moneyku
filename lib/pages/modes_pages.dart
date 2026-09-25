import 'package:material_ui/material_ui.dart';
import '../bridge/rust_bridge.dart';
import '../models/moneyku_models.dart';
import '../theme/glass_theme.dart';
import '../widgets/custom_icons.dart';

class CoupleReviewPage extends StatelessWidget {
  final MoneykuStateData data;
  final VoidCallback onBack;
  final VoidCallback onRefresh;

  const CoupleReviewPage({
    super.key,
    required this.data,
    required this.onBack,
    required this.onRefresh,
  });

  @override
  Widget build(BuildContext context) {
    final palette = MoneykuPalette.fromSettings(data.settings);
    final hidden = data.settings['balance_hidden'] == true;
    final pending = data.transactions.where((t) => t.mode == 'couple' && t.approvalStatus == 'pending').toList();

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
                    child: Text('Konfirmasi Couple',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: palette.heroFg)),
                  ),
                  const SizedBox(width: 42),
                ],
              ),
            ),
            const SizedBox(height: 18),
            MoneykuElevatedSheet(
              palette: palette,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (pending.isEmpty)
                    Container(
                      padding: const EdgeInsets.symmetric(vertical: 34, horizontal: 16),
                      decoration: BoxDecoration(color: palette.sheetCard, borderRadius: BorderRadius.circular(22)),
                      child: Column(
                        children: [
                          Icon(Icons.fact_check_outlined, size: 42, color: palette.posColor),
                          const SizedBox(height: 10),
                          Text('Semua sudah dikonfirmasi', style: TextStyle(fontWeight: FontWeight.w800, color: palette.sheetFg)),
                        ],
                      ),
                    )
                  else
                    for (final tx in pending)
                      Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(color: palette.sheetCard, borderRadius: BorderRadius.circular(18)),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(tx.description, style: TextStyle(fontWeight: FontWeight.w800, color: palette.sheetFg)),
                                  Text('${tx.date} · Diajukan ${tx.submittedBy}',
                                      style: TextStyle(fontSize: 12, color: palette.sheetMute)),
                                  Text(fmtSignedRp(tx.amount, tx.txType, hidden: hidden),
                                      style: TextStyle(fontWeight: FontWeight.w800, color: palette.sheetFg)),
                                ],
                              ),
                            ),
                            IconButton(
                              onPressed: () {
                                RustBridge.instance.call('reject_tx', {'id': tx.id});
                                onRefresh();
                              },
                              icon: const Icon(Icons.close_rounded, color: GlassTokens.neg),
                            ),
                            FilledButton(
                              style: FilledButton.styleFrom(backgroundColor: palette.accent, foregroundColor: palette.accentOnColor),
                              onPressed: () {
                                RustBridge.instance.call('approve_tx', {'id': tx.id});
                                onRefresh();
                              },
                              child: const Text('Setujui', style: TextStyle(fontWeight: FontWeight.w800)),
                            ),
                          ],
                        ),
                      ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class CoupleTeamPage extends StatelessWidget {
  final MoneykuStateData data;
  final VoidCallback onBack;
  final VoidCallback onRefresh;

  const CoupleTeamPage({super.key, required this.data, required this.onBack, required this.onRefresh});

  @override
  Widget build(BuildContext context) {
    final palette = MoneykuPalette.fromSettings(data.settings);
    final members = List<Map<String, dynamic>>.from(data.couple['members'] as List? ?? []);
    final nameCtrl = TextEditingController(text: data.couple['name']?.toString() ?? '');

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
                    child: Text('Ruang Couple',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: palette.heroFg)),
                  ),
                  const SizedBox(width: 42),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(data.couple['name']?.toString() ?? 'Ruang Bersama',
                      style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: palette.heroFg)),
                  const SizedBox(height: 4),
                  Text('Kode Undangan: ${data.couple['invite_code']} · Aktif s/d ${data.couple['expires_at']}',
                      style: TextStyle(fontSize: 13, color: palette.heroMute)),
                ],
              ),
            ),
            const SizedBox(height: 18),
            MoneykuElevatedSheet(
              palette: palette,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('Anggota Pasangan', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17, color: palette.sheetFg)),
                  const SizedBox(height: 10),
                  for (final m in members)
                    Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(color: palette.sheetCard, borderRadius: BorderRadius.circular(18)),
                      child: Row(
                        children: [
                          CircleAvatar(
                            backgroundColor: palette.accent.withValues(alpha: 0.2),
                            child: MoneykuCustomIcon(
                              iconKey: m['avatar']?.toString() ?? 'person',
                              size: 20,
                              color: palette.accent,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(m['name'].toString(), style: TextStyle(fontWeight: FontWeight.w800, color: palette.sheetFg)),
                                Text(m['role'].toString().toUpperCase(), style: TextStyle(fontSize: 11, color: palette.sheetMute)),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: nameCtrl,
                    style: TextStyle(color: palette.sheetFg),
                    decoration: InputDecoration(
                      labelText: 'Ubah Nama Ruang Bersama',
                      filled: true,
                      fillColor: palette.sheetCard,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                    ),
                  ),
                  const SizedBox(height: 10),
                  FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: palette.accent,
                      foregroundColor: palette.accentOnColor,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
                    ),
                    onPressed: () {
                      RustBridge.instance.call('update_couple', {'name': nameCtrl.text.trim()});
                      onRefresh();
                    },
                    child: const Text('Simpan Nama Ruang', style: TextStyle(fontWeight: FontWeight.w800)),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class BusinessApprovalsPage extends StatelessWidget {
  final MoneykuStateData data;
  final VoidCallback onBack;
  final VoidCallback onRefresh;

  const BusinessApprovalsPage({super.key, required this.data, required this.onBack, required this.onRefresh});

  @override
  Widget build(BuildContext context) {
    final palette = MoneykuPalette.fromSettings(data.settings);
    final hidden = data.settings['balance_hidden'] == true;
    final pending = data.transactions.where((t) => t.mode == 'business' && t.approvalStatus == 'pending').toList();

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
                    child: Text('Persetujuan Bisnis',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: palette.heroFg)),
                  ),
                  const SizedBox(width: 42),
                ],
              ),
            ),
            const SizedBox(height: 18),
            MoneykuElevatedSheet(
              palette: palette,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (pending.isEmpty)
                    Container(
                      padding: const EdgeInsets.symmetric(vertical: 34, horizontal: 16),
                      decoration: BoxDecoration(color: palette.sheetCard, borderRadius: BorderRadius.circular(22)),
                      child: Column(
                        children: [
                          Icon(Icons.verified_outlined, size: 42, color: palette.posColor),
                          const SizedBox(height: 10),
                          Text('Tidak ada pengajuan tertunda', style: TextStyle(fontWeight: FontWeight.w800, color: palette.sheetFg)),
                        ],
                      ),
                    )
                  else
                    for (final tx in pending)
                      Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(color: palette.sheetCard, borderRadius: BorderRadius.circular(18)),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(tx.description, style: TextStyle(fontWeight: FontWeight.w800, color: palette.sheetFg)),
                                  Text('${tx.date} · Staff: ${tx.submittedBy}',
                                      style: TextStyle(fontSize: 12, color: palette.sheetMute)),
                                  Text(fmtSignedRp(tx.amount, tx.txType, hidden: hidden),
                                      style: TextStyle(fontWeight: FontWeight.w800, color: palette.sheetFg)),
                                ],
                              ),
                            ),
                            IconButton(
                              onPressed: () {
                                RustBridge.instance.call('reject_tx', {'id': tx.id});
                                onRefresh();
                              },
                              icon: const Icon(Icons.close_rounded, color: GlassTokens.neg),
                            ),
                            FilledButton(
                              style: FilledButton.styleFrom(backgroundColor: palette.accent, foregroundColor: palette.accentOnColor),
                              onPressed: () {
                                RustBridge.instance.call('approve_tx', {'id': tx.id});
                                onRefresh();
                              },
                              child: const Text('Setujui', style: TextStyle(fontWeight: FontWeight.w800)),
                            ),
                          ],
                        ),
                      ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class BusinessPrivePage extends StatelessWidget {
  final MoneykuStateData data;
  final VoidCallback onBack;
  final VoidCallback onAddPrive;

  const BusinessPrivePage({super.key, required this.data, required this.onBack, required this.onAddPrive});

  @override
  Widget build(BuildContext context) {
    final palette = MoneykuPalette.fromSettings(data.settings);
    final hidden = data.settings['balance_hidden'] == true;
    final prives = data.transactions
        .where((t) => t.mode == 'business' && t.isPrive && t.approvalStatus == 'approved')
        .toList();
    final total = prives.fold<int>(0, (a, t) => a + t.amount);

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
                    child: Text('Prive Pemilik',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: palette.heroFg)),
                  ),
                  MoneykuCircleBtn(
                    icon: Icons.add_rounded,
                    bg: palette.accent,
                    fg: palette.accentOnColor,
                    onTap: onAddPrive,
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
                  Text('Total Prive Pemilik', style: TextStyle(fontSize: 13, color: palette.heroMute)),
                  Text(fmtRp(total, hidden: hidden),
                      style: TextStyle(fontSize: 32, fontWeight: FontWeight.w800, color: palette.heroFg)),
                ],
              ),
            ),
            const SizedBox(height: 18),
            MoneykuElevatedSheet(
              palette: palette,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final tx in prives)
                    Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(color: palette.sheetCard, borderRadius: BorderRadius.circular(18)),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(tx.description, style: TextStyle(fontWeight: FontWeight.w700, color: palette.sheetFg)),
                              Text(tx.date, style: TextStyle(fontSize: 12, color: palette.sheetMute)),
                            ],
                          ),
                          Text(fmtSignedRp(tx.amount, tx.txType, hidden: hidden),
                              style: TextStyle(fontWeight: FontWeight.w800, color: palette.negColor)),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class BusinessTeamPage extends StatelessWidget {
  final MoneykuStateData data;
  final VoidCallback onBack;
  final VoidCallback onRefresh;

  const BusinessTeamPage({super.key, required this.data, required this.onBack, required this.onRefresh});

  @override
  Widget build(BuildContext context) {
    final palette = MoneykuPalette.fromSettings(data.settings);
    final members = List<Map<String, dynamic>>.from(data.business['members'] as List? ?? []);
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
                    child: Text('Tim & Peran',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: palette.heroFg)),
                  ),
                  MoneykuCircleBtn(
                    icon: Icons.person_add_alt_1_rounded,
                    bg: palette.heroSurface,
                    fg: palette.heroFg,
                    onTap: () async {
                      final nameCtrl = TextEditingController();
                      final emailCtrl = TextEditingController();
                      await showMoneykuSheet<void>(
                        context: context,
                        palette: palette,
                        title: 'Tambah Anggota Tim',
                        builder: (ctx) => Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            TextField(
                              controller: nameCtrl,
                              style: TextStyle(color: palette.sheetFg),
                              decoration: InputDecoration(
                                labelText: 'Nama Anggota',
                                filled: true,
                                fillColor: palette.sheetCard,
                                border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                              ),
                            ),
                            const SizedBox(height: 10),
                            TextField(
                              controller: emailCtrl,
                              style: TextStyle(color: palette.sheetFg),
                              decoration: InputDecoration(
                                labelText: 'Email',
                                filled: true,
                                fillColor: palette.sheetCard,
                                border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                              ),
                            ),
                            const SizedBox(height: 14),
                            FilledButton(
                              style: FilledButton.styleFrom(backgroundColor: palette.accent, foregroundColor: palette.accentOnColor),
                              onPressed: () {
                                if (nameCtrl.text.trim().isEmpty) return;
                                RustBridge.instance.call('add_business_member', {
                                  'name': nameCtrl.text.trim(),
                                  'email': emailCtrl.text.trim(),
                                  'role': 'staff',
                                });
                                onRefresh();
                                Navigator.pop(ctx);
                              },
                              child: const Text('Undang ke Tim', style: TextStyle(fontWeight: FontWeight.w800)),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(data.business['name']?.toString() ?? 'Bisnis',
                      style: TextStyle(fontSize: 25, fontWeight: FontWeight.w800, color: palette.heroFg)),
                  Text('Paket ${data.business['tier']} · Aktif s/d ${data.business['expires_at']}',
                      style: TextStyle(fontSize: 13, color: palette.heroMute)),
                ],
              ),
            ),
            const SizedBox(height: 18),
            MoneykuElevatedSheet(
              palette: palette,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final m in members)
                    Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(color: palette.sheetCard, borderRadius: BorderRadius.circular(18)),
                      child: Row(
                        children: [
                          CircleAvatar(
                            backgroundColor: palette.accent.withValues(alpha: 0.2),
                            child: Text(m['name'].toString().substring(0, 1).toUpperCase(),
                                style: TextStyle(fontWeight: FontWeight.w800, color: palette.sheetFg)),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(m['name'].toString(), style: TextStyle(fontWeight: FontWeight.w800, color: palette.sheetFg)),
                                Text(m['email'].toString(), style: TextStyle(fontSize: 12, color: palette.sheetMute)),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(color: palette.sheetBg, borderRadius: BorderRadius.circular(999)),
                            child: Text(m['role'].toString().toUpperCase(),
                                style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: palette.sheetFg)),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
