import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../bridge/rust_bridge.dart';
import '../models/moneyku_models.dart';
import '../theme/glass_theme.dart';
import '../widgets/custom_icons.dart';

class DebtsPage extends StatefulWidget {
  final MoneykuStateData data;
  final String mode;
  final VoidCallback onBack;
  final VoidCallback onRefresh;

  const DebtsPage({
    super.key,
    required this.data,
    required this.mode,
    required this.onBack,
    required this.onRefresh,
  });

  @override
  State<DebtsPage> createState() => _DebtsPageState();
}

class _DebtsPageState extends State<DebtsPage> {
  String _tab = 'owed_by_me';
  bool _showArchived = false;
  String? _selectedId;

  @override
  void didUpdateWidget(covariant DebtsPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.mode != widget.mode) {
      _selectedId = null;
      _showArchived = false;
    }
  }

  Future<void> _openAddDebt(MoneykuPalette palette) async {
    final nameCtrl = TextEditingController();
    final amtCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    String dtype = _tab;
    bool adjustWallet = true;
    final wallets = widget.data.wallets.where((w) => w.mode == widget.mode).toList();
    String? walletId = wallets.firstOrNull?.id;
    String? amtError;
    String? nameError;

    await showMoneykuSheet<void>(
      context: context,
      palette: palette,
      title: dtype == 'owed_by_me' ? 'Hutang baru' : 'Piutang baru',
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            MoneykuSegmentedPill(
              items: const [('owed_by_me', 'Saya berhutang'), ('owed_to_me', 'Orang berhutang')],
              value: dtype,
              onChanged: (v) => setS(() => dtype = v),
            ),
            const SizedBox(height: 14),
            Text('Nama orang', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: palette.sheetFg)),
            const SizedBox(height: 6),
            TextField(
              controller: nameCtrl,
              onChanged: (_) {
                if (nameError != null) setS(() => nameError = null);
              },
              style: TextStyle(color: palette.sheetFg),
              decoration: InputDecoration(
                hintText: 'cth. Budi Santoso',
                errorText: nameError,
                filled: true,
                fillColor: palette.sheetCard,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
              ),
            ),
            const SizedBox(height: 12),
            Text('Jumlah', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: palette.sheetFg)),
            const SizedBox(height: 6),
            TextField(
              controller: amtCtrl,
              keyboardType: TextInputType.number,
              onChanged: (_) {
                if (amtError != null) setS(() => amtError = null);
              },
              style: TextStyle(color: palette.sheetFg),
              decoration: InputDecoration(
                hintText: '0',
                errorText: amtError,
                filled: true,
                fillColor: palette.sheetCard,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: descCtrl,
              style: TextStyle(color: palette.sheetFg),
              decoration: InputDecoration(
                labelText: 'Keterangan (opsional)',
                filled: true,
                fillColor: palette.sheetCard,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
              ),
            ),
            const SizedBox(height: 14),
            Text(
              dtype == 'owed_to_me'
                  ? 'Apakah uangnya keluar dari dompetmu sekarang?'
                  : 'Apakah uang pinjaman masuk ke dompetmu sekarang?',
              style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: palette.sheetFg),
            ),
            const SizedBox(height: 8),
            InkWell(
              onTap: () => setS(() => adjustWallet = !adjustWallet),
              borderRadius: BorderRadius.circular(16),
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: palette.sheetCard,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: adjustWallet ? palette.accent : Colors.transparent, width: 1.5),
                ),
                child: Row(
                  children: [
                    Icon(
                      adjustWallet ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
                      color: adjustWallet ? palette.accent : palette.sheetMute,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            dtype == 'owed_to_me' ? 'Ya, saya meminjamkan uang' : 'Ya, masuk ke dompet saya',
                            style: TextStyle(fontWeight: FontWeight.w800, color: palette.sheetFg),
                          ),
                          Text(
                            dtype == 'owed_to_me'
                                ? 'Saldo dompet berkurang sekarang, kembali saat dibayar.'
                                : 'Saldo dompet bertambah sekarang, berkurang saat dicicil.',
                            style: TextStyle(fontSize: 12, color: palette.sheetMute),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (adjustWallet && wallets.isNotEmpty) ...[
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                initialValue: walletId,
                dropdownColor: palette.sheetBg,
                decoration: InputDecoration(
                  labelText: 'Dompet terkait',
                  filled: true,
                  fillColor: palette.sheetCard,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                ),
                items: wallets.map((w) => DropdownMenuItem(value: w.id, child: Text(w.name, style: TextStyle(color: palette.sheetFg)))).toList(),
                onChanged: (v) => setS(() => walletId = v),
              ),
            ],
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
                final parsedAmt = int.tryParse(amtCtrl.text.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;
                if (cleanName.isEmpty || parsedAmt <= 0) {
                  setS(() {
                    nameError = cleanName.isEmpty ? 'Nama wajib diisi' : null;
                    amtError = parsedAmt <= 0 ? 'Nominal harus lebih dari Rp 0' : null;
                  });
                  return;
                }
                RustBridge.instance.call('create_debt', {
                  'debt_type': dtype,
                  'person_name': cleanName,
                  'amount': parsedAmt,
                  'description': descCtrl.text,
                  'wallet_id': walletId,
                  'adjust_wallet': adjustWallet,
                  'mode': widget.mode,
                });
                widget.onRefresh();
                Navigator.pop(ctx);
              },
              child: const Text('Simpan Catatan', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _payDebt(MoneykuPalette palette, DebtItem d) async {
    final ctrl = TextEditingController(text: d.remainingAmount.toString());
    String? err;
    await showMoneykuSheet<void>(
      context: context,
      palette: palette,
      title: 'Catat Pembayaran · ${d.personName}',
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
                labelText: 'Nominal Pembayaran (Rp)',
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
                final parsed = raw.startsWith('-')
                    ? 0
                    : (int.tryParse(raw.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0);
                if (parsed <= 0) {
                  setS(() => err = 'Nominal pembayaran harus lebih dari Rp 0');
                  return;
                }
                RustBridge.instance.call('pay_debt', {'id': d.id, 'amount': parsed});
                widget.onRefresh();
                Navigator.pop(ctx);
              },
              child: const Text('Konfirmasi Pembayaran', style: TextStyle(fontWeight: FontWeight.w800)),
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
    final modeDebts = widget.data.debts.where((d) => d.mode == widget.mode).toList();
    final totalOwe = modeDebts.where((d) => d.debtType == 'owed_by_me' && !d.isPaid && !d.isArchived).fold<int>(0, (a, d) => a + d.remainingAmount);
    final totalOwed = modeDebts.where((d) => d.debtType == 'owed_to_me' && !d.isPaid && !d.isArchived).fold<int>(0, (a, d) => a + d.remainingAmount);
    final tabDebts = modeDebts.where((d) => d.debtType == _tab).toList();
    final activeCount = tabDebts.where((d) => !d.isArchived).length;
    final archivedCount = tabDebts.where((d) => d.isArchived).length;
    final list = tabDebts.where((d) => d.isArchived == _showArchived).toList();
    final sel = list.where((d) => d.id == _selectedId).firstOrNull ?? list.firstOrNull;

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
                    child: Text('Hutang & Piutang',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: palette.heroFg)),
                  ),
                  MoneykuCircleBtn(
                    icon: Icons.add_rounded,
                    bg: palette.heroSurface,
                    fg: palette.heroFg,
                    onTap: () => _openAddDebt(palette),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18),
              child: MoneykuSegmentedPill(
                darkSurface: palette.heroIsDark,
                items: const [('owed_by_me', 'Saya berhutang'), ('owed_to_me', 'Orang berhutang')],
                value: _tab,
                onChanged: (v) => setState(() {
                  _tab = v;
                  _selectedId = null;
                }),
              ),
            ),
            const SizedBox(height: 16),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Total hutang', style: TextStyle(fontSize: 13, color: palette.heroMute)),
                        Text(fmtRp(totalOwe, hidden: hidden),
                            style: TextStyle(fontSize: 30, fontWeight: FontWeight.w800, color: palette.heroFg)),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text('Total piutang', style: TextStyle(fontSize: 13, color: palette.heroMute)),
                      Text(fmtRp(totalOwed, hidden: hidden),
                          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: palette.accent)),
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
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(_tab == 'owed_by_me' ? 'Saya berhutang' : 'Orang berhutang',
                            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: palette.sheetFg)),
                      ),
                      Wrap(
                        spacing: 6,
                        children: [
                          ChoiceChip(
                            label: Text('Aktif ($activeCount)'),
                            selected: !_showArchived,
                            onSelected: (_) => setState(() {
                              _showArchived = false;
                              _selectedId = null;
                            }),
                          ),
                          ChoiceChip(
                            label: Text('Arsip ($archivedCount)'),
                            selected: _showArchived,
                            onSelected: (_) => setState(() {
                              _showArchived = true;
                              _selectedId = null;
                            }),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  if (list.isEmpty)
                    Container(
                      padding: const EdgeInsets.symmetric(vertical: 34, horizontal: 16),
                      decoration: BoxDecoration(color: palette.sheetCard, borderRadius: BorderRadius.circular(22)),
                      child: Column(
                        children: [
                          Icon(_showArchived ? Icons.archive_outlined : Icons.handshake_outlined, size: 42, color: GlassTokens.amber),
                          const SizedBox(height: 10),
                          Text(_showArchived ? 'Belum ada arsip' : 'Belum ada catatan',
                              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: palette.sheetFg)),
                          const SizedBox(height: 4),
                          Text(
                              _showArchived
                                  ? 'Catatan yang diarsipkan akan muncul di sini dan terpisah dari daftar aktif.'
                                  : 'Catat uang yang kamu pinjam atau pinjamkan supaya tidak lupa.',
                              textAlign: TextAlign.center,
                              style: TextStyle(fontSize: 13, color: palette.sheetMute)),
                        ],
                      ),
                    )
                  else ...[
                    for (final d in list)
                      InkWell(
                        onTap: () => setState(() => _selectedId = d.id),
                        borderRadius: BorderRadius.circular(18),
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 10),
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: palette.sheetCard,
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(
                              color: sel?.id == d.id ? palette.accent : Colors.transparent,
                              width: 1.8,
                            ),
                          ),
                          child: Row(
                            children: [
                              CircleAvatar(
                                backgroundColor: palette.sheetBg,
                                child: MoneykuCustomIcon(
                                  iconKey: d.personIcon,
                                  size: 20,
                                  color: palette.accent,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(d.personName, style: TextStyle(fontWeight: FontWeight.w800, color: palette.sheetFg)),
                                    Text(d.description.isEmpty ? (d.isPaid ? 'Lunas' : 'Aktif') : d.description,
                                        style: TextStyle(fontSize: 12, color: palette.sheetMute)),
                                  ],
                                ),
                              ),
                              Text(fmtRp(d.remainingAmount, hidden: hidden),
                                  style: TextStyle(
                                    fontWeight: FontWeight.w800,
                                    color: d.isPaid ? palette.posColor : palette.sheetFg,
                                  )),
                            ],
                          ),
                        ),
                      ),
                    if (sel != null)
                      Container(
                        margin: const EdgeInsets.only(top: 6),
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(color: palette.sheetCard, borderRadius: BorderRadius.circular(20)),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Detail · ${sel.personName}',
                                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: palette.sheetFg)),
                            const SizedBox(height: 6),
                            Text('Total: ${fmtRp(sel.amount, hidden: hidden)} · Sisa: ${fmtRp(sel.remainingAmount, hidden: hidden)}',
                                style: TextStyle(fontSize: 13, color: palette.sheetMute)),
                            const SizedBox(height: 12),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                if (!sel.isPaid)
                                  FilledButton(
                                    style: FilledButton.styleFrom(
                                      backgroundColor: palette.accent,
                                      foregroundColor: palette.accentOnColor,
                                    ),
                                    onPressed: () => _payDebt(palette, sel),
                                    child: const Text('Catat Pembayaran', style: TextStyle(fontWeight: FontWeight.w800)),
                                  ),
                                OutlinedButton.icon(
                                  onPressed: () async {
                                    final messenger = ScaffoldMessenger.of(context);
                                    final msg = 'Halo ${sel.personName}, pengingat catatan ${sel.description.isEmpty ? "pinjaman" : sel.description} sebesar ${fmtRp(sel.remainingAmount)}. Terima kasih!';
                                    await Clipboard.setData(ClipboardData(text: msg));
                                    if (mounted) {
                                      messenger.showSnackBar(
                                        const SnackBar(content: Text('Teks pengingat WhatsApp disalin!')),
                                      );
                                    }
                                  },
                                  icon: const Icon(Icons.share_outlined, size: 16),
                                  label: const Text('Salin Pengingat'),
                                ),
                                OutlinedButton(
                                  onPressed: () {
                                    RustBridge.instance.call('archive_debt', {'id': sel.id});
                                    setState(() => _selectedId = null);
                                    widget.onRefresh();
                                  },
                                  child: Text(sel.isArchived ? 'Aktifkan' : 'Arsipkan'),
                                ),
                              ],
                            ),
                            if (sel.payments.isNotEmpty) ...[
                              const SizedBox(height: 12),
                              Text('Riwayat Pembayaran', style: TextStyle(fontWeight: FontWeight.w700, color: palette.sheetFg)),
                              for (final p in sel.payments)
                                Padding(
                                  padding: const EdgeInsets.only(top: 6),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(p['date'].toString(), style: TextStyle(fontSize: 12, color: palette.sheetMute)),
                                      Text(fmtRp((p['amount'] as num).toInt(), hidden: hidden),
                                          style: TextStyle(fontWeight: FontWeight.w700, color: palette.posColor)),
                                    ],
                                  ),
                                ),
                            ],
                          ],
                        ),
                      ),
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
