import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../bridge/rust_bridge.dart';
import '../models/moneyku_models.dart';
import '../theme/glass_theme.dart';
import '../widgets/glass_charts.dart';
import '../widgets/tx_widgets.dart';

class ReportsPage extends StatefulWidget {
  final MoneykuStateData data;
  final String mode;
  final String ym;
  final String initialTab; // ringkasan | kategori | tren | anggaran | kalender
  final ValueChanged<int> onShiftYm;
  final ValueChanged<String> onNavigate;
  final VoidCallback onRefresh;
  final ValueChanged<String> onOpenCatatForDate;

  const ReportsPage({
    super.key,
    required this.data,
    required this.mode,
    required this.ym,
    this.initialTab = 'ringkasan',
    required this.onShiftYm,
    required this.onNavigate,
    required this.onRefresh,
    required this.onOpenCatatForDate,
  });

  @override
  State<ReportsPage> createState() => _ReportsPageState();
}

class _ReportsPageState extends State<ReportsPage> {
  late String _subtab;
  String _period = 'bulan'; // minggu | bulan | tahun | kustom
  String _catTxType = 'expense';
  String _budgetTab = 'expense';
  DateTimeRange? _customRange;
  int? _selectedCalDay;
  int? _pendingCalDay;
  late TextEditingController _noteCtrl;

  @override
  void initState() {
    super.initState();
    _subtab = widget.initialTab;
    _noteCtrl = TextEditingController();
    _loadNote();
  }

  @override
  void didUpdateWidget(covariant ReportsPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialTab != widget.initialTab) {
      _subtab = widget.initialTab;
    }
    if (oldWidget.ym != widget.ym) {
      _loadNote();
      _selectedCalDay = _pendingCalDay;
      _pendingCalDay = null;
    } else if (oldWidget.data.monthlyNotes.isNotEmpty && widget.data.monthlyNotes.isEmpty) {
      _loadNote();
    }
  }

  void _loadNote() {
    final existing = widget.data.monthlyNotes
            .where((n) => n['ym'] == widget.ym)
            .firstOrNull?['content']
            ?.toString() ??
        '';
    _noteCtrl.text = existing;
  }

  @override
  void dispose() {
    _noteCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickCustomRange() async {
    final parts = widget.ym.split('-');
    final y = int.parse(parts[0]);
    final m = int.parse(parts[1]);
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
      initialDateRange: _customRange ?? DateTimeRange(start: DateTime(y, m, 1), end: DateTime(y, m + 1, 0)),
    );
    if (picked != null) {
      setState(() {
        _period = 'kustom';
        _customRange = picked;
      });
    }
  }

  Future<void> _openExportModal(MoneykuPalette palette) async {
    String scope = 'all';
    bool negativeExpense = true;
    await showMoneykuSheet<void>(
      context: context,
      palette: palette,
      title: 'Ekspor Data',
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Ekspor data keuangan Anda sebagai CSV / tabel siap Excel',
                style: TextStyle(fontSize: 13.5, color: palette.sheetMute)),
            const SizedBox(height: 16),
            Text('Isi file', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: palette.sheetFg)),
            const SizedBox(height: 8),
            _radioCard(
              palette: palette,
              selected: scope == 'all',
              title: 'Semua Data',
              subtitle: 'Dompet, transaksi, kategori, anggaran, dan lainnya',
              icon: Icons.storage_rounded,
              onTap: () => setS(() => scope = 'all'),
            ),
            const SizedBox(height: 8),
            _radioCard(
              palette: palette,
              selected: scope == 'tx',
              title: 'Transaksi Saja',
              subtitle: 'Hanya catatan transaksi',
              icon: Icons.list_alt_rounded,
              onTap: () => setS(() => scope = 'tx'),
            ),
            const SizedBox(height: 16),
            Text('Format jumlah pengeluaran', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: palette.sheetFg)),
            const SizedBox(height: 8),
            MoneykuSegmentedPill(
              items: const [('neg', '-50.000'), ('pos', '50.000')],
              value: negativeExpense ? 'neg' : 'pos',
              onChanged: (v) => setS(() => negativeExpense = v == 'neg'),
            ),
            const SizedBox(height: 8),
            Text(
              negativeExpense ? 'Pengeluaran ditulis negatif (mis. -50.000)' : 'Pengeluaran ditulis positif (mis. 50.000)',
              style: TextStyle(fontSize: 12, color: palette.sheetMute),
            ),
            const SizedBox(height: 18),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: palette.accent,
                foregroundColor: palette.accentOnColor,
                padding: const EdgeInsets.symmetric(vertical: 15),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
              ),
              onPressed: () async {
                final messenger = ScaffoldMessenger.of(context);
                final res = RustBridge.instance.call('export_csv', {
                  'scope': scope,
                  'negative_expense': negativeExpense,
                  'mode': widget.mode,
                });
                final csv = res['csv']?.toString() ?? '';
                await Clipboard.setData(ClipboardData(text: csv));
                if (ctx.mounted) {
                  Navigator.pop(ctx);
                  messenger.showSnackBar(
                    const SnackBar(content: Text('Data CSV berhasil disalin ke papan klip!')),
                  );
                }
              },
              icon: const Icon(Icons.table_chart_outlined),
              label: const Text('Ekspor & Salin CSV', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openCategoriesManager(MoneykuPalette palette) async {
    final nameCtrl = TextEditingController();
    String grp = 'wants';
    await showMoneykuSheet<void>(
      context: context,
      palette: palette,
      title: 'Atur kategori',
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) {
          final cats = widget.data.categories.where((c) => c.txType == _catTxType && c.parentId == null).toList();
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: nameCtrl,
                      style: TextStyle(color: palette.sheetFg),
                      decoration: InputDecoration(
                        hintText: 'Nama kategori baru',
                        filled: true,
                        fillColor: palette.sheetCard,
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: palette.accent,
                      foregroundColor: palette.accentOnColor,
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    onPressed: () {
                      if (nameCtrl.text.trim().isEmpty) return;
                      RustBridge.instance.call('create_category', {
                        'name': nameCtrl.text.trim(),
                        'tx_type': _catTxType,
                        'budget_group': _catTxType == 'income' ? 'income' : grp,
                      });
                      nameCtrl.clear();
                      widget.onRefresh();
                      setS(() {});
                    },
                    child: const Text('Tambah', style: TextStyle(fontWeight: FontWeight.w800)),
                  ),
                ],
              ),
              if (_catTxType == 'expense') ...[
                const SizedBox(height: 8),
                MoneykuSegmentedPill(
                  items: const [('needs', 'Kebutuhan'), ('wants', 'Keinginan'), ('savings', 'Tabungan')],
                  value: grp,
                  onChanged: (v) => setS(() => grp = v),
                ),
              ],
              const SizedBox(height: 14),
              for (final c in cats)
                Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(color: palette.sheetCard, borderRadius: BorderRadius.circular(14)),
                  child: Row(
                    children: [
                      Icon(categoryVectorIcon(c.id, c.name), color: parseHexColor(c.color), size: 20),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(c.name, style: TextStyle(fontWeight: FontWeight.w700, color: palette.sheetFg)),
                            Text(c.budgetGroup.toUpperCase(), style: TextStyle(fontSize: 11, color: palette.sheetMute)),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: Icon(Icons.delete_outline_rounded, size: 19, color: palette.sheetMute),
                        onPressed: () {
                          RustBridge.instance.call('delete_category', {'id': c.id});
                          widget.onRefresh();
                          setS(() {});
                        },
                      ),
                    ],
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _editBudgetSheet(MoneykuPalette palette, CategoryItem cat, int currentLimit) async {
    final ctrl = TextEditingController(text: currentLimit.toString());
    await showMoneykuSheet<void>(
      context: context,
      palette: palette,
      title: 'Anggaran · ${cat.name}',
      builder: (ctx) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: ctrl,
            keyboardType: TextInputType.number,
            style: TextStyle(color: palette.sheetFg, fontSize: 18, fontWeight: FontWeight.w800),
            decoration: InputDecoration(
              labelText: 'Batas Bulanan (Rp)',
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
                final parts = widget.ym.split('-');
                final amt = int.tryParse(ctrl.text.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;
                RustBridge.instance.call('upsert_budget', {
                  'category_id': cat.id,
                  'amount': amt,
                  'month': int.parse(parts[1]),
                  'year': int.parse(parts[0]),
                  'group': cat.budgetGroup,
                  'mode': widget.mode,
                });
                widget.onRefresh();
                Navigator.pop(ctx);
              },
            child: const Text('Simpan Anggaran', style: TextStyle(fontWeight: FontWeight.w800)),
          ),
        ],
      ),
    );
  }

  Future<void> _openAddBudgetPicker(MoneykuPalette palette, List<CategoryItem> cats, List<BudgetItem> budgets) async {
    await showMoneykuSheet<void>(
      context: context,
      palette: palette,
      title: 'Tambah / Atur Anggaran',
      builder: (ctx) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final c in cats)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: CircleAvatar(
                backgroundColor: parseHexColor(c.color).withValues(alpha: 0.16),
                child: Icon(categoryVectorIcon(c.id, c.name), color: parseHexColor(c.color), size: 19),
              ),
              title: Text(c.name, style: TextStyle(fontWeight: FontWeight.w700, color: palette.sheetFg)),
              trailing: Text(
                fmtRp(budgets.where((b) => b.categoryId == c.id).firstOrNull?.amount ?? 0),
                style: TextStyle(fontWeight: FontWeight.w700, color: palette.sheetMute),
              ),
              onTap: () {
                Navigator.pop(ctx);
                _editBudgetSheet(palette, c, budgets.where((b) => b.categoryId == c.id).firstOrNull?.amount ?? 500000);
              },
            ),
        ],
      ),
    );
  }

  (DateTime, DateTime) _weekRange() {
    final now = DateTime.now();
    final parts = widget.ym.split('-');
    final y = int.tryParse(parts[0]) ?? now.year;
    final m = int.tryParse(parts[1]) ?? now.month;
    final anchor = (y == now.year && m == now.month)
        ? DateTime(now.year, now.month, now.day)
        : DateTime(y, m, 1);
    final monday = anchor.subtract(Duration(days: anchor.weekday - 1));
    final sunday = monday.add(const Duration(days: 6));
    return (monday, sunday);
  }

  String _periodTitle() {
    if (_period == 'minggu') {
      final (s, e) = _weekRange();
      return 'Minggu (${s.day}/${s.month}–${e.day}/${e.month})';
    }
    if (_period == 'tahun') return widget.ym.substring(0, 4);
    if (_period == 'kustom' && _customRange != null) {
      return '${_customRange!.start.toIso8601String().substring(0, 10)} — ${_customRange!.end.toIso8601String().substring(0, 10)}';
    }
    return ymLabel(widget.ym);
  }

  String _periodShortTag() {
    if (_period == 'minggu') return 'Minggu Ini';
    if (_period == 'tahun') return widget.ym.substring(0, 4);
    if (_period == 'kustom') return 'Kustom';
    return ymShortLabel(widget.ym);
  }

  bool _txMatchesPeriod(TransactionItem t) {
    if (t.mode != widget.mode || t.approvalStatus != 'approved') return false;
    if (_period == 'minggu') {
      final d = DateTime.tryParse(t.date);
      if (d == null) return false;
      final (s, e) = _weekRange();
      return !d.isBefore(s) && !d.isAfter(e);
    }
    if (_period == 'tahun') return t.date.startsWith(widget.ym.substring(0, 4));
    if (_period == 'kustom' && _customRange != null) {
      final d = DateTime.tryParse(t.date);
      if (d == null) return false;
      return !d.isBefore(_customRange!.start) && !d.isAfter(_customRange!.end);
    }
    return t.date.startsWith(widget.ym);
  }

  @override
  Widget build(BuildContext context) {
    final palette = MoneykuPalette.fromSettings(widget.data.settings);
    final hidden = widget.data.settings['balance_hidden'] == true;
    final fullName = widget.data.settings['full_name']?.toString() ?? 'F';
    final initial = fullName.trim().isNotEmpty ? fullName.trim()[0].toUpperCase() : 'M';

    final periodTxs = widget.data.transactions.where(_txMatchesPeriod).toList();
    final periodIn = periodTxs.where((t) => t.txType == 'income').fold<int>(0, (a, t) => a + t.amount);
    final periodOut = periodTxs.where((t) => t.txType == 'expense').fold<int>(0, (a, t) => a + t.amount);
    final netCashflow = periodIn - periodOut;

    return MoneykuHeroBackdrop(
      palette: palette,
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(height: MediaQuery.of(context).padding.top + 8),

            // Top bar: Avatar + Laporan + Export + Moku AI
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
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text('Laporan', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: palette.heroFg)),
                  ),
                  MoneykuCircleBtn(
                    icon: Icons.download_rounded,
                    bg: palette.heroSurface,
                    fg: palette.heroFg,
                    onTap: () => _openExportModal(palette),
                  ),
                  const SizedBox(width: 8),
                  MoneykuCircleBtn(
                    icon: Icons.auto_awesome_rounded,
                    bg: palette.heroSurface,
                    fg: palette.heroFg,
                    onTap: () => widget.onNavigate('/moku-ai'),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 14),

            // 5 Subtabs: Ringkasan | Kategori | Tren | Anggaran | Kalender
            SizedBox(
              height: 36,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 18),
                children: [
                  for (final tab in [
                    ['ringkasan', 'Ringkasan'],
                    ['kategori', 'Kategori'],
                    ['tren', 'Tren'],
                    ['anggaran', 'Anggaran'],
                    ['kalender', 'Kalender'],
                  ]) ...[
                    InkWell(
                      onTap: () => setState(() => _subtab = tab[0]),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
                        decoration: BoxDecoration(
                          border: Border(
                            bottom: BorderSide(
                              color: _subtab == tab[0] ? palette.accent : Colors.transparent,
                              width: 2.5,
                            ),
                          ),
                        ),
                        child: Text(
                          tab[1],
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: _subtab == tab[0] ? FontWeight.w800 : FontWeight.w500,
                            color: _subtab == tab[0] ? palette.heroFg : palette.heroMute,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 20),
                  ],
                ],
              ),
            ),

            const SizedBox(height: 14),

            if (_subtab == 'ringkasan' || _subtab == 'kategori' || _subtab == 'tren') ...[
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 18),
                child: MoneykuSegmentedPill(
                  darkSurface: palette.heroIsDark,
                  items: const [
                    ('minggu', 'Minggu'),
                    ('bulan', 'Bulan'),
                    ('tahun', 'Tahun'),
                    ('kustom', 'Kustom'),
                  ],
                  value: _period,
                  onChanged: (v) {
                    if (v == 'kustom') {
                      _pickCustomRange();
                    } else {
                      setState(() => _period = v);
                    }
                  },
                ),
              ),
              const SizedBox(height: 10),
              if (_period == 'kustom' && _customRange != null)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 18),
                  child: InkWell(
                    onTap: _pickCustomRange,
                    borderRadius: BorderRadius.circular(16),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                      decoration: BoxDecoration(color: palette.heroSurface, borderRadius: BorderRadius.circular(16)),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.calendar_today_rounded, size: 15, color: palette.heroFg),
                          const SizedBox(width: 8),
                          Text(
                            '${_customRange!.start.toIso8601String().substring(0, 10)} — ${_customRange!.end.toIso8601String().substring(0, 10)}',
                            style: TextStyle(fontWeight: FontWeight.w700, color: palette.heroFg),
                          ),
                        ],
                      ),
                    ),
                  ),
                )
              else
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 18),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      MoneykuCircleBtn(
                        icon: Icons.chevron_left_rounded,
                        bg: palette.heroSurface,
                        fg: palette.heroFg,
                        size: 36,
                        onTap: () => widget.onShiftYm(-1),
                      ),
                      Text(
                        _periodTitle(),
                        style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: palette.heroFg),
                      ),
                      MoneykuCircleBtn(
                        icon: Icons.chevron_right_rounded,
                        bg: palette.heroSurface,
                        fg: palette.heroFg,
                        size: 36,
                        onTap: () => widget.onShiftYm(1),
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: 14),
            ],

            if (_subtab == 'ringkasan') _buildRingkasan(palette, periodTxs, periodIn, periodOut, netCashflow, hidden),
            if (_subtab == 'kategori') _buildKategori(palette, periodTxs, hidden),
            if (_subtab == 'tren') _buildTren(palette, periodTxs, hidden),
            if (_subtab == 'anggaran') _buildAnggaran(palette, hidden),
            if (_subtab == 'kalender') _buildKalender(palette, hidden),
          ],
        ),
      ),
    );
  }

  Widget _buildRingkasan(
    MoneykuPalette palette,
    List<TransactionItem> txs,
    int periodIn,
    int periodOut,
    int netCashflow,
    bool hidden,
  ) {
    final rep = widget.data.report;
    final series = <CashflowSeriesPoint>[];
    for (int i = 5; i >= 0; i--) {
      final targetYm = shiftYm(widget.ym, -i);
      final inc = widget.data.transactions
          .where((t) =>
              t.mode == widget.mode &&
              t.approvalStatus == 'approved' &&
              t.txType == 'income' &&
              t.date.startsWith(targetYm))
          .fold<int>(0, (a, t) => a + t.amount);
      final exp = widget.data.transactions
          .where((t) =>
              t.mode == widget.mode &&
              t.approvalStatus == 'approved' &&
              t.txType == 'expense' &&
              t.date.startsWith(targetYm))
          .fold<int>(0, (a, t) => a + t.amount);
      series.add(CashflowSeriesPoint(ymShortLabel(targetYm), inc, exp, isCurrent: i == 0));
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Arus bersih ${_periodShortTag()}', style: TextStyle(fontSize: 13.5, color: palette.heroMute)),
              const SizedBox(height: 4),
              Text(
                fmtRp(netCashflow, hidden: hidden),
                style: TextStyle(fontSize: 32, fontWeight: FontWeight.w800, color: palette.heroFg),
              ),
              const SizedBox(height: 12),
              CashflowBarChart(
                series: series,
                incomeColor: palette.heroFg,
                expenseColor: palette.accent,
                labelColor: palette.heroMute,
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 14,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(width: 8, height: 8, decoration: BoxDecoration(shape: BoxShape.circle, color: palette.heroFg)),
                      const SizedBox(width: 6),
                      Text('Pemasukan (${fmtRp(periodIn, hidden: hidden)})', style: TextStyle(fontSize: 11.5, color: palette.heroMute)),
                    ],
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(width: 8, height: 8, decoration: BoxDecoration(shape: BoxShape.circle, color: palette.accent)),
                      const SizedBox(width: 6),
                      Text('Pengeluaran (${fmtRp(periodOut, hidden: hidden)})', style: TextStyle(fontSize: 11.5, color: palette.heroMute)),
                    ],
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
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Flexible(
                    child: Text('Ringkasan ${_periodShortTag()}',
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: palette.sheetFg)),
                  ),
                  const SizedBox(width: 8),
                  Text('${txs.length} transaksi', style: TextStyle(fontSize: 13, color: palette.sheetMute)),
                ],
              ),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(color: palette.sheetCard, borderRadius: BorderRadius.circular(20)),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        MokuMascotImage(level: rep.mokuLevel, size: 46),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Skor Kesehatan Finansial', style: TextStyle(fontSize: 12, color: palette.sheetMute)),
                              Text('${rep.score} / 100 · ${rep.grade}',
                                  style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800, color: palette.sheetFg)),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    GlassProgressBar(progress: rep.score / 100.0, color: palette.accent),
                    const SizedBox(height: 10),
                    for (final ins in rep.insights)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Text('• $ins', style: TextStyle(fontSize: 12.5, color: palette.sheetMute)),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Text('Catatan Evaluasi Bulanan', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: palette.sheetFg)),
              const SizedBox(height: 8),
              TextField(
                controller: _noteCtrl,
                maxLines: 2,
                style: TextStyle(color: palette.sheetFg, fontSize: 13.5),
                decoration: InputDecoration(
                  hintText: 'Tulis refleksi keuangan bulan ini...',
                  filled: true,
                  fillColor: palette.sheetCard,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                ),
              ),
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerRight,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: palette.accent,
                    foregroundColor: palette.accentOnColor,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
                  ),
                  onPressed: () {
                    RustBridge.instance.call('save_note', {'ym': widget.ym, 'content': _noteCtrl.text});
                    widget.onRefresh();
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Catatan evaluasi disimpan')));
                  },
                  child: const Text('Simpan Catatan', style: TextStyle(fontWeight: FontWeight.w800)),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildKategori(MoneykuPalette palette, List<TransactionItem> txs, bool hidden) {
    final filtered = txs.where((t) => t.txType == _catTxType).toList();
    final totals = <String, int>{};
    for (final t in filtered) {
      final cid = t.categoryId ?? 'other';
      totals[cid] = (totals[cid] ?? 0) + t.amount;
    }
    final grand = totals.values.fold<int>(0, (a, b) => a + b);
    final entries = totals.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    final slices = entries.map((e) {
      final cat = widget.data.categories.where((c) => c.id == e.key).firstOrNull;
      return DonutSlice(cat?.name ?? 'Lainnya', e.value, parseHexColor(cat?.color ?? '#10B981'));
    }).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18),
          child: Column(
            children: [
              MoneykuSegmentedPill(
                darkSurface: palette.heroIsDark,
                items: const [('expense', 'Keluar'), ('income', 'Masuk')],
                value: _catTxType,
                onChanged: (v) => setState(() => _catTxType = v),
              ),
              const SizedBox(height: 20),
              HeroDonutRing(
                slices: slices,
                topLabel: _catTxType == 'expense' ? 'Pengeluaran' : 'Pemasukan',
                centerAmount: fmtRp(grand, hidden: hidden),
                bottomLabel: '${entries.length} kategori',
                trackColor: palette.heroSurface,
                fgColor: palette.heroFg,
                muteColor: palette.heroMute,
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        MoneykuElevatedSheet(
          palette: palette,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text('Per kategori',
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: palette.sheetFg)),
                  ),
                  const SizedBox(width: 8),
                  OutlinedButton.icon(
                    onPressed: () => _openCategoriesManager(palette),
                    icon: const Icon(Icons.edit_outlined, size: 16),
                    label: const Text('Atur kategori'),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (entries.isEmpty)
                Container(
                  padding: const EdgeInsets.symmetric(vertical: 28),
                  decoration: BoxDecoration(color: palette.sheetCard, borderRadius: BorderRadius.circular(20)),
                  child: Center(
                    child: Text('Belum ada transaksi kategori di periode ini',
                        style: TextStyle(color: palette.sheetMute)),
                  ),
                )
              else
                for (final e in entries) ...[
                  Builder(builder: (_) {
                    final cat = widget.data.categories.where((c) => c.id == e.key).firstOrNull;
                    final pct = grand > 0 ? ((e.value / grand) * 100).round() : 0;
                    final color = parseHexColor(cat?.color ?? '#10B981');
                    return Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(color: palette.sheetCard, borderRadius: BorderRadius.circular(18)),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              CircleAvatar(
                                radius: 18,
                                backgroundColor: color.withValues(alpha: 0.16),
                                child: Icon(categoryVectorIcon(cat?.id, cat?.name), color: color, size: 18),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(cat?.name ?? 'Lainnya',
                                    style: TextStyle(fontWeight: FontWeight.w700, color: palette.sheetFg)),
                              ),
                              Text('$pct% · ${fmtRp(e.value, hidden: hidden)}',
                                  style: TextStyle(fontWeight: FontWeight.w800, color: palette.sheetFg, fontSize: 13)),
                            ],
                          ),
                          const SizedBox(height: 8),
                          GlassProgressBar(progress: grand > 0 ? e.value / grand : 0, color: color),
                        ],
                      ),
                    );
                  }),
                ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildTren(MoneykuPalette palette, List<TransactionItem> txs, bool hidden) {
    final series12 = <CashflowSeriesPoint>[];
    for (int i = 11; i >= 0; i--) {
      final targetYm = shiftYm(widget.ym, -i);
      final inc = widget.data.transactions
          .where((t) =>
              t.mode == widget.mode &&
              t.approvalStatus == 'approved' &&
              t.txType == 'income' &&
              t.date.startsWith(targetYm))
          .fold<int>(0, (a, t) => a + t.amount);
      final exp = widget.data.transactions
          .where((t) =>
              t.mode == widget.mode &&
              t.approvalStatus == 'approved' &&
              t.txType == 'expense' &&
              t.date.startsWith(targetYm))
          .fold<int>(0, (a, t) => a + t.amount);
      series12.add(CashflowSeriesPoint(ymShortLabel(targetYm), inc, exp, isCurrent: i == 0));
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        MoneykuElevatedSheet(
          palette: palette,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Tren 12 bulan', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: palette.sheetFg)),
                  Text('${series12.first.label} – ${series12.last.label}',
                      style: TextStyle(fontSize: 13, color: palette.sheetMute)),
                ],
              ),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(color: const Color(0xFF0A1715), borderRadius: BorderRadius.circular(20)),
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: SizedBox(
                    width: 560,
                    child: CashflowBarChart(
                      series: series12,
                      incomeColor: Colors.white,
                      expenseColor: palette.accent,
                      labelColor: const Color(0xFF9BB0AB),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              if (txs.isEmpty)
                Container(
                  padding: const EdgeInsets.symmetric(vertical: 28),
                  decoration: BoxDecoration(color: palette.sheetCard, borderRadius: BorderRadius.circular(20)),
                  child: Column(
                    children: [
                      Icon(Icons.bar_chart_rounded, size: 36, color: palette.sheetMute),
                      const SizedBox(height: 8),
                      Text('Belum ada transaksi di ${ymLabel(widget.ym)}',
                          style: TextStyle(fontWeight: FontWeight.w800, color: palette.sheetFg)),
                      const SizedBox(height: 4),
                      Text('Transaksi yang kamu catat akan muncul di sini.',
                          style: TextStyle(fontSize: 12.5, color: palette.sheetMute)),
                      const SizedBox(height: 12),
                      FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: palette.accent,
                          foregroundColor: palette.accentOnColor,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
                        ),
                        onPressed: () => widget.onOpenCatatForDate('${widget.ym}-01'),
                        child: Text('+ Catat di ${ymShortLabel(widget.ym)}',
                            style: const TextStyle(fontWeight: FontWeight.w800)),
                      ),
                    ],
                  ),
                )
              else
                for (final tx in txs.take(10))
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
    );
  }

  Widget _buildAnggaran(MoneykuPalette palette, bool hidden) {
    final parts = widget.ym.split('-');
    final y = int.parse(parts[0]);
    final m = int.parse(parts[1]);
    final rep = widget.data.report;
    final cats = widget.data.categories.where((c) => c.txType == _budgetTab && c.parentId == null).toList();
    final catIds = cats.map((c) => c.id).toSet();
    final txs = widget.data.transactions
        .where((t) =>
            t.mode == widget.mode &&
            t.approvalStatus == 'approved' &&
            t.txType == _budgetTab &&
            t.date.startsWith(widget.ym))
        .toList();
    final budgets = widget.data.budgets
        .where((b) => b.mode == widget.mode && b.month == m && b.year == y && catIds.contains(b.categoryId))
        .toList();
    final totalBudget = budgets.fold<int>(0, (a, b) => a + b.amount);
    final spent = txs.fold<int>(0, (a, t) => a + t.amount);
    final pct = totalBudget > 0 ? spent / totalBudget : 0.0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  MoneykuCircleBtn(
                    icon: Icons.chevron_left_rounded,
                    bg: palette.heroSurface,
                    fg: palette.heroFg,
                    size: 36,
                    onTap: () => widget.onShiftYm(-1),
                  ),
                  Text(ymShortLabel(widget.ym), style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: palette.heroFg)),
                  MoneykuCircleBtn(
                    icon: Icons.chevron_right_rounded,
                    bg: palette.heroSurface,
                    fg: palette.heroFg,
                    size: 36,
                    onTap: () => widget.onShiftYm(1),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                _budgetTab == 'income' ? 'Target pemasukan bulan ini' : 'Aman dibelanjakan per hari',
                style: TextStyle(fontSize: 13.5, color: palette.heroMute),
              ),
              const SizedBox(height: 4),
              Text(
                fmtRp(_budgetTab == 'income' ? totalBudget : rep.dailySafeSpend, hidden: hidden),
                style: TextStyle(fontSize: 32, fontWeight: FontWeight.w800, color: palette.heroFg),
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '${fmtRp(spent, hidden: hidden)} ${_budgetTab == 'income' ? 'terkumpul' : 'terpakai'}',
                    style: TextStyle(fontSize: 12.5, color: palette.heroMute),
                  ),
                  Text(fmtRp(totalBudget, hidden: hidden), style: TextStyle(fontSize: 12.5, color: palette.heroMute)),
                ],
              ),
              const SizedBox(height: 6),
              GlassProgressBar(progress: pct, over: _budgetTab == 'expense' && pct > 1.0, color: palette.accent),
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
                children: [
                  Expanded(
                    child: MoneykuSegmentedPill(
                      items: const [('expense', 'Pengeluaran'), ('income', 'Pemasukan')],
                      value: _budgetTab,
                      onChanged: (v) => setState(() => _budgetTab = v),
                    ),
                  ),
                  const SizedBox(width: 8),
                  MoneykuCircleBtn(
                    icon: Icons.add_rounded,
                    bg: palette.sheetCard,
                    fg: palette.sheetFg,
                    size: 40,
                    onTap: () => _openAddBudgetPicker(palette, cats, budgets),
                  ),
                  const SizedBox(width: 6),
                  PopupMenuButton<String>(
                    color: palette.sheetBg,
                    onSelected: (v) {
                      if (v == 'default') {
                        RustBridge.instance.call('copy_prev_budgets', {'month': m, 'year': y, 'mode': widget.mode});
                        widget.onRefresh();
                      } else if (v == 'cats') {
                        _openCategoriesManager(palette);
                      }
                    },
                    itemBuilder: (_) => const [
                      PopupMenuItem(value: 'default', child: Text('Terapkan Anggaran Default')),
                      PopupMenuItem(value: 'cats', child: Text('Atur Kategori')),
                    ],
                    child: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(shape: BoxShape.circle, color: palette.sheetCard),
                      child: Icon(Icons.more_horiz_rounded, color: palette.sheetFg),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              if (budgets.isEmpty)
                Container(
                  padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 16),
                  decoration: BoxDecoration(color: palette.sheetCard, borderRadius: BorderRadius.circular(20)),
                  child: Column(
                    children: [
                      Icon(Icons.sell_outlined, size: 36, color: GlassTokens.amber),
                      const SizedBox(height: 8),
                      Text(
                        _budgetTab == 'income' ? 'Belum ada target pemasukan' : 'Belum ada anggaran bulan ini',
                        style: TextStyle(fontWeight: FontWeight.w800, color: palette.sheetFg),
                      ),
                      const SizedBox(height: 10),
                      FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: palette.accent,
                          foregroundColor: palette.accentOnColor,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
                        ),
                        onPressed: () {
                          if (_budgetTab == 'income') {
                            _openAddBudgetPicker(palette, cats, budgets);
                          } else {
                            RustBridge.instance.call('copy_prev_budgets', {'month': m, 'year': y, 'mode': widget.mode});
                            widget.onRefresh();
                          }
                        },
                        child: Text(
                          _budgetTab == 'income' ? 'Atur Target Pemasukan' : 'Terapkan Default',
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ),
                    ],
                  ),
                )
              else
                for (final c in cats) ...[
                  Builder(builder: (_) {
                    final b = budgets.where((b) => b.categoryId == c.id).firstOrNull;
                    final limit = b?.amount ?? 0;
                    final catSpent = txs.where((t) => t.categoryId == c.id).fold<int>(0, (a, t) => a + t.amount);
                    if (limit == 0 && catSpent == 0) return const SizedBox.shrink();
                    final ratio = limit > 0 ? catSpent / limit : 0.0;
                    final color = parseHexColor(c.color);
                    return InkWell(
                      onTap: () => _editBudgetSheet(palette, c, limit),
                      borderRadius: BorderRadius.circular(18),
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(color: palette.sheetCard, borderRadius: BorderRadius.circular(18)),
                        child: Column(
                          children: [
                            Row(
                              children: [
                                CircleAvatar(
                                  radius: 17,
                                  backgroundColor: color.withValues(alpha: 0.16),
                                  child: Icon(categoryVectorIcon(c.id, c.name), color: color, size: 17),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(c.name, style: TextStyle(fontWeight: FontWeight.w700, color: palette.sheetFg)),
                                      Text(c.budgetGroup.toUpperCase(), style: TextStyle(fontSize: 10.5, color: palette.sheetMute)),
                                    ],
                                  ),
                                ),
                                Text('${fmtRp(catSpent, hidden: hidden)} / ${fmtRp(limit, hidden: hidden)}',
                                    style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: palette.sheetFg)),
                              ],
                            ),
                            const SizedBox(height: 8),
                            GlassProgressBar(progress: ratio, over: ratio > 1.0, color: color),
                          ],
                        ),
                      ),
                    );
                  }),
                ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildKalender(MoneykuPalette palette, bool hidden) {
    final parts = widget.ym.split('-');
    final y = int.parse(parts[0]);
    final m = int.parse(parts[1]);
    final first = DateTime(y, m, 1);
    final daysInMonth = DateTime(y, m + 1, 0).day;
    final leading = first.weekday - 1;
    final todayStr = DateTime.now().toIso8601String().substring(0, 10);

    final daySpend = <int, int>{};
    final dayInc = <int, int>{};
    for (final t in widget.data.transactions) {
      if (t.mode == widget.mode && t.approvalStatus == 'approved' && t.date.startsWith(widget.ym)) {
        final d = int.tryParse(t.date.substring(8, 10));
        if (d != null) {
          if (t.txType == 'expense') daySpend[d] = (daySpend[d] ?? 0) + t.amount;
          if (t.txType == 'income') dayInc[d] = (dayInc[d] ?? 0) + t.amount;
        }
      }
    }

    final dueRecurrings = widget.data.recurrings
        .where((r) =>
            r['mode'] == widget.mode &&
            r['is_active'] == true &&
            (r['tx_type']?.toString() ?? 'expense') == 'expense')
        .toList();
    final dueTotal = dueRecurrings.fold<int>(0, (a, r) => a + (r['amount'] as num).toInt());

    final selDateStr = _selectedCalDay != null
        ? '${widget.ym}-${_selectedCalDay!.toString().padLeft(2, '0')}'
        : null;
    final selDayTxs = selDateStr == null
        ? <TransactionItem>[]
        : widget.data.transactions
            .where((t) => t.mode == widget.mode && t.approvalStatus == 'approved' && t.date == selDateStr)
            .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  MoneykuCircleBtn(
                    icon: Icons.chevron_left_rounded,
                    bg: palette.heroSurface,
                    fg: palette.heroFg,
                    size: 36,
                    onTap: () => widget.onShiftYm(-1),
                  ),
                  Flexible(
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                      decoration: BoxDecoration(color: palette.heroSurface, borderRadius: BorderRadius.circular(999)),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(ymLabel(widget.ym), style: TextStyle(fontWeight: FontWeight.w700, color: palette.heroFg)),
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: () {
                      final now = DateTime.now();
                      final delta = (now.year - y) * 12 + (now.month - m);
                      if (delta != 0) {
                        _pendingCalDay = now.day;
                        widget.onShiftYm(delta);
                      } else {
                        setState(() => _selectedCalDay = now.day);
                      }
                    },
                    child: Text('Hari ini', style: TextStyle(color: palette.heroFg, fontWeight: FontWeight.w700)),
                  ),
                  MoneykuCircleBtn(
                    icon: Icons.chevron_right_rounded,
                    bg: palette.heroSurface,
                    fg: palette.heroFg,
                    size: 36,
                    onTap: () => widget.onShiftYm(1),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: ['S', 'S', 'R', 'K', 'J', 'S', 'M']
                    .map((d) => Expanded(
                          child: Center(
                            child: Text(d, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: palette.heroMute)),
                          ),
                        ))
                    .toList(),
              ),
              const SizedBox(height: 8),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 7,
                  mainAxisSpacing: 6,
                  crossAxisSpacing: 6,
                  childAspectRatio: 1.0,
                ),
                itemCount: leading + daysInMonth,
                itemBuilder: (_, idx) {
                  if (idx < leading) return const SizedBox.shrink();
                  final day = idx - leading + 1;
                  final dateStr = '${widget.ym}-${day.toString().padLeft(2, '0')}';
                  final isToday = dateStr == todayStr;
                  final isSel = _selectedCalDay == day;
                  final hasSpend = (daySpend[day] ?? 0) > 0;
                  final hasDue = dueRecurrings.any((r) => (r['next_date']?.toString() ?? '').endsWith('-${day.toString().padLeft(2, '0')}'));
                  return InkWell(
                    onTap: () => setState(() => _selectedCalDay = day),
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        color: isSel ? palette.accent.withValues(alpha: 0.22) : Colors.transparent,
                        border: Border.all(
                          color: isToday || isSel ? palette.heroFg : Colors.transparent,
                          width: 1.5,
                        ),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text('$day', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: palette.heroFg)),
                          if (hasSpend || hasDue) ...[
                            const SizedBox(height: 2),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                if (hasSpend)
                                  Container(width: 5, height: 5, decoration: BoxDecoration(shape: BoxShape.circle, color: palette.accent)),
                                if (hasSpend && hasDue) const SizedBox(width: 3),
                                if (hasDue)
                                  Container(width: 5, height: 5, decoration: const BoxDecoration(shape: BoxShape.circle, color: GlassTokens.neg)),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 16,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(width: 8, height: 8, decoration: BoxDecoration(shape: BoxShape.circle, color: palette.accent)),
                      const SizedBox(width: 6),
                      Text('intensitas pengeluaran', style: TextStyle(fontSize: 12, color: palette.heroMute)),
                    ],
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(width: 8, height: 8, decoration: const BoxDecoration(shape: BoxShape.circle, color: GlassTokens.neg)),
                      const SizedBox(width: 6),
                      Text('tagihan', style: TextStyle(fontSize: 12, color: palette.heroMute)),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        MoneykuElevatedSheet(
          palette: palette,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (selDateStr != null) ...[
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        'Transaksi $selDateStr',
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: palette.sheetFg),
                      ),
                    ),
                    TextButton.icon(
                      onPressed: () => widget.onOpenCatatForDate(selDateStr),
                      icon: const Icon(Icons.add_rounded, size: 17),
                      label: const Text('Catat'),
                    ),
                  ],
                ),
                if (selDayTxs.isEmpty)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: Text('Tidak ada transaksi pada tanggal ini.', style: TextStyle(color: palette.sheetMute)),
                  )
                else
                  for (final tx in selDayTxs)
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
                const SizedBox(height: 8),
              ],
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      'Jatuh tempo bulan ini',
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: palette.sheetFg),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(fmtRp(dueTotal, hidden: hidden), style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: palette.sheetFg)),
                ],
              ),
              const SizedBox(height: 10),
              if (dueRecurrings.isEmpty)
                Text('Tidak ada tagihan bulan ini.', style: TextStyle(color: palette.sheetMute))
              else
                for (final r in dueRecurrings)
                  Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(color: palette.sheetCard, borderRadius: BorderRadius.circular(14)),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(r['name'].toString(), overflow: TextOverflow.ellipsis, style: TextStyle(fontWeight: FontWeight.w700, color: palette.sheetFg)),
                              Text('Jatuh tempo ${r['next_date']}', overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12, color: palette.sheetMute)),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(fmtRp((r['amount'] as num).toInt(), hidden: hidden),
                            style: TextStyle(fontWeight: FontWeight.w800, color: palette.negColor)),
                      ],
                    ),
                  ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _radioCard({
    required MoneykuPalette palette,
    required bool selected,
    required String title,
    required String subtitle,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: selected ? palette.sheetBg : palette.sheetCard,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: selected ? palette.sheetFg : Colors.transparent, width: 1.8),
        ),
        child: Row(
          children: [
            Icon(
              selected ? Icons.radio_button_checked_rounded : Icons.radio_button_unchecked_rounded,
              color: selected ? palette.sheetFg : palette.sheetMute,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: TextStyle(fontWeight: FontWeight.w800, color: palette.sheetFg)),
                  Text(subtitle, style: TextStyle(fontSize: 12.5, color: palette.sheetMute)),
                ],
              ),
            ),
            Icon(icon, color: palette.sheetMute),
          ],
        ),
      ),
    );
  }
}
