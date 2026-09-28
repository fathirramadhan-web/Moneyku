import 'package:material_ui/material_ui.dart';
import '../bridge/rust_bridge.dart';
import '../models/moneyku_models.dart';
import '../theme/glass_theme.dart';

class SubscriptionsPage extends StatefulWidget {
  final MoneykuStateData data;
  final String mode;
  final VoidCallback onBack;
  final VoidCallback onRefresh;

  const SubscriptionsPage({
    super.key,
    required this.data,
    required this.mode,
    required this.onBack,
    required this.onRefresh,
  });

  @override
  State<SubscriptionsPage> createState() => _SubscriptionsPageState();
}

class _SubscriptionsPageState extends State<SubscriptionsPage> {
  String _tab = 'all';

  int _parseAmount(String raw) => int.tryParse(raw.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;

  List<WalletItem> _modeWallets() => widget.data.wallets.where((w) => w.mode == widget.mode).toList();

  Future<void> _openAddChoice(MoneykuPalette palette) async {
    await showMoneykuSheet<void>(
      context: context,
      palette: palette,
      title: 'Tambah',
      builder: (ctx) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Material(
            color: palette.sheetCard,
            borderRadius: BorderRadius.circular(20),
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                _choiceTile(palette, Icons.repeat_rounded, 'Rutin', 'Langganan, tagihan, gaji', () {
                  Navigator.pop(ctx);
                  _openAddRecurring(palette, 'expense');
                }),
                Divider(height: 1, color: palette.sheetLine),
                _choiceTile(palette, Icons.credit_card_rounded, 'Cicilan kartu kredit', 'Masuk ke tagihan kartu', () {
                  Navigator.pop(ctx);
                  _openAddInstallment(palette);
                }),
                Divider(height: 1, color: palette.sheetLine),
                _choiceTile(palette, Icons.account_balance_rounded, 'Pinjaman bank', 'KPR, kendaraan, KTA. Hitung dulu, lalu simpan.', () {
                  Navigator.pop(ctx);
                  _openLoanSimulator(palette);
                }),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _choiceTile(MoneykuPalette palette, IconData icon, String title, String sub, VoidCallback onTap) {
    return ListTile(
      onTap: onTap,
      leading: Icon(icon, color: palette.sheetFg),
      title: Text(title, style: TextStyle(fontWeight: FontWeight.w800, color: palette.sheetFg)),
      subtitle: Text(sub, style: TextStyle(fontSize: 12.5, color: palette.sheetMute)),
    );
  }

  Future<void> _openAddRecurring(MoneykuPalette palette, String defaultType) async {
    final nameCtrl = TextEditingController();
    final amtCtrl = TextEditingController();
    final wallets = _modeWallets();
    String? walletId = wallets.isNotEmpty ? wallets.first.id : null;
    String txType = defaultType;
    String? err;
    await showMoneykuSheet<void>(
      context: context,
      palette: palette,
      title: 'Tambah Transaksi Rutin',
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            MoneykuSegmentedPill(
              items: const [('expense', 'Pengeluaran'), ('income', 'Pemasukan')],
              value: txType,
              onChanged: (v) => setS(() => txType = v),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: nameCtrl,
              style: TextStyle(color: palette.sheetFg),
              decoration: InputDecoration(
                labelText: 'Nama Tagihan / Gaji',
                filled: true,
                fillColor: palette.sheetCard,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: amtCtrl,
              keyboardType: TextInputType.number,
              style: TextStyle(color: palette.sheetFg),
              decoration: InputDecoration(
                labelText: 'Nominal Bulanan (Rp)',
                filled: true,
                fillColor: palette.sheetCard,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
              ),
            ),
            if (wallets.isNotEmpty) ...[
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  for (final w in wallets)
                    ChoiceChip(
                      label: Text(w.name),
                      selected: walletId == w.id,
                      onSelected: (_) => setS(() => walletId = w.id),
                    ),
                ],
              ),
            ],
            if (err != null) ...[
              const SizedBox(height: 8),
              Text(err!, style: const TextStyle(color: GlassTokens.neg, fontSize: 12.5, fontWeight: FontWeight.w600)),
            ],
            const SizedBox(height: 14),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: palette.accent,
                foregroundColor: palette.accentOnColor,
                padding: const EdgeInsets.symmetric(vertical: 15),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
              ),
              onPressed: () {
                final name = nameCtrl.text.trim();
                final amt = _parseAmount(amtCtrl.text);
                if (name.isEmpty || amt <= 0) {
                  setS(() => err = 'Isi nama dan nominal lebih dari Rp 0');
                  return;
                }
                RustBridge.instance.call('create_recurring', {
                  'name': name,
                  'amount': amt,
                  'tx_type': txType,
                  'frequency': 'monthly',
                  'next_date': DateTime.now().toIso8601String().substring(0, 10),
                  'wallet_id': ?walletId,
                  'mode': widget.mode,
                });
                widget.onRefresh();
                Navigator.pop(ctx);
              },
              child: const Text('Simpan Rutin', style: TextStyle(fontWeight: FontWeight.w800)),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openAddInstallment(MoneykuPalette palette) async {
    final nameCtrl = TextEditingController();
    final amtCtrl = TextEditingController();
    final monCtrl = TextEditingController(text: '12');
    final wallets = _modeWallets();
    final preferred = wallets.where((w) => w.kind == 'credit_card').firstOrNull ?? wallets.firstOrNull;
    String? walletId = preferred?.id;
    String? err;
    await showMoneykuSheet<void>(
      context: context,
      palette: palette,
      title: 'Cicilan Kartu Kredit',
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: nameCtrl,
              style: TextStyle(color: palette.sheetFg),
              decoration: InputDecoration(
                labelText: 'Nama Barang / Tagihan',
                filled: true,
                fillColor: palette.sheetCard,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: amtCtrl,
              keyboardType: TextInputType.number,
              style: TextStyle(color: palette.sheetFg),
              decoration: InputDecoration(
                labelText: 'Total Pokok (Rp)',
                filled: true,
                fillColor: palette.sheetCard,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: monCtrl,
              keyboardType: TextInputType.number,
              style: TextStyle(color: palette.sheetFg),
              decoration: InputDecoration(
                labelText: 'Tenor (bulan)',
                filled: true,
                fillColor: palette.sheetCard,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
              ),
            ),
            if (wallets.isNotEmpty) ...[
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  for (final w in wallets)
                    ChoiceChip(
                      label: Text(w.name),
                      selected: walletId == w.id,
                      onSelected: (_) => setS(() => walletId = w.id),
                    ),
                ],
              ),
            ],
            if (err != null) ...[
              const SizedBox(height: 8),
              Text(err!, style: const TextStyle(color: GlassTokens.neg, fontSize: 12.5, fontWeight: FontWeight.w600)),
            ],
            const SizedBox(height: 14),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: palette.accent,
                foregroundColor: palette.accentOnColor,
                padding: const EdgeInsets.symmetric(vertical: 15),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
              ),
              onPressed: () {
                final name = nameCtrl.text.trim();
                final amt = _parseAmount(amtCtrl.text);
                final months = _parseAmount(monCtrl.text);
                if (name.isEmpty || amt <= 0 || months <= 0) {
                  setS(() => err = 'Isi nama, total pokok, dan tenor lebih dari 0');
                  return;
                }
                RustBridge.instance.call('create_installment', {
                  'name': name,
                  'total_amount': amt,
                  'total_months': months,
                  'wallet_id': ?walletId,
                  'mode': widget.mode,
                });
                widget.onRefresh();
                Navigator.pop(ctx);
              },
              child: const Text('Simpan Cicilan', style: TextStyle(fontWeight: FontWeight.w800)),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openLoanSimulator(MoneykuPalette palette) async {
    final nameCtrl = TextEditingController(text: 'KTA / Pinjaman');
    final principalCtrl = TextEditingController(text: '24000000');
    final rateCtrl = TextEditingController(text: '8');
    final monthsCtrl = TextEditingController(text: '24');
    await showMoneykuSheet<void>(
      context: context,
      palette: palette,
      title: 'Simulasi Pinjaman Bank',
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) {
          final p = int.tryParse(principalCtrl.text) ?? 0;
          final r = double.tryParse(rateCtrl.text) ?? 0;
          final m = (int.tryParse(monthsCtrl.text) ?? 12).clamp(1, 360);
          final totalInterest = (p * (r / 100.0) * (m / 12.0)).round();
          final totalRepay = p + totalInterest;
          final perMonth = totalRepay ~/ m;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                controller: nameCtrl,
                style: TextStyle(color: palette.sheetFg),
                decoration: InputDecoration(
                  labelText: 'Nama Pinjaman',
                  filled: true,
                  fillColor: palette.sheetCard,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: principalCtrl,
                keyboardType: TextInputType.number,
                onChanged: (_) => setS(() {}),
                style: TextStyle(color: palette.sheetFg),
                decoration: InputDecoration(
                  labelText: 'Pokok Pinjaman (Rp)',
                  filled: true,
                  fillColor: palette.sheetCard,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: rateCtrl,
                      keyboardType: TextInputType.number,
                      onChanged: (_) => setS(() {}),
                      style: TextStyle(color: palette.sheetFg),
                      decoration: InputDecoration(
                        labelText: 'Bunga Flat %/thn',
                        filled: true,
                        fillColor: palette.sheetCard,
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: monthsCtrl,
                      keyboardType: TextInputType.number,
                      onChanged: (_) => setS(() {}),
                      style: TextStyle(color: palette.sheetFg),
                      decoration: InputDecoration(
                        labelText: 'Tenor (bulan)',
                        filled: true,
                        fillColor: palette.sheetCard,
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(color: palette.sheetCard, borderRadius: BorderRadius.circular(16)),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Estimasi Cicilan / Bulan', style: TextStyle(fontSize: 12, color: palette.sheetMute)),
                    Text(fmtRp(perMonth), style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: palette.sheetFg)),
                    Text('Total pengembalian: ${fmtRp(totalRepay)} (Bunga ${fmtRp(totalInterest)})',
                        style: TextStyle(fontSize: 12, color: palette.sheetMute)),
                  ],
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
                  final name = nameCtrl.text.trim();
                  if (name.isEmpty || totalRepay <= 0) return;
                  final wallets = _modeWallets();
                  final preferred = wallets.firstOrNull;
                  RustBridge.instance.call('create_installment', {
                    'name': name,
                    'total_amount': totalRepay,
                    'total_months': m,
                    'wallet_id': ?preferred?.id,
                    'mode': widget.mode,
                  });
                  widget.onRefresh();
                  Navigator.pop(ctx);
                },
                child: const Text('Simpan ke Cicilan', style: TextStyle(fontWeight: FontWeight.w800)),
              ),
            ],
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = MoneykuPalette.fromSettings(widget.data.settings);
    final hidden = widget.data.settings['balance_hidden'] == true;
    final recs = widget.data.recurrings.where((r) => r['mode'] == widget.mode).toList();
    final insts = widget.data.installments
        .where((i) => (i['mode']?.toString() ?? 'personal') == widget.mode)
        .toList();
    final activeInsts = insts.where((i) {
      final paid = (i['paid_months'] as num?)?.toInt() ?? 0;
      final totalM = (i['total_months'] as num?)?.toInt() ?? 1;
      return i['status'] != 'completed' && paid < totalM;
    }).toList();

    final outMonthly = recs
            .where((r) => r['is_active'] == true && r['tx_type'] == 'expense')
            .fold<int>(0, (a, r) => a + (r['amount'] as num).toInt()) +
        activeInsts.fold<int>(0, (a, i) => a + (i['monthly_amount'] as num).toInt());
    final activeCount = recs.where((r) => r['is_active'] == true).length + activeInsts.length;

    final shownRecs = recs.where((r) {
      if (_tab == 'income') return r['tx_type'] == 'income';
      if (_tab == 'expense') return r['tx_type'] == 'expense';
      if (_tab == 'installment') return false;
      return true;
    }).toList();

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
                  MoneykuCircleBtn(icon: Icons.arrow_back_rounded, bg: palette.heroSurface, fg: palette.heroFg, onTap: widget.onBack),
                  Expanded(
                    child: Text('Rutin & Cicilan',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: palette.heroFg)),
                  ),
                  MoneykuCircleBtn(
                    icon: Icons.add_rounded,
                    bg: palette.heroSurface,
                    fg: palette.heroFg,
                    onTap: () => _openAddChoice(palette),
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
                  Text('Keluar rutin bulan ini', style: TextStyle(fontSize: 13.5, color: palette.heroMute)),
                  const SizedBox(height: 4),
                  Text(fmtRp(outMonthly, hidden: hidden),
                      style: TextStyle(fontSize: 34, fontWeight: FontWeight.w800, color: palette.heroFg)),
                  Text('$activeCount tagihan · ${fmtRp(outMonthly * 12, hidden: hidden)} per tahun',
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
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        for (final f in [
                          ['all', 'Semua · ${recs.length + insts.length}'],
                          ['income', 'Pemasukan'],
                          ['expense', 'Pengeluaran'],
                          ['installment', 'Cicilan · ${insts.length}'],
                        ]) ...[
                          InkWell(
                            onTap: () => setState(() => _tab = f[0]),
                            borderRadius: BorderRadius.circular(999),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
                              decoration: BoxDecoration(
                                color: _tab == f[0] ? palette.sheetFg : palette.sheetCard,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                f[1],
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: _tab == f[0] ? palette.sheetBg : palette.sheetMute,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  if (shownRecs.isEmpty && (_tab != 'installment' && _tab != 'all' || insts.isEmpty))
                    Container(
                      padding: const EdgeInsets.symmetric(vertical: 34, horizontal: 16),
                      decoration: BoxDecoration(color: palette.sheetCard, borderRadius: BorderRadius.circular(22)),
                      child: Column(
                        children: [
                          Icon(Icons.repeat_rounded, size: 42, color: GlassTokens.amber),
                          const SizedBox(height: 10),
                          Text('Tidak ada data', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: palette.sheetFg)),
                          const SizedBox(height: 4),
                          Text('Tambahkan pemasukan atau pengeluaran rutin pertama Anda',
                              textAlign: TextAlign.center,
                              style: TextStyle(fontSize: 13, color: palette.sheetMute)),
                          const SizedBox(height: 14),
                          FilledButton(
                            style: FilledButton.styleFrom(
                              backgroundColor: palette.sheetFg,
                              foregroundColor: palette.sheetBg,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
                            ),
                            onPressed: () => _openAddChoice(palette),
                            child: const Text('+ Tambah', style: TextStyle(fontWeight: FontWeight.w800)),
                          ),
                        ],
                      ),
                    ),
                  for (final r in shownRecs)
                    Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(color: palette.sheetCard, borderRadius: BorderRadius.circular(18)),
                      child: Row(
                        children: [
                          CircleAvatar(
                            backgroundColor: palette.accent.withValues(alpha: 0.16),
                            child: Icon(Icons.repeat_rounded, color: palette.accent, size: 19),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(r['name'].toString(), style: TextStyle(fontWeight: FontWeight.w800, color: palette.sheetFg)),
                                Text('${r['frequency']} · Berikutnya ${r['next_date']}',
                                    style: TextStyle(fontSize: 12, color: palette.sheetMute)),
                              ],
                            ),
                          ),
                          Text(
                            fmtRp((r['amount'] as num).toInt(), hidden: hidden),
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              color: r['tx_type'] == 'income' ? palette.posColor : palette.sheetFg,
                            ),
                          ),
                          Switch(
                            value: r['is_active'] == true,
                            onChanged: (_) {
                              RustBridge.instance.call('toggle_recurring', {'id': r['id']});
                              widget.onRefresh();
                            },
                          ),
                        ],
                      ),
                    ),
                  if (_tab == 'all' || _tab == 'installment')
                    for (final inst in insts) ...[
                      Builder(builder: (_) {
                        final paid = (inst['paid_months'] as num).toInt();
                        final totalM = (inst['total_months'] as num).toInt();
                        return Container(
                          margin: const EdgeInsets.only(bottom: 10),
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(color: palette.sheetCard, borderRadius: BorderRadius.circular(18)),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Expanded(
                                    child: Text(inst['name'].toString(),
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: palette.sheetFg)),
                                  ),
                                  const SizedBox(width: 8),
                                  Text('$paid / $totalM bln', style: TextStyle(fontWeight: FontWeight.w700, color: palette.sheetMute)),
                                ],
                              ),
                              const SizedBox(height: 8),
                              GlassProgressBar(progress: totalM > 0 ? paid / totalM : 0, color: palette.accent),
                              const SizedBox(height: 10),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Expanded(
                                    child: Text('${fmtRp((inst['monthly_amount'] as num).toInt(), hidden: hidden)}/bln',
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: palette.sheetFg)),
                                  ),
                                  if (paid < totalM) ...[
                                    const SizedBox(width: 8),
                                    FilledButton(
                                      style: FilledButton.styleFrom(
                                        backgroundColor: palette.accent,
                                        foregroundColor: palette.accentOnColor,
                                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                                        minimumSize: Size.zero,
                                      ),
                                      onPressed: () {
                                        RustBridge.instance.call('pay_installment', {'id': inst['id']});
                                        widget.onRefresh();
                                      },
                                      child: const Text('Bayar Bulan Ini', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12)),
                                    ),
                                  ],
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
