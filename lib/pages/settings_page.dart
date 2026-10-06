import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../bridge/rust_bridge.dart';
import '../models/moneyku_models.dart';
import '../theme/glass_theme.dart';

class SettingsPage extends StatefulWidget {
  final MoneykuStateData data;
  final VoidCallback onBack;
  final VoidCallback onRefresh;
  final VoidCallback onLockNow;
  final ValueChanged<String> onNavigate;
  final VoidCallback? onResetAll;

  const SettingsPage({
    super.key,
    required this.data,
    required this.onBack,
    required this.onRefresh,
    required this.onLockNow,
    required this.onNavigate,
    this.onResetAll,
  });

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  late TextEditingController _nameCtrl;
  late TextEditingController _emailCtrl;
  late TextEditingController _paydayCtrl;
  late TextEditingController _pinCtrl;

  @override
  void initState() {
    super.initState();
    final s = widget.data.settings;
    _nameCtrl = TextEditingController(text: s['full_name']?.toString() ?? '');
    _emailCtrl = TextEditingController(text: s['email']?.toString() ?? '');
    _paydayCtrl = TextEditingController(text: (s['payday'] ?? 25).toString());
    _pinCtrl = TextEditingController(text: s['pin_code']?.toString() ?? '123456');
  }

  @override
  void didUpdateWidget(covariant SettingsPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.data.settings != widget.data.settings) {
      final s = widget.data.settings;
      _nameCtrl.text = s['full_name']?.toString() ?? '';
      _emailCtrl.text = s['email']?.toString() ?? '';
      _paydayCtrl.text = (s['payday'] ?? 25).toString();
      _pinCtrl.text = s['pin_code']?.toString() ?? '123456';
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _paydayCtrl.dispose();
    _pinCtrl.dispose();
    super.dispose();
  }

  void _updateSetting(Map<String, dynamic> patch) {
    final next = Map<String, dynamic>.from(widget.data.settings)..addAll(patch);
    RustBridge.instance.call('update_settings', next);
    widget.onRefresh();
  }

  Future<void> _editAccountSheet(MoneykuPalette palette) async {
    await showMoneykuSheet<void>(
      context: context,
      palette: palette,
      title: 'Profil & Data Diri',
      builder: (ctx) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: _nameCtrl,
            style: TextStyle(color: palette.sheetFg),
            decoration: InputDecoration(
              labelText: 'Nama Lengkap',
              filled: true,
              fillColor: palette.sheetCard,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _emailCtrl,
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
            style: FilledButton.styleFrom(
              backgroundColor: palette.accent,
              foregroundColor: palette.accentOnColor,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
            ),
            onPressed: () {
              _updateSetting({'full_name': _nameCtrl.text.trim(), 'email': _emailCtrl.text.trim()});
              Navigator.pop(ctx);
            },
            child: const Text('Simpan Profil', style: TextStyle(fontWeight: FontWeight.w800)),
          ),
        ],
      ),
    );
  }

  Future<void> _openPinSheet(MoneykuPalette palette) async {
    bool pinEnabled = widget.data.settings['pin_enabled'] == true;
    String? pinError;
    await showMoneykuSheet<void>(
      context: context,
      palette: palette,
      title: 'Keamanan PIN',
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) {
          bool validateAndSave() {
            final code = _pinCtrl.text.trim();
            if (pinEnabled && !RegExp(r'^\d{4,6}$').hasMatch(code)) {
              setS(() => pinError = 'PIN harus terdiri dari 4–6 digit angka.');
              return false;
            }
            _updateSetting({
              'pin_enabled': pinEnabled,
              'pin_code': code.isEmpty ? '123456' : code,
            });
            return true;
          }

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                value: pinEnabled,
                onChanged: (v) => setS(() {
                  pinEnabled = v;
                  pinError = null;
                }),
                title: Text('Aktifkan Kunci PIN', style: TextStyle(fontWeight: FontWeight.w700, color: palette.sheetFg)),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _pinCtrl,
                keyboardType: TextInputType.number,
                obscureText: true,
                maxLength: 6,
                onChanged: (_) {
                  if (pinError != null) setS(() => pinError = null);
                },
                style: TextStyle(color: palette.sheetFg),
                decoration: InputDecoration(
                  labelText: 'Kode PIN (4–6 digit)',
                  errorText: pinError,
                  counterText: '',
                  filled: true,
                  fillColor: palette.sheetCard,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  if (pinEnabled)
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () {
                          if (!validateAndSave()) return;
                          Navigator.pop(ctx);
                          widget.onLockNow();
                        },
                        child: const Text('Kunci Sekarang'),
                      ),
                    ),
                  if (pinEnabled) const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton(
                      style: FilledButton.styleFrom(backgroundColor: palette.accent, foregroundColor: palette.accentOnColor),
                      onPressed: () {
                        if (!validateAndSave()) return;
                        Navigator.pop(ctx);
                      },
                      child: const Text('Simpan PIN', style: TextStyle(fontWeight: FontWeight.w800)),
                    ),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.data.settings;
    final palette = MoneykuPalette.fromSettings(s);
    final displayMode = s['display_mode']?.toString() ?? 'dua_warna';
    final accentTheme = s['accent_theme']?.toString() ?? 'mint';
    final tickerEnabled = s['ticker_enabled'] != false;
    final tickerMarquee = s['ticker_marquee'] != false;
    final navbarGlass = s['navbar_glass'] == true;
    final showNoSpend = s['show_no_spend_card'] != false;
    final showHint = s['show_balance_hint'] != false;
    final titleFirst = s['title_first'] == true;
    final pinEnabled = s['pin_enabled'] == true;

    return Container(
      color: palette.sheetBg,
      child: ListView(
        padding: EdgeInsets.fromLTRB(18, MediaQuery.of(context).padding.top + 8, 18, 120),
        children: [
          Row(
            children: [
              MoneykuCircleBtn(
                icon: Icons.arrow_back_rounded,
                bg: palette.sheetCard,
                fg: palette.sheetFg,
                onTap: widget.onBack,
              ),
              const SizedBox(width: 12),
              Text('Pengaturan', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: palette.sheetFg)),
            ],
          ),
          const SizedBox(height: 16),

          // Pro Active Banner
          InkWell(
            onTap: () => widget.onNavigate('/billing'),
            borderRadius: BorderRadius.circular(22),
            child: Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: const Color(0xFF0A1715),
                borderRadius: BorderRadius.circular(22),
              ),
              child: Row(
                children: [
                  Icon(Icons.workspace_premium_rounded, color: palette.accent, size: 30),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Moneyku ${s['plan'] ?? 'Pro'} aktif',
                            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 16)),
                        const SizedBox(height: 2),
                        const Text('Semua fitur Personal, Couple, Bisnis & Moku AI terbuka',
                            style: TextStyle(color: Color(0xFF9BB0AB), fontSize: 12)),
                      ],
                    ),
                  ),
                  const Icon(Icons.chevron_right_rounded, color: Colors.white70),
                ],
              ),
            ),
          ),

          const SizedBox(height: 18),
          _secHeader(palette, 'Akun'),
          const SizedBox(height: 8),
          Material(
            color: palette.sheetCard,
            borderRadius: BorderRadius.circular(22),
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                ListTile(
                  leading: Icon(Icons.person_outline_rounded, color: palette.sheetFg),
                  title: Text('Profil & data diri', style: TextStyle(fontWeight: FontWeight.w700, color: palette.sheetFg)),
                  subtitle: Text(s['full_name']?.toString() ?? '', style: TextStyle(color: palette.sheetMute)),
                  trailing: Icon(Icons.chevron_right_rounded, color: palette.sheetMute),
                  onTap: () => _editAccountSheet(palette),
                ),
                Divider(height: 1, color: palette.sheetLine),
                ListTile(
                  leading: Icon(Icons.mail_outline_rounded, color: palette.sheetFg),
                  title: Text('Email', style: TextStyle(fontWeight: FontWeight.w700, color: palette.sheetFg)),
                  subtitle: Text(s['email']?.toString() ?? '', style: TextStyle(color: palette.sheetMute)),
                  trailing: Icon(Icons.chevron_right_rounded, color: palette.sheetMute),
                  onTap: () => _editAccountSheet(palette),
                ),
                Divider(height: 1, color: palette.sheetLine),
                ListTile(
                  leading: Icon(Icons.receipt_long_outlined, color: palette.sheetFg),
                  title: Text('Riwayat Pembayaran', style: TextStyle(fontWeight: FontWeight.w700, color: palette.sheetFg)),
                  trailing: Icon(Icons.chevron_right_rounded, color: palette.sheetMute),
                  onTap: () => widget.onNavigate('/billing'),
                ),
              ],
            ),
          ),

          const SizedBox(height: 18),
          _secHeader(palette, 'Tampilan'),
          const SizedBox(height: 8),
          Material(
            color: palette.sheetCard,
            borderRadius: BorderRadius.circular(22),
            clipBehavior: Clip.antiAlias,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Icon(Icons.dark_mode_outlined, color: palette.sheetFg),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Mode tampilan', style: TextStyle(fontWeight: FontWeight.w700, color: palette.sheetFg)),
                            Text('Ringkasan gelap, isi terang', style: TextStyle(fontSize: 12, color: palette.sheetMute)),
                          ],
                        ),
                      ),
                    ],
                  ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    _modePreview(palette, 'terang', 'Terang', Colors.white, Colors.white, displayMode == 'terang'),
                    const SizedBox(width: 8),
                    _modePreview(palette, 'dua_warna', 'Dua warna', const Color(0xFF071311), Colors.white, displayMode == 'dua_warna'),
                    const SizedBox(width: 8),
                    _modePreview(palette, 'gelap', 'Gelap', const Color(0xFF071311), const Color(0xFF152723), displayMode == 'gelap'),
                  ],
                ),
                const SizedBox(height: 16),
                Text('Tema Aksen', style: TextStyle(fontWeight: FontWeight.w700, color: palette.sheetFg)),
                const SizedBox(height: 8),
                MoneykuSegmentedPill(
                  items: const [('mint', 'Mint'), ('ocean', 'Ocean'), ('amber', 'Amber'), ('violet', 'Violet')],
                  value: accentTheme,
                  onChanged: (v) => _updateSetting({'accent_theme': v}),
                ),
                const SizedBox(height: 12),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  value: titleFirst,
                  onChanged: (v) => _updateSetting({'title_first': v}),
                  title: Text('Mulai dari judul', style: TextStyle(fontWeight: FontWeight.w700, color: palette.sheetFg)),
                  subtitle: Text('Isi judul dan kategori sebelum nominal.', style: TextStyle(fontSize: 12, color: palette.sheetMute)),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  value: tickerEnabled,
                  onChanged: (v) => _updateSetting({'ticker_enabled': v}),
                  title: Text('Ticker harga pasar', style: TextStyle(fontWeight: FontWeight.w700, color: palette.sheetFg)),
                  subtitle: Text('Kurs valas, emas, dan kripto di Beranda.', style: TextStyle(fontSize: 12, color: palette.sheetMute)),
                ),
                Text('Gerak ticker', style: TextStyle(fontWeight: FontWeight.w700, color: palette.sheetFg)),
                const SizedBox(height: 8),
                MoneykuSegmentedPill(
                  items: const [('run', 'Jalan terus'), ('stop', 'Diam')],
                  value: tickerMarquee ? 'run' : 'stop',
                  onChanged: (v) => _updateSetting({'ticker_marquee': v == 'run'}),
                ),
                const SizedBox(height: 12),
                Text('Gaya navbar', style: TextStyle(fontWeight: FontWeight.w700, color: palette.sheetFg)),
                const SizedBox(height: 8),
                MoneykuSegmentedPill(
                  items: const [('default', 'Default'), ('glass', 'Kaca')],
                  value: navbarGlass ? 'glass' : 'default',
                  onChanged: (v) => _updateSetting({'navbar_glass': v == 'glass'}),
                ),
                const SizedBox(height: 8),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  value: showNoSpend,
                  onChanged: (v) => _updateSetting({'show_no_spend_card': v}),
                  title: Text('Kartu Tanpa Belanja', style: TextStyle(fontWeight: FontWeight.w700, color: palette.sheetFg)),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  value: showHint,
                  onChanged: (v) => _updateSetting({'show_balance_hint': v}),
                  title: Text('Penjelasan saldo di Beranda', style: TextStyle(fontWeight: FontWeight.w700, color: palette.sheetFg)),
                ),
              ],
            ),
            ),
          ),

          const SizedBox(height: 18),
          _secHeader(palette, 'Keuangan & Keamanan'),
          const SizedBox(height: 8),
          Material(
            color: palette.sheetCard,
            borderRadius: BorderRadius.circular(22),
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                ListTile(
                  leading: Icon(Icons.lock_outline_rounded, color: palette.sheetFg),
                  title: Text('PIN Aplikasi', style: TextStyle(fontWeight: FontWeight.w700, color: palette.sheetFg)),
                  subtitle: Text(pinEnabled ? 'Aktif' : 'Nonaktif', style: TextStyle(color: palette.sheetMute)),
                  trailing: Icon(Icons.chevron_right_rounded, color: palette.sheetMute),
                  onTap: () => _openPinSheet(palette),
                ),
                Divider(height: 1, color: palette.sheetLine),
                ListTile(
                  leading: Icon(Icons.download_rounded, color: palette.sheetFg),
                  title: Text('Ekspor CSV', style: TextStyle(fontWeight: FontWeight.w700, color: palette.sheetFg)),
                  onTap: () async {
                    final messenger = ScaffoldMessenger.of(context);
                    final res = RustBridge.instance.call('export_csv');
                    await Clipboard.setData(ClipboardData(text: res['csv']?.toString() ?? ''));
                    if (mounted) {
                      messenger.showSnackBar(
                        const SnackBar(content: Text('CSV disalin ke papan klip')),
                      );
                    }
                  },
                ),
                Divider(height: 1, color: palette.sheetLine),
                ListTile(
                  leading: const Icon(Icons.delete_sweep_rounded, color: GlassTokens.neg),
                  title: const Text('Hapus Semua Data', style: TextStyle(fontWeight: FontWeight.w700, color: GlassTokens.neg)),
                  onTap: () async {
                    final messenger = ScaffoldMessenger.of(context);
                    final confirmed = await showDialog<bool>(
                      context: context,
                      builder: (ctx) => AlertDialog(
                        backgroundColor: palette.sheetBg,
                        title: Text(
                          'Hapus Semua Data?',
                          style: TextStyle(color: palette.sheetFg, fontWeight: FontWeight.w800),
                        ),
                        content: Text(
                          'Seluruh dompet, transaksi, target, hutang, aset, dan streak akan dikosongkan permanen.',
                          style: TextStyle(color: palette.sheetMute),
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.of(ctx).pop(false),
                            child: Text('Batal', style: TextStyle(color: palette.sheetMute)),
                          ),
                          TextButton(
                            onPressed: () => Navigator.of(ctx).pop(true),
                            child: const Text(
                              'Hapus',
                              style: TextStyle(color: GlassTokens.neg, fontWeight: FontWeight.w800),
                            ),
                          ),
                        ],
                      ),
                    );
                    if (confirmed != true || !mounted) return;
                    RustBridge.instance.call('reset_db');
                    if (widget.onResetAll != null) {
                      widget.onResetAll!();
                    } else {
                      widget.onRefresh();
                    }
                    messenger.showSnackBar(
                      const SnackBar(content: Text('Semua data berhasil dikosongkan')),
                    );
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _secHeader(MoneykuPalette palette, String text) {
    return Text(text, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: palette.sheetMute));
  }

  Widget _modePreview(
    MoneykuPalette palette,
    String key,
    String label,
    Color topColor,
    Color bottomColor,
    bool selected,
  ) {
    return Expanded(
      child: GestureDetector(
        onTap: () => _updateSetting({
          'display_mode': key,
          'theme': key == 'terang' ? 'glass-light' : 'glass-dark',
        }),
        child: Column(
          children: [
            Container(
              height: 74,
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: topColor,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: selected ? palette.sheetFg : palette.sheetLine,
                  width: selected ? 2.5 : 1,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 26,
                    height: 5,
                    decoration: BoxDecoration(color: palette.accent, borderRadius: BorderRadius.circular(999)),
                  ),
                  const Spacer(),
                  Container(
                    height: 36,
                    decoration: BoxDecoration(
                      color: bottomColor,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.black.withValues(alpha: 0.08)),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                color: selected ? palette.sheetFg : palette.sheetMute,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
