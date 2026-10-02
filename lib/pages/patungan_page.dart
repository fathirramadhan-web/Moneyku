import 'package:material_ui/material_ui.dart';
import '../bridge/rust_bridge.dart';
import '../models/moneyku_models.dart';
import '../theme/glass_theme.dart';

class PatunganPage extends StatefulWidget {
  final MoneykuStateData data;
  final VoidCallback onBack;
  final VoidCallback onRefresh;

  const PatunganPage({
    super.key,
    required this.data,
    required this.onBack,
    required this.onRefresh,
  });

  @override
  State<PatunganPage> createState() => _PatunganPageState();
}

class _PatunganPageState extends State<PatunganPage> {
  String _tab = 'active';
  String? _selectedId;

  Future<void> _openCreateWizard(MoneykuPalette palette) async {
    int step = 1;
    final labelCtrl = TextEditingController();
    final totalCtrl = TextEditingController();
    final partsCtrl = TextEditingController(text: 'Budi, Ani');
    final menuItems = <Map<String, dynamic>>[];
    final itemNameCtrl = TextEditingController();
    final itemAmtCtrl = TextEditingController();
    String? step1Error;
    String? step2Error;
    String? step3Error;

    await showMoneykuSheet<void>(
      context: context,
      palette: palette,
      title: 'Patungan baru',
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) {
          final parsedParts = partsCtrl.text.split(',').map((s) => s.trim()).where((s) => s.isNotEmpty).toList();
          final menuTotal = menuItems.fold<int>(0, (a, m) => a + (m['amount'] as int));
          final manualTotal = int.tryParse(totalCtrl.text.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;
          final totalVal = menuTotal > 0 ? menuTotal : manualTotal;
          final share = (parsedParts.length + 1) > 0 ? totalVal ~/ (parsedParts.length + 1) : totalVal;

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  for (int i = 1; i <= 3; i++)
                    Expanded(
                      child: Container(
                        height: 4,
                        margin: EdgeInsets.only(right: i < 3 ? 6 : 0),
                        decoration: BoxDecoration(
                          color: i <= step ? palette.sheetFg : palette.sheetCard,
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                step == 1
                    ? 'Langkah 1 dari 3 · Detail tagihan'
                    : step == 2
                        ? 'Langkah 2 dari 3 · Rincian menu'
                        : 'Langkah 3 dari 3 · Anggota patungan',
                style: TextStyle(fontSize: 12.5, color: palette.sheetMute, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 14),
              if (step == 1) ...[
                Text('Total tagihan', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: palette.sheetFg)),
                const SizedBox(height: 6),
                TextField(
                  controller: totalCtrl,
                  keyboardType: TextInputType.number,
                  style: TextStyle(color: palette.sheetFg, fontSize: 18, fontWeight: FontWeight.w800),
                  decoration: InputDecoration(
                    hintText: '0',
                    filled: true,
                    fillColor: palette.sheetCard,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                  ),
                ),
                const SizedBox(height: 12),
                Text('Untuk apa', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: palette.sheetFg)),
                const SizedBox(height: 6),
                TextField(
                  controller: labelCtrl,
                  onChanged: (_) {
                    if (step1Error != null) setS(() => step1Error = null);
                  },
                  style: TextStyle(color: palette.sheetFg),
                  decoration: InputDecoration(
                    hintText: 'Mis. Bakmi GM',
                    errorText: step1Error,
                    filled: true,
                    fillColor: palette.sheetCard,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                  ),
                ),
                const SizedBox(height: 16),
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: palette.accent,
                    foregroundColor: palette.accentOnColor,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
                  ),
                  onPressed: () {
                    if (labelCtrl.text.trim().isEmpty) {
                      setS(() => step1Error = 'Isi keperluan patungan terlebih dahulu');
                      return;
                    }
                    setS(() {
                      step1Error = null;
                      step = 2;
                    });
                  },
                  child: const Text('Lanjut ke Rincian Menu', style: TextStyle(fontWeight: FontWeight.w800)),
                ),
              ] else if (step == 2) ...[
                Row(
                  children: [
                    Expanded(
                      flex: 2,
                      child: TextField(
                        controller: itemNameCtrl,
                        style: TextStyle(color: palette.sheetFg),
                        decoration: InputDecoration(
                          hintText: 'Nama menu',
                          filled: true,
                          fillColor: palette.sheetCard,
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: itemAmtCtrl,
                        keyboardType: TextInputType.number,
                        style: TextStyle(color: palette.sheetFg),
                        decoration: InputDecoration(
                          hintText: 'Harga',
                          filled: true,
                          fillColor: palette.sheetCard,
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    IconButton.filled(
                      tooltip: 'Tambah item menu',
                      onPressed: () {
                        final a = int.tryParse(itemAmtCtrl.text.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;
                        if (itemNameCtrl.text.trim().isNotEmpty && a > 0) {
                          setS(() {
                            menuItems.add({'name': itemNameCtrl.text.trim(), 'amount': a});
                            itemNameCtrl.clear();
                            itemAmtCtrl.clear();
                            step2Error = null;
                            totalCtrl.text =
                                menuItems.fold<int>(0, (acc, m) => acc + (m['amount'] as int)).toString();
                          });
                        } else {
                          setS(() => step2Error = 'Isi nama menu dan harga lebih dari Rp 0.');
                        }
                      },
                      icon: const Icon(Icons.add_rounded),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                if (menuItems.isEmpty && manualTotal <= 0)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Text(
                      'Tambahkan minimal 1 item menu atau isi total tagihan di Langkah 1.',
                      style: TextStyle(fontSize: 12, color: palette.sheetMute),
                    ),
                  ),
                if (step2Error != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Text(
                      step2Error!,
                      style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: palette.negColor),
                    ),
                  ),
                for (final m in menuItems)
                  ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    title: Text(m['name'].toString(), style: TextStyle(color: palette.sheetFg)),
                    trailing: Text(fmtRp(m['amount'] as int), style: TextStyle(fontWeight: FontWeight.w700, color: palette.sheetFg)),
                  ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => setS(() {
                          step2Error = null;
                          step = 1;
                        }),
                        child: const Text('Kembali'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: FilledButton(
                        style: FilledButton.styleFrom(backgroundColor: palette.accent, foregroundColor: palette.accentOnColor),
                        onPressed: () {
                          if (menuItems.isEmpty && manualTotal <= 0) {
                            setS(() => step2Error = 'Tambahkan minimal 1 item menu atau isi total tagihan > Rp 0.');
                            return;
                          }
                          setS(() {
                            step2Error = null;
                            step = 3;
                          });
                        },
                        child: const Text('Lanjut', style: TextStyle(fontWeight: FontWeight.w800)),
                      ),
                    ),
                  ],
                ),
              ] else ...[
                Text('Teman yang ikut patungan (pisah koma)',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: palette.sheetFg)),
                const SizedBox(height: 6),
                TextField(
                  controller: partsCtrl,
                  onChanged: (_) => setS(() => step3Error = null),
                  style: TextStyle(color: palette.sheetFg),
                  decoration: InputDecoration(
                    hintText: 'Budi, Ani, Raka',
                    errorText: step3Error,
                    filled: true,
                    fillColor: palette.sheetCard,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                  ),
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(color: palette.sheetCard, borderRadius: BorderRadius.circular(16)),
                  child: Text(
                    'Total ${fmtRp(totalVal)} dibagi ${parsedParts.length + 1} orang = ${fmtRp(share)} / orang',
                    style: TextStyle(fontWeight: FontWeight.w700, color: palette.sheetFg),
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(child: OutlinedButton(onPressed: () => setS(() => step = 2), child: const Text('Kembali'))),
                    const SizedBox(width: 10),
                    Expanded(
                      child: FilledButton(
                        style: FilledButton.styleFrom(backgroundColor: palette.accent, foregroundColor: palette.accentOnColor),
                        onPressed: () {
                          if (labelCtrl.text.trim().isEmpty) {
                            setS(() => step3Error = 'Judul patungan belum diisi');
                            return;
                          }
                          if (totalVal <= 0) {
                            setS(() => step3Error = 'Total patungan harus lebih dari Rp 0');
                            return;
                          }
                          if (parsedParts.isEmpty) {
                            setS(() => step3Error = 'Minimal 1 teman patungan diperlukan');
                            return;
                          }
                          RustBridge.instance.call('create_split', {
                            'label': labelCtrl.text.trim(),
                            'total': totalVal,
                            'participants': parsedParts,
                            'items': menuItems,
                          });
                          widget.onRefresh();
                          Navigator.pop(ctx);
                        },
                        child: const Text('Simpan Patungan', style: TextStyle(fontWeight: FontWeight.w800)),
                      ),
                    ),
                  ],
                ),
              ],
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
    final active = widget.data.splits.where((s) => s.members.any((m) => m['is_paid'] != true)).toList();
    final done = widget.data.splits.where((s) => s.members.every((m) => m['is_paid'] == true)).toList();
    final list = _tab == 'active' ? active : done;
    final sel = list.where((s) => s.id == _selectedId).firstOrNull ?? list.firstOrNull;
    final pendingBack = active.fold<int>(
      0,
      (acc, s) => acc +
          s.members
              .where((m) => m['is_me'] != true && m['is_paid'] != true)
              .fold<int>(0, (a, m) => a + (m['amount'] as num).toInt()),
    );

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
                    child: Text('Patungan',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: palette.heroFg)),
                  ),
                  MoneykuCircleBtn(
                    icon: Icons.add_rounded,
                    bg: palette.heroSurface,
                    fg: palette.heroFg,
                    onTap: () => _openCreateWizard(palette),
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
                  Text('Belum kembali ke kamu', style: TextStyle(fontSize: 13.5, color: palette.heroMute)),
                  const SizedBox(height: 4),
                  Text(fmtRp(pendingBack, hidden: hidden),
                      style: TextStyle(fontSize: 34, fontWeight: FontWeight.w800, color: palette.heroFg)),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 10,
                      runSpacing: 8,
                      children: [
                        Text('dari ${active.length} patungan aktif', style: TextStyle(fontSize: 13, color: palette.heroMute)),
                        FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: palette.accent,
                            foregroundColor: palette.accentOnColor,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
                          ),
                          onPressed: () => _openCreateWizard(palette),
                          icon: const Icon(Icons.add_rounded, size: 18),
                          label: const Text('Patungan baru', style: TextStyle(fontWeight: FontWeight.w800)),
                        ),
                      ],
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
                  MoneykuSegmentedPill(
                    items: [('active', 'Aktif · ${active.length}'), ('done', 'Selesai · ${done.length}')],
                    value: _tab,
                    onChanged: (v) => setState(() {
                      _tab = v;
                      _selectedId = null;
                    }),
                  ),
                  const SizedBox(height: 16),
                  if (list.isEmpty)
                    Container(
                      padding: const EdgeInsets.symmetric(vertical: 34, horizontal: 16),
                      decoration: BoxDecoration(color: palette.sheetCard, borderRadius: BorderRadius.circular(22)),
                      child: Column(
                        children: [
                          Icon(Icons.restaurant_rounded, size: 42, color: palette.sheetMute),
                          const SizedBox(height: 10),
                          Text('Belum ada patungan', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: palette.sheetFg)),
                          const SizedBox(height: 4),
                          Text('Bayarin makan bareng atau trip? Catat sekali, bagian teman langsung jadi piutang.',
                              textAlign: TextAlign.center,
                              style: TextStyle(fontSize: 13, color: palette.sheetMute)),
                        ],
                      ),
                    )
                  else ...[
                    for (final s in list)
                      InkWell(
                        onTap: () => setState(() => _selectedId = s.id),
                        borderRadius: BorderRadius.circular(18),
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 10),
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: palette.sheetCard,
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(
                              color: sel?.id == s.id ? palette.accent : Colors.transparent,
                              width: 1.8,
                            ),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(s.label, overflow: TextOverflow.ellipsis, style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: palette.sheetFg)),
                                    Text('${s.date} · Dibayar ${s.payer}', overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12, color: palette.sheetMute)),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(fmtRp(s.total, hidden: hidden),
                                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15.5, color: palette.sheetFg)),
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
                            if (sel.items.isNotEmpty) ...[
                              Text('Rincian menu (${sel.items.length})',
                                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14, color: palette.sheetFg)),
                              const SizedBox(height: 6),
                              for (final item in sel.items)
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 4),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Expanded(
                                        child: Text(item['name']?.toString() ?? '',
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(color: palette.sheetMute, fontSize: 13)),
                                      ),
                                      const SizedBox(width: 8),
                                      Text(fmtRp((item['amount'] as num?)?.toInt() ?? 0, hidden: hidden),
                                          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: palette.sheetFg)),
                                    ],
                                  ),
                                ),
                              Divider(height: 18, color: palette.sheetLine),
                            ],
                            Text('Anggota · ${sel.label}',
                                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: palette.sheetFg)),
                            const SizedBox(height: 10),
                            for (int i = 0; i < sel.members.length; i++)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 8),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        sel.members[i]['is_me'] == true
                                            ? '${sel.members[i]['name']} (Kamu)'
                                            : sel.members[i]['name'].toString(),
                                        style: TextStyle(fontWeight: FontWeight.w700, color: palette.sheetFg),
                                      ),
                                    ),
                                    Text(
                                      fmtRp((sel.members[i]['amount'] as num).toInt(), hidden: hidden),
                                      style: TextStyle(fontWeight: FontWeight.w700, color: palette.sheetFg),
                                    ),
                                    const SizedBox(width: 8),
                                    if (sel.members[i]['is_me'] == true)
                                      Text('Lunas', style: TextStyle(fontWeight: FontWeight.w700, color: palette.posColor, fontSize: 12))
                                    else
                                      FilledButton(
                                        style: FilledButton.styleFrom(
                                          backgroundColor: sel.members[i]['is_paid'] == true ? palette.posColor : palette.sheetFg,
                                          foregroundColor: Colors.white,
                                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                          minimumSize: Size.zero,
                                        ),
                                        onPressed: () {
                                          RustBridge.instance.call('toggle_split_member', {'id': sel.id, 'index': i});
                                          widget.onRefresh();
                                        },
                                        child: Text(sel.members[i]['is_paid'] == true ? 'Lunas' : 'Tandai Lunas',
                                            style: const TextStyle(fontSize: 12)),
                                      ),
                                  ],
                                ),
                              ),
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
