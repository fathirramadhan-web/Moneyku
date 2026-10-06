import 'package:material_ui/material_ui.dart';
import '../bridge/rust_bridge.dart';
import '../models/moneyku_models.dart';
import '../theme/glass_theme.dart';
import '../widgets/glass_charts.dart';
import '../widgets/tx_widgets.dart';

class WalletsPage extends StatefulWidget {
  final MoneykuStateData data;
  final String mode;
  final VoidCallback onRefresh;
  final ValueChanged<String?> onOpenCatat;
  final VoidCallback onOpenTransfer;
  final ValueChanged<String> onNavigate;

  const WalletsPage({
    super.key,
    required this.data,
    required this.mode,
    required this.onRefresh,
    required this.onOpenCatat,
    required this.onOpenTransfer,
    required this.onNavigate,
  });

  @override
  State<WalletsPage> createState() => _WalletsPageState();
}

class _WalletsPageState extends State<WalletsPage> {
  String? _selectedId;
  bool _flipped = false;

  @override
  void didUpdateWidget(covariant WalletsPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.mode != widget.mode) {
      _selectedId = null;
      _flipped = false;
    }
  }

  static const _presets = [
    ('Tunai', 'cash', '#16A34A', 'Rp'),
    ('BCA', 'bank', '#0369A1', 'BCA'),
    ('Mandiri', 'bank', '#1E3A8A', 'MDR'),
    ('BRI', 'bank', '#1D4ED8', 'BRI'),
    ('BNI', 'bank', '#EA580C', 'BNI'),
    ('BSI', 'bank', '#0D9488', 'BSI'),
    ('Bank Jago', 'bank', '#CA8A04', 'JGO'),
    ('GoPay', 'ewallet', '#0891B2', 'GO'),
    ('OVO', 'ewallet', '#6D28D9', 'OVO'),
    ('DANA', 'ewallet', '#0284C7', 'DNA'),
    ('ShopeePay', 'ewallet', '#DC2626', 'SP'),
    ('Kartu Kredit', 'credit_card', '#334155', 'CC'),
  ];

  static const _swatches = [
    '#00E599',
    '#10B981',
    '#0369A1',
    '#1D4ED8',
    '#F59E0B',
    '#7C3AED',
    '#9333EA',
    '#EF4444',
    '#06B6D4',
    '#EC4899',
  ];

  int _parseSignedAmount(String raw, {int fallback = 0}) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return fallback;
    final neg = trimmed.startsWith('-');
    final digits = int.tryParse(trimmed.replaceAll(RegExp(r'[^0-9]'), ''));
    if (digits == null) return fallback;
    return neg ? -digits : digits;
  }

  Future<void> _openAddWalletWizard(MoneykuPalette palette) async {
    int step = 1;
    String query = '';
    String kind = 'bank';
    String colorHex = '#0369A1';
    final nameCtrl = TextEditingController();
    final balCtrl = TextEditingController(text: '0');
    final limitCtrl = TextEditingController(text: '10000000');
    bool includeInTotal = true;

    await showMoneykuSheet<void>(
      context: context,
      palette: palette,
      title: step == 1 ? 'Tambah dompet' : 'Detail dompet',
      trailingBadge: '$step/2',
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) {
          if (step == 1) {
            final filtered = _presets
                .where((p) => query.isEmpty || p.$1.toLowerCase().contains(query.toLowerCase()))
                .toList();
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Dompet apa?', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: palette.sheetFg)),
                const SizedBox(height: 12),
                TextField(
                  onChanged: (v) => setS(() => query = v),
                  style: TextStyle(color: palette.sheetFg),
                  decoration: InputDecoration(
                    prefixIcon: Icon(Icons.search_rounded, color: palette.sheetMute),
                    hintText: 'Cari bank atau e-wallet',
                    filled: true,
                    fillColor: palette.sheetCard,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                  ),
                ),
                const SizedBox(height: 14),
                Text('Populer', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: palette.sheetMute)),
                const SizedBox(height: 10),
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3,
                    mainAxisSpacing: 10,
                    crossAxisSpacing: 10,
                    childAspectRatio: 0.95,
                  ),
                  itemCount: filtered.length + 1,
                  itemBuilder: (_, i) {
                    if (i == filtered.length) {
                      return InkWell(
                        onTap: () => setS(() {
                          nameCtrl.text = '';
                          kind = 'bank';
                          colorHex = '#10B981';
                          step = 2;
                        }),
                        borderRadius: BorderRadius.circular(18),
                        child: Container(
                          decoration: BoxDecoration(
                            color: palette.sheetCard,
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(color: palette.sheetMute.withValues(alpha: 0.3)),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.add_rounded, size: 28, color: palette.sheetFg),
                              const SizedBox(height: 6),
                              Text('Kustom', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: palette.sheetFg)),
                            ],
                          ),
                        ),
                      );
                    }
                    final p = filtered[i];
                    return InkWell(
                      onTap: () => setS(() {
                        nameCtrl.text = p.$1;
                        kind = p.$2;
                        colorHex = p.$3;
                        includeInTotal = p.$2 != 'credit_card';
                        step = 2;
                      }),
                      borderRadius: BorderRadius.circular(18),
                      child: Container(
                        decoration: BoxDecoration(
                          color: palette.sheetCard,
                          borderRadius: BorderRadius.circular(18),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                color: parseHexColor(p.$3),
                                borderRadius: BorderRadius.circular(13),
                              ),
                              child: Center(
                                child: Text(p.$4,
                                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 12)),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              p.$1,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: palette.sheetFg),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ],
            );
          }

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  TextButton.icon(
                    onPressed: () => setS(() => step = 1),
                    icon: const Icon(Icons.arrow_back_rounded, size: 17),
                    label: const Text('Ganti jenis'),
                  ),
                  const Spacer(),
                  Text('2/2', style: TextStyle(color: palette.sheetMute, fontWeight: FontWeight.w600)),
                ],
              ),
              const SizedBox(height: 6),
              TextField(
                controller: nameCtrl,
                style: TextStyle(color: palette.sheetFg),
                decoration: InputDecoration(
                  labelText: 'Nama Dompet',
                  filled: true,
                  fillColor: palette.sheetCard,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                ),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: kind,
                dropdownColor: palette.sheetBg,
                decoration: InputDecoration(
                  labelText: 'Tipe',
                  filled: true,
                  fillColor: palette.sheetCard,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                ),
                items: [
                  DropdownMenuItem(value: 'bank', child: Text('Bank', style: TextStyle(color: palette.sheetFg))),
                  DropdownMenuItem(value: 'ewallet', child: Text('E-Wallet', style: TextStyle(color: palette.sheetFg))),
                  DropdownMenuItem(value: 'cash', child: Text('Tunai', style: TextStyle(color: palette.sheetFg))),
                  DropdownMenuItem(value: 'credit_card', child: Text('Kartu Kredit', style: TextStyle(color: palette.sheetFg))),
                ],
                onChanged: (v) => setS(() => kind = v ?? 'bank'),
              ),
              const SizedBox(height: 14),
              Text('Warna', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: palette.sheetFg)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: _swatches.map((hex) {
                  final sel = hex == colorHex;
                  return GestureDetector(
                    onTap: () => setS(() => colorHex = hex),
                    child: Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: parseHexColor(hex),
                        border: sel ? Border.all(color: palette.sheetFg, width: 3) : null,
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: balCtrl,
                keyboardType: TextInputType.number,
                style: TextStyle(color: palette.sheetFg),
                decoration: InputDecoration(
                  labelText: 'Saldo Awal (Rp)',
                  helperText: 'Saldo hari ini. Transaksi lama tidak perlu dicatat ulang.',
                  filled: true,
                  fillColor: palette.sheetCard,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                ),
              ),
              if (kind == 'credit_card') ...[
                const SizedBox(height: 12),
                TextField(
                  controller: limitCtrl,
                  keyboardType: TextInputType.number,
                  style: TextStyle(color: palette.sheetFg),
                  decoration: InputDecoration(
                    labelText: 'Limit Kartu Kredit (Rp)',
                    filled: true,
                    fillColor: palette.sheetCard,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                  ),
                ),
              ],
              const SizedBox(height: 8),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                value: includeInTotal,
                onChanged: (v) => setS(() => includeInTotal = v),
                title: Text('Hitung di total saldo', style: TextStyle(color: palette.sheetFg, fontWeight: FontWeight.w600)),
              ),
              const SizedBox(height: 12),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: palette.accent,
                  foregroundColor: palette.accentOnColor,
                  padding: const EdgeInsets.symmetric(vertical: 15),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
                ),
                onPressed: () {
                  if (nameCtrl.text.trim().isEmpty) return;
                  final bal = _parseSignedAmount(balCtrl.text);
                  final limit = _parseSignedAmount(limitCtrl.text, fallback: 10000000);
                  final created = RustBridge.instance.call('create_wallet', {
                    'name': nameCtrl.text.trim(),
                    'kind': kind,
                    'balance': bal,
                    'color': colorHex,
                    'credit_limit': kind == 'credit_card' ? limit : null,
                    'mode': widget.mode,
                  });
                  if (!includeInTotal && kind != 'credit_card' && created['id'] != null) {
                    RustBridge.instance.call('toggle_wallet_exclude', {'id': created['id']});
                  }
                  widget.onRefresh();
                  Navigator.pop(ctx);
                },
                child: const Text('Simpan dompet', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _openKelolaDompet(MoneykuPalette palette, List<WalletItem> wallets) async {
    final ordered = List<WalletItem>.from(wallets);
    await showMoneykuSheet<void>(
      context: context,
      palette: palette,
      title: 'Kelola dompet',
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Urutan tumpukan · naik/turunkan posisi & atur visibilitas saldo',
                style: TextStyle(fontSize: 12.5, color: palette.sheetMute)),
            const SizedBox(height: 10),
            for (int i = 0; i < ordered.length; i++)
              Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(color: palette.sheetCard, borderRadius: BorderRadius.circular(16)),
                child: Row(
                  children: [
                    Container(
                      width: 12,
                      height: 12,
                      decoration: BoxDecoration(shape: BoxShape.circle, color: parseHexColor(ordered[i].color)),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(ordered[i].name, style: TextStyle(fontWeight: FontWeight.w700, color: palette.sheetFg)),
                          Text(fmtRp(ordered[i].balance), style: TextStyle(fontSize: 12, color: palette.sheetMute)),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.arrow_upward_rounded, size: 18),
                      onPressed: i == 0
                          ? null
                          : () {
                              setS(() {
                                final item = ordered.removeAt(i);
                                ordered.insert(i - 1, item);
                              });
                              RustBridge.instance.call('reorder_wallets', {'ids': ordered.map((w) => w.id).toList()});
                              widget.onRefresh();
                            },
                    ),
                    IconButton(
                      icon: const Icon(Icons.arrow_downward_rounded, size: 18),
                      onPressed: i == ordered.length - 1
                          ? null
                          : () {
                              setS(() {
                                final item = ordered.removeAt(i);
                                ordered.insert(i + 1, item);
                              });
                              RustBridge.instance.call('reorder_wallets', {'ids': ordered.map((w) => w.id).toList()});
                              widget.onRefresh();
                            },
                    ),
                    IconButton(
                      icon: Icon(
                        ordered[i].excludeFromBalance ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                        color: ordered[i].excludeFromBalance ? palette.sheetMute : palette.accent,
                      ),
                      onPressed: () {
                        RustBridge.instance.call('toggle_wallet_exclude', {'id': ordered[i].id});
                        widget.onRefresh();
                        Navigator.pop(ctx);
                      },
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 12),
            InkWell(
              onTap: () {
                Navigator.pop(ctx);
                widget.onNavigate('/budget');
              },
              borderRadius: BorderRadius.circular(18),
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(color: palette.sheetCard, borderRadius: BorderRadius.circular(18)),
                child: Row(
                  children: [
                    Icon(Icons.sell_outlined, color: palette.accent),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Kategori & limit', style: TextStyle(fontWeight: FontWeight.w700, color: palette.sheetFg)),
                          Text('Kelola di Anggaran > Kategori', style: TextStyle(fontSize: 12, color: palette.sheetMute)),
                        ],
                      ),
                    ),
                    Icon(Icons.north_east_rounded, size: 18, color: palette.sheetMute),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: palette.sheetFg,
                foregroundColor: palette.sheetBg,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
              ),
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Selesai', style: TextStyle(fontWeight: FontWeight.w800)),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openWalletOptions(MoneykuPalette palette, WalletItem w) async {
    final nameCtrl = TextEditingController(text: w.name);
    final balCtrl = TextEditingController(text: w.balance.toString());
    String? nameErr;
    await showMoneykuSheet<void>(
      context: context,
      palette: palette,
      title: 'Kelola · ${w.name}',
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: nameCtrl,
              onChanged: (_) {
                if (nameErr != null) setS(() => nameErr = null);
              },
              style: TextStyle(color: palette.sheetFg),
              decoration: InputDecoration(
                labelText: 'Nama Dompet',
                errorText: nameErr,
                filled: true,
                fillColor: palette.sheetCard,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: balCtrl,
              keyboardType: TextInputType.number,
              style: TextStyle(color: palette.sheetFg),
              decoration: InputDecoration(
                labelText: 'Sesuaikan Saldo (Rp)',
                filled: true,
                fillColor: palette.sheetCard,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(foregroundColor: GlassTokens.neg),
                    onPressed: () {
                      RustBridge.instance.call('delete_wallet', {'id': w.id});
                      widget.onRefresh();
                      Navigator.pop(ctx);
                    },
                    icon: const Icon(Icons.delete_outline_rounded, size: 18),
                    label: const Text('Hapus'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton(
                    style: FilledButton.styleFrom(backgroundColor: palette.accent, foregroundColor: palette.accentOnColor),
                    onPressed: () {
                      final cleanName = nameCtrl.text.trim();
                      if (cleanName.isEmpty) {
                        setS(() => nameErr = 'Nama dompet tidak boleh kosong');
                        return;
                      }
                      RustBridge.instance.call('update_wallet', {
                        'id': w.id,
                        'name': cleanName,
                        'balance': _parseSignedAmount(balCtrl.text, fallback: w.balance),
                      });
                      widget.onRefresh();
                      Navigator.pop(ctx);
                    },
                    child: const Text('Simpan', style: TextStyle(fontWeight: FontWeight.w800)),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = MoneykuPalette.fromSettings(widget.data.settings);
    final hidden = widget.data.settings['balance_hidden'] == true;
    final wallets = widget.data.wallets.where((w) => w.mode == widget.mode).toList();
    final selected = wallets.where((w) => w.id == _selectedId).firstOrNull ?? wallets.firstOrNull;
    final backWallet = wallets.length > 1 ? wallets.firstWhere((w) => w.id != selected?.id, orElse: () => wallets.first) : null;
    final total = wallets.where((w) => !w.excludeFromBalance).fold<int>(0, (a, w) => a + w.balance);

    final fullName = widget.data.settings['full_name']?.toString() ?? 'F';
    final initial = fullName.trim().isNotEmpty ? fullName.trim()[0].toUpperCase() : 'M';
    final ymNow = DateTime.now().toIso8601String().substring(0, 7);

    final wTxs = selected == null
        ? <TransactionItem>[]
        : widget.data.transactions
            .where((t) => t.approvalStatus == 'approved' && (t.walletId == selected.id || t.toWalletId == selected.id))
            .toList();

    final monthIn = selected == null
        ? 0
        : wTxs
            .where((t) =>
                t.date.startsWith(ymNow) &&
                ((t.txType == 'income' && t.walletId == selected.id) ||
                    (t.txType == 'transfer' && t.toWalletId == selected.id)))
            .fold<int>(0, (a, t) => a + t.amount);
    final monthOut = selected == null
        ? 0
        : wTxs
            .where((t) =>
                t.date.startsWith(ymNow) &&
                ((t.txType == 'expense' && t.walletId == selected.id) ||
                    (t.txType == 'transfer' && t.walletId == selected.id)))
            .fold<int>(0, (a, t) => a + t.amount + (t.txType == 'transfer' ? t.adminFee : 0));

    return MoneykuHeroBackdrop(
      palette: palette,
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(height: MediaQuery.of(context).padding.top + 8),

            // Top bar: Avatar, Kelola Dompet, + Tambah
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18),
              child: Row(
                children: [
                  InkWell(
                    onTap: () => widget.onNavigate('/profile'),
                    borderRadius: BorderRadius.circular(14),
                    child: Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(color: palette.accent, borderRadius: BorderRadius.circular(14)),
                      child: Center(
                        child: Text(initial, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: palette.accentOnColor)),
                      ),
                    ),
                  ),
                  const Spacer(),
                  MoneykuCircleBtn(
                    icon: Icons.tune_rounded,
                    bg: palette.heroSurface,
                    fg: palette.heroFg,
                    onTap: () => _openKelolaDompet(palette, wallets),
                  ),
                  const SizedBox(width: 8),
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: palette.heroSurface,
                      foregroundColor: palette.heroFg,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                    ),
                    onPressed: () => _openAddWalletWizard(palette),
                    icon: const Icon(Icons.add_rounded, size: 18),
                    label: const Text('Tambah', style: TextStyle(fontWeight: FontWeight.w700)),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // Wallet Count & Total Balance
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  InkWell(
                    onTap: () => _openKelolaDompet(palette, wallets),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text('${wallets.length} dompet · total saldo', style: TextStyle(fontSize: 13.5, color: palette.heroMute)),
                        const SizedBox(width: 4),
                        Icon(Icons.keyboard_arrow_down_rounded, size: 16, color: palette.heroMute),
                      ],
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    fmtRp(total, hidden: hidden),
                    style: TextStyle(fontSize: 34, fontWeight: FontWeight.w800, color: palette.heroFg, letterSpacing: -0.8),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 18),

            // Stacked Wallet Card (with tap-to-flip 30-day sparkline & quick switcher pills!)
            if (selected != null)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 18),
                child: Column(
                  children: [
                    Stack(
                      clipBehavior: Clip.none,
                      children: [
                        if (backWallet != null)
                          Positioned(
                            top: -12,
                            left: 14,
                            right: 14,
                            child: GestureDetector(
                              onTap: () => setState(() {
                                _selectedId = backWallet.id;
                                _flipped = false;
                              }),
                              child: Container(
                                height: 34,
                                decoration: BoxDecoration(
                                  color: parseHexColor(backWallet.color),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                              ),
                            ),
                          ),
                        GestureDetector(
                          onTap: () => setState(() => _flipped = !_flipped),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 220),
                            height: 205,
                            padding: const EdgeInsets.all(20),
                            decoration: BoxDecoration(
                              color: parseHexColor(selected.color),
                              borderRadius: BorderRadius.circular(26),
                              boxShadow: [
                                BoxShadow(
                                  color: parseHexColor(selected.color).withValues(alpha: 0.35),
                                  blurRadius: 20,
                                  offset: const Offset(0, 10),
                                ),
                              ],
                            ),
                            child: _flipped
                                ? Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Icon(walletKindIcon(selected.kind), color: Colors.white, size: 20),
                                          const SizedBox(width: 8),
                                          Text(selected.name,
                                              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 16)),
                                          const Spacer(),
                                          Text('Tap untuk balik', style: TextStyle(color: Colors.white.withValues(alpha: 0.75), fontSize: 11)),
                                        ],
                                      ),
                                      const SizedBox(height: 14),
                                      Text('Saldo 30 hari', style: TextStyle(color: Colors.white.withValues(alpha: 0.85), fontSize: 13)),
                                      const Spacer(),
                                      SparklineChart(
                                        color: Colors.white,
                                        height: 62,
                                        points: [
                                          selected.initialBalance.toDouble(),
                                          (selected.initialBalance + selected.balance) / 2,
                                          selected.balance * 0.94,
                                          selected.balance.toDouble(),
                                        ],
                                      ),
                                      const SizedBox(height: 8),
                                    ],
                                  )
                                : Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Icon(walletKindIcon(selected.kind), color: Colors.white, size: 20),
                                          const SizedBox(width: 8),
                                          Expanded(
                                            child: Text(selected.name,
                                                overflow: TextOverflow.ellipsis,
                                                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 16)),
                                          ),
                                          Text(walletKindLabel(selected.kind),
                                              style: TextStyle(color: Colors.white.withValues(alpha: 0.85), fontSize: 13, fontWeight: FontWeight.w600)),
                                        ],
                                      ),
                                      const SizedBox(height: 18),
                                      FittedBox(
                                        fit: BoxFit.scaleDown,
                                        alignment: Alignment.centerLeft,
                                        child: Text(
                                          fmtRp(selected.balance, hidden: hidden),
                                          style: const TextStyle(color: Colors.white, fontSize: 30, fontWeight: FontWeight.w800),
                                        ),
                                      ),
                                      const Spacer(),
                                      Row(
                                        children: [
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                Text('Masuk bulan ini', style: TextStyle(color: Colors.white.withValues(alpha: 0.8), fontSize: 11.5)),
                                                Text('+${fmtRp(monthIn, hidden: hidden)}',
                                                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 14)),
                                              ],
                                            ),
                                          ),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                Text('Keluar bulan ini', style: TextStyle(color: Colors.white.withValues(alpha: 0.8), fontSize: 11.5)),
                                                Text('-${fmtRp(monthOut, hidden: hidden)}',
                                                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 14)),
                                              ],
                                            ),
                                          ),
                                          InkWell(
                                            onTap: () => _openWalletOptions(palette, selected),
                                            borderRadius: BorderRadius.circular(999),
                                            child: Container(
                                              width: 42,
                                              height: 42,
                                              decoration: BoxDecoration(
                                                shape: BoxShape.circle,
                                                color: Colors.black.withValues(alpha: 0.16),
                                              ),
                                              child: const Icon(Icons.north_east_rounded, color: Colors.white, size: 20),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                          ),
                        ),
                      ],
                    ),
                    if (wallets.length > 1) ...[
                      const SizedBox(height: 12),
                      SizedBox(
                        height: 36,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          itemCount: wallets.length,
                          separatorBuilder: (_, _) => const SizedBox(width: 8),
                          itemBuilder: (_, i) {
                            final w = wallets[i];
                            final active = w.id == selected.id;
                            return MoneykuHeroChip(
                              label: w.name,
                              icon: active ? Icons.check_rounded : null,
                              selected: active,
                              palette: palette,
                              onTap: () => setState(() {
                                _selectedId = w.id;
                                _flipped = false;
                              }),
                            );
                          },
                        ),
                      ),
                    ],
                  ],
                ),
              ),

            const SizedBox(height: 18),

            // Elevated Sheet: Aktivitas [Wallet] + 4 Quick Action Circles
            MoneykuElevatedSheet(
              palette: palette,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          'Aktivitas ${selected?.name ?? 'Dompet'}',
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: palette.sheetFg),
                        ),
                      ),
                      InkWell(
                        onTap: () => widget.onNavigate('/transactions'),
                        child: Text('Lihat semua', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: palette.sheetMute)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _quickCircle(
                        icon: Icons.add_rounded,
                        label: 'Catat',
                        bg: palette.accent,
                        fg: palette.accentOnColor,
                        textFg: palette.sheetFg,
                        onTap: () => widget.onOpenCatat(selected?.id),
                      ),
                      _quickCircle(
                        icon: Icons.swap_horiz_rounded,
                        label: 'Transfer',
                        bg: palette.sheetCard,
                        fg: palette.sheetFg,
                        textFg: palette.sheetFg,
                        onTap: widget.onOpenTransfer,
                      ),
                      _quickCircle(
                        icon: Icons.repeat_rounded,
                        label: 'Rutin',
                        bg: palette.sheetCard,
                        fg: palette.sheetFg,
                        textFg: palette.sheetFg,
                        onTap: () => widget.onNavigate('/subscriptions'),
                      ),
                      _quickCircle(
                        icon: Icons.bar_chart_rounded,
                        label: 'Analitik',
                        bg: palette.sheetCard,
                        fg: palette.sheetFg,
                        textFg: palette.sheetFg,
                        onTap: () => widget.onNavigate('/reports'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  if (wTxs.isEmpty)
                    Container(
                      padding: const EdgeInsets.symmetric(vertical: 28),
                      decoration: BoxDecoration(color: palette.sheetCard, borderRadius: BorderRadius.circular(20)),
                      child: Column(
                        children: [
                          Icon(Icons.swap_horiz_rounded, size: 34, color: palette.sheetMute),
                          const SizedBox(height: 8),
                          Text('Belum ada aktivitas', style: TextStyle(fontWeight: FontWeight.w800, color: palette.sheetFg)),
                          const SizedBox(height: 4),
                          Text('Transaksi dompet ini akan muncul di sini.',
                              style: TextStyle(fontSize: 12.5, color: palette.sheetMute)),
                        ],
                      ),
                    )
                  else
                    for (final tx in wTxs.take(15))
                      TransactionRowTile(
                        tx: tx,
                        data: widget.data,
                        palette: palette,
                        hidden: hidden,
                        onTap: () => showTransactionDetailSheet(
                          context: context,
                          tx: tx,
                          data: widget.data,
                          palette: palette,
                          onRefresh: widget.onRefresh,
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

  Widget _quickCircle({
    required IconData icon,
    required String label,
    required Color bg,
    required Color fg,
    required Color textFg,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Column(
        children: [
          Container(
            width: 54,
            height: 54,
            decoration: BoxDecoration(shape: BoxShape.circle, color: bg),
            child: Icon(icon, color: fg, size: 24),
          ),
          const SizedBox(height: 6),
          Text(label, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: textFg)),
        ],
      ),
    );
  }
}
