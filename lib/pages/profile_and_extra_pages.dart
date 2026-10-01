import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../bridge/rust_bridge.dart';
import '../models/moneyku_models.dart';
import '../theme/glass_theme.dart';
import '../widgets/lencana_widgets.dart';

class ProfilePage extends StatelessWidget {
  final MoneykuStateData data;
  final VoidCallback onBack;
  final ValueChanged<String> onNavigate;
  final VoidCallback onRefresh;
  final ValueChanged<String>? onShareBadge;

  const ProfilePage({
    super.key,
    required this.data,
    required this.onBack,
    required this.onNavigate,
    required this.onRefresh,
    this.onShareBadge,
  });

  void _confirmResetStreak(BuildContext context, MoneykuPalette palette) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: palette.sheetBg,
        title: Text('Reset Streak', style: TextStyle(color: palette.sheetFg, fontWeight: FontWeight.w800)),
        content: Text(
          'Streak saat ini akan kembali ke 0 hari. Lencana yang sudah terbuka tetap tersimpan.',
          style: TextStyle(color: palette.sheetMute),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text('Batal', style: TextStyle(color: palette.sheetMute)),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              RustBridge.instance.call('reset_streak', {});
              onRefresh();
            },
            child: Text('Reset', style: TextStyle(color: palette.negColor, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = MoneykuPalette.fromSettings(data.settings);
    final rawName = data.settings['full_name']?.toString().trim() ?? '';
    final name = rawName.isNotEmpty ? rawName : 'Pengguna Moneyku';
    final rawEmail = data.settings['email']?.toString().trim() ?? '';
    final email = rawEmail.isNotEmpty ? rawEmail : 'Belum diatur';
    final initial = name.trim().isNotEmpty ? name.trim()[0].toUpperCase() : 'M';
    final streak = (data.streak['current_streak'] as num?)?.toInt() ?? 0;
    final longest = (data.streak['longest_streak'] as num?)?.toInt() ?? 0;
    final shields = (data.streak['shields_available'] as num?)?.toInt() ?? 0;
    final rep = data.report;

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
                  Expanded(
                    child: Text('Profil', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: palette.heroFg)),
                  ),
                  MoneykuCircleBtn(
                    icon: Icons.edit_outlined,
                    bg: palette.heroSurface,
                    fg: palette.heroFg,
                    onTap: () => onNavigate('/settings'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18),
              child: Column(
                children: [
                  Row(
                    children: [
                      Container(
                        width: 72,
                        height: 72,
                        decoration: BoxDecoration(
                          color: palette.accent,
                          borderRadius: BorderRadius.circular(22),
                        ),
                        child: Center(
                          child: Text(initial,
                              style: TextStyle(fontSize: 30, fontWeight: FontWeight.w900, color: palette.accentOnColor)),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(name, style: TextStyle(fontSize: 21, fontWeight: FontWeight.w800, color: palette.heroFg)),
                            Text(email, style: TextStyle(fontSize: 13, color: palette.heroMute)),
                            const SizedBox(height: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                              decoration: BoxDecoration(
                                color: palette.accent,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                data.settings['plan']?.toString() ?? 'Pro',
                                style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: palette.accentOnColor),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  InkWell(
                    onTap: () => onNavigate('/streak'),
                    borderRadius: BorderRadius.circular(22),
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: palette.heroSurface,
                        borderRadius: BorderRadius.circular(22),
                        border: Border.all(color: palette.heroBorder),
                      ),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              MokuMascotImage(level: rep.mokuLevel, size: 58),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text('Streak saat ini', style: TextStyle(fontSize: 12, color: palette.heroMute)),
                                    Text('$streak hari',
                                        style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: palette.heroFg)),
                                    Text('Level ${rep.mokuLevel} · ${rep.mokuStage}',
                                        style: TextStyle(fontSize: 12.5, color: palette.heroMute)),
                                  ],
                                ),
                              ),
                              Icon(Icons.chevron_right_rounded, color: palette.heroMute),
                            ],
                          ),
                          const SizedBox(height: 12),
                          GlassProgressBar(progress: (streak % 30) / 30.0, color: palette.accent),
                          const SizedBox(height: 6),
                          Align(
                            alignment: Alignment.centerLeft,
                            child: Text('Terpanjang $longest hari · ${data.streak['xp'] ?? 0} XP',
                                style: TextStyle(fontSize: 11.5, color: palette.heroMute)),
                          ),
                        ],
                      ),
                    ),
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
                  LencanaRackSection(
                    data: data,
                    palette: palette,
                    onRefresh: onRefresh,
                    onShareBadge: (badgeId) {
                      if (onShareBadge != null) {
                        onShareBadge!(badgeId);
                      } else {
                        onNavigate('/streak');
                      }
                    },
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: palette.sheetCard,
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.shield_rounded, color: palette.sheetFg, size: 22),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Perisai Streak',
                                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: palette.sheetFg),
                              ),
                              Text(
                                '$shields perisai tersedia bulan ini',
                                style: TextStyle(fontSize: 12.5, color: palette.sheetMute),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  Center(
                    child: TextButton(
                      onPressed: () => _confirmResetStreak(context, palette),
                      child: Text(
                        'Reset Streak',
                        style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: palette.negColor),
                      ),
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

class BillingPage extends StatelessWidget {
  final MoneykuStateData data;
  final VoidCallback onBack;

  const BillingPage({super.key, required this.data, required this.onBack});

  @override
  Widget build(BuildContext context) {
    final palette = MoneykuPalette.fromSettings(data.settings);
    return Container(
      color: palette.sheetBg,
      child: ListView(
        padding: EdgeInsets.fromLTRB(18, MediaQuery.of(context).padding.top + 8, 18, 120),
        children: [
          Row(
            children: [
              MoneykuCircleBtn(icon: Icons.arrow_back_rounded, bg: palette.sheetCard, fg: palette.sheetFg, onTap: onBack),
              const SizedBox(width: 12),
              Text('Langganan', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: palette.sheetFg)),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(color: const Color(0xFF0A1715), borderRadius: BorderRadius.circular(24)),
            child: Row(
              children: [
                Icon(Icons.workspace_premium_rounded, color: palette.accent, size: 32),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('${data.settings['plan'] ?? 'Pro'} aktif',
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 17)),
                      const SizedBox(height: 4),
                      const Text('Akses penuh Moku AI, Bisnis, Couple & Ekspor tanpa batas.',
                          style: TextStyle(color: Color(0xFF9BB0AB), fontSize: 12.5)),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(color: palette.accent, borderRadius: BorderRadius.circular(999)),
                  child: Text('Aktif', style: TextStyle(fontWeight: FontWeight.w800, color: palette.accentOnColor)),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          Text('Riwayat pembayaran', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: palette.sheetMute)),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(vertical: 38, horizontal: 18),
            decoration: BoxDecoration(color: palette.sheetCard, borderRadius: BorderRadius.circular(22)),
            child: Column(
              children: [
                Icon(Icons.receipt_long_outlined, size: 42, color: palette.sheetMute),
                const SizedBox(height: 10),
                Text('Lisensi Lokal Aktif', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: palette.sheetFg)),
                const SizedBox(height: 4),
                Text('Semua fitur Moneyku Pro berjalan offline di perangkat Anda.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 13, color: palette.sheetMute)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class ReferralPage extends StatelessWidget {
  final MoneykuStateData data;
  final VoidCallback onBack;

  const ReferralPage({super.key, required this.data, required this.onBack});

  @override
  Widget build(BuildContext context) {
    final palette = MoneykuPalette.fromSettings(data.settings);
    const code = 'MONEYKU-MOKU26';
    return Container(
      color: palette.sheetBg,
      child: ListView(
        padding: EdgeInsets.fromLTRB(18, MediaQuery.of(context).padding.top + 8, 18, 120),
        children: [
          Row(
            children: [
              MoneykuCircleBtn(icon: Icons.arrow_back_rounded, bg: palette.sheetCard, fg: palette.sheetFg, onTap: onBack),
              const SizedBox(width: 12),
              Text('Referral', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: palette.sheetFg)),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(color: const Color(0xFF0A1715), borderRadius: BorderRadius.circular(24)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Ajak teman, dapat komisi tiap mereka gabung',
                    style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800, height: 1.2)),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.08), borderRadius: BorderRadius.circular(16)),
                        child: const Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Teman dapat', style: TextStyle(color: Color(0xFF9BB0AB), fontSize: 12)),
                            Text('10%', style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w800)),
                            Text('diskon Pro', style: TextStyle(color: Color(0xFF9BB0AB), fontSize: 12)),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.08), borderRadius: BorderRadius.circular(16)),
                        child: const Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Kamu dapat', style: TextStyle(color: Color(0xFF9BB0AB), fontSize: 12)),
                            Text('10%', style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w800)),
                            Text('komisi bulanan', style: TextStyle(color: Color(0xFF9BB0AB), fontSize: 12)),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(color: palette.sheetCard, borderRadius: BorderRadius.circular(22)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Kode Undanganmu', style: TextStyle(fontWeight: FontWeight.w800, color: palette.sheetFg)),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  decoration: BoxDecoration(color: palette.sheetBg, borderRadius: BorderRadius.circular(14)),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Text(code, style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900, letterSpacing: 1, color: palette.sheetFg)),
                        ),
                      ),
                      const SizedBox(width: 10),
                      FilledButton.icon(
                        style: FilledButton.styleFrom(backgroundColor: palette.accent, foregroundColor: palette.accentOnColor),
                        onPressed: () async {
                          await Clipboard.setData(const ClipboardData(text: code));
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Kode referral disalin!')));
                          }
                        },
                        icon: const Icon(Icons.copy_rounded, size: 16),
                        label: const Text('Salin', style: TextStyle(fontWeight: FontWeight.w800)),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class SupportPage extends StatefulWidget {
  final MoneykuStateData data;
  final VoidCallback onBack;
  final VoidCallback onRefresh;

  const SupportPage({super.key, required this.data, required this.onBack, required this.onRefresh});

  @override
  State<SupportPage> createState() => _SupportPageState();
}

class _SupportPageState extends State<SupportPage> {
  String _query = '';
  String _topic = 'all';

  static const _articles = [
    ('Mulai pakai', 'Cara mencatat transaksi dengan cepat & kalkulator numpad', 'Ketuk tombol + di dock bawah, masukkan nominal atau gunakan ÷ × untuk menghitung otomatis.'),
    ('Catat & transaksi', 'Batch transaksi satu kalimat & pindai struk OCR', 'Ketuk ikon menu (...) atau mikrofon di layar Catat untuk mencatat beberapa transaksi sekaligus.'),
    ('Dompet & saldo', 'Mengatur urutan dompet dan pengecualian total saldo', 'Buka tab Dompet lalu ketuk ikon filter di kanan atas untuk menyusun ulang atau menyembunyikan saldo dompet dari total.'),
  ];

  Future<void> _openNewTicket(MoneykuPalette palette) async {
    final subjCtrl = TextEditingController();
    final msgCtrl = TextEditingController();
    await showMoneykuSheet<void>(
      context: context,
      palette: palette,
      title: 'Tiket Baru',
      builder: (ctx) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: subjCtrl,
            style: TextStyle(color: palette.sheetFg),
            decoration: InputDecoration(
              labelText: 'Subjek',
              filled: true,
              fillColor: palette.sheetCard,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: msgCtrl,
            maxLines: 4,
            style: TextStyle(color: palette.sheetFg),
            decoration: InputDecoration(
              labelText: 'Jelaskan kendala atau ide Anda...',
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
              if (subjCtrl.text.trim().isEmpty) return;
              RustBridge.instance.call('create_ticket', {
                'subject': subjCtrl.text.trim(),
                'message': msgCtrl.text.trim(),
              });
              widget.onRefresh();
              Navigator.pop(ctx);
            },
            child: const Text('Kirim Tiket', style: TextStyle(fontWeight: FontWeight.w800)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = MoneykuPalette.fromSettings(widget.data.settings);
    final filtered = _articles
        .where((a) => _topic == 'all' || a.$1 == _topic)
        .where((a) => _query.isEmpty || '${a.$1} ${a.$2} ${a.$3}'.toLowerCase().contains(_query.toLowerCase()))
        .toList();

    return Container(
      color: palette.sheetBg,
      child: ListView(
        padding: EdgeInsets.fromLTRB(18, MediaQuery.of(context).padding.top + 8, 18, 120),
        children: [
          Row(
            children: [
              MoneykuCircleBtn(icon: Icons.arrow_back_rounded, bg: palette.sheetCard, fg: palette.sheetFg, onTap: widget.onBack),
              const SizedBox(width: 12),
              Expanded(child: Text('Bantuan', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: palette.sheetFg))),
            ],
          ),
          const SizedBox(height: 14),
          TextField(
            onChanged: (v) => setState(() => _query = v),
            style: TextStyle(color: palette.sheetFg),
            decoration: InputDecoration(
              prefixIcon: Icon(Icons.search_rounded, color: palette.sheetMute),
              hintText: 'Cari bantuan...',
              filled: true,
              fillColor: palette.sheetCard,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: BorderSide.none),
            ),
          ),
          const SizedBox(height: 10),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final t in ['all', 'Mulai pakai', 'Catat & transaksi', 'Dompet & saldo']) ...[
                  ChoiceChip(
                    label: Text(t == 'all' ? 'Semua' : t),
                    selected: _topic == t,
                    onSelected: (_) => setState(() => _topic = t),
                  ),
                  const SizedBox(width: 8),
                ],
              ],
            ),
          ),
          const SizedBox(height: 14),
          for (final a in filtered)
            Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(color: palette.sheetCard, borderRadius: BorderRadius.circular(18)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(a.$1, style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: palette.accent)),
                  const SizedBox(height: 3),
                  Text(a.$2, style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800, color: palette.sheetFg)),
                  const SizedBox(height: 4),
                  Text(a.$3, style: TextStyle(fontSize: 12.5, color: palette.sheetMute)),
                ],
              ),
            ),
          const SizedBox(height: 8),
          if (widget.data.tickets.isEmpty)
            Container(
              padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 18),
              decoration: BoxDecoration(color: palette.sheetCard, borderRadius: BorderRadius.circular(22)),
              child: Column(
                children: [
                  Icon(Icons.chat_bubble_outline_rounded, size: 38, color: palette.sheetMute),
                  const SizedBox(height: 8),
                  Text('Belum ada tiket', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: palette.sheetFg)),
                  const SizedBox(height: 4),
                  Text('Ada kendala atau ide? Kirim tiket bantuan di sini.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 13, color: palette.sheetMute)),
                ],
              ),
            )
          else
            for (final t in widget.data.tickets)
              Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(color: palette.sheetCard, borderRadius: BorderRadius.circular(18)),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(t['subject'].toString(), style: TextStyle(fontWeight: FontWeight.w800, color: palette.sheetFg)),
                        ),
                        Text(t['status'].toString(), style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: palette.posColor)),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(t['message'].toString(), style: TextStyle(fontSize: 12.5, color: palette.sheetMute)),
                  ],
                ),
              ),
          const SizedBox(height: 16),
          FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: palette.sheetFg,
              foregroundColor: palette.sheetBg,
              padding: const EdgeInsets.symmetric(vertical: 15),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
            ),
            onPressed: () => _openNewTicket(palette),
            icon: const Icon(Icons.add_rounded),
            label: const Text('Tiket baru', style: TextStyle(fontWeight: FontWeight.w800)),
          ),
        ],
      ),
    );
  }
}
