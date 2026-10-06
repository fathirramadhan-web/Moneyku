import 'dart:async';
import 'package:material_ui/material_ui.dart';
import '../bridge/rust_bridge.dart';
import '../models/moneyku_models.dart';
import '../theme/glass_theme.dart';
import '../widgets/tx_widgets.dart';

class DashboardPage extends StatefulWidget {
  final MoneykuStateData data;
  final String mode;
  final String ym;
  final String txFilter;
  final String search;
  final ValueChanged<int> onShiftYm;
  final ValueChanged<String> onTxFilter;
  final ValueChanged<String> onSearch;
  final ValueChanged<String> onNavigate;
  final VoidCallback onOpenCatat;
  final VoidCallback onOpenTransfer;
  final VoidCallback onOpenNotifications;
  final VoidCallback onToggleHideBalance;
  final VoidCallback onRefresh;

  const DashboardPage({
    super.key,
    required this.data,
    required this.mode,
    required this.ym,
    required this.txFilter,
    required this.search,
    required this.onShiftYm,
    required this.onTxFilter,
    required this.onSearch,
    required this.onNavigate,
    required this.onOpenCatat,
    required this.onOpenTransfer,
    required this.onOpenNotifications,
    required this.onToggleHideBalance,
    required this.onRefresh,
  });

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  final ScrollController _tickerCtrl = ScrollController();
  Timer? _tickerTimer;
  bool _showSearch = false;
  bool _selectMode = false;
  final Set<String> _selectedIds = {};
  String? _filterWalletId;
  String? _filterCategoryId;
  bool _dismissNoSpend = false;

  @override
  void initState() {
    super.initState();
    _startTicker();
  }

  @override
  void didUpdateWidget(covariant DashboardPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.mode != widget.mode) {
      _filterWalletId = null;
      _filterCategoryId = null;
      _selectMode = false;
      _selectedIds.clear();
    }
    if (oldWidget.data.wallets.isNotEmpty && widget.data.wallets.isEmpty) {
      _dismissNoSpend = false;
    }
  }

  void _startTicker() {
    _tickerTimer?.cancel();
    _tickerTimer = Timer.periodic(const Duration(milliseconds: 55), (_) {
      if (!mounted) return;
      if (widget.data.settings['ticker_marquee'] == false) return;
      if (!_tickerCtrl.hasClients) return;
      final max = _tickerCtrl.position.maxScrollExtent;
      if (max <= 0) return;
      final next = _tickerCtrl.offset + 0.8;
      _tickerCtrl.jumpTo(next >= max ? 0 : next);
    });
  }

  @override
  void dispose() {
    _tickerTimer?.cancel();
    _tickerCtrl.dispose();
    super.dispose();
  }

  Future<void> _showRincianSaldoModal(MoneykuPalette palette, List<WalletItem> wallets, bool hidden) async {
    final included = wallets.where((w) => !w.excludeFromBalance).toList();
    final excluded = wallets.where((w) => w.excludeFromBalance).toList();
    final total = included.fold<int>(0, (a, w) => a + w.balance);
    bool showSim = false;
    final simCtrl = TextEditingController(text: '1000000');

    await showMoneykuSheet<void>(
      context: context,
      palette: palette,
      title: 'Rincian saldo tercatat',
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) {
          final simVal = int.tryParse(simCtrl.text) ?? 0;
          final biFast = simVal > 0 ? 2500 : 0;
          final rtgs = simVal > 0 ? 25000 : 0;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Saldo tercatat', style: TextStyle(fontSize: 13, color: palette.sheetMute)),
              const SizedBox(height: 2),
              Text(fmtRp(total, hidden: hidden),
                  style: TextStyle(fontSize: 30, fontWeight: FontWeight.w800, color: palette.sheetFg)),
              const SizedBox(height: 4),
              Text(
                widget.data.settings['deduct_cc_from_total'] == true
                    ? 'Utang kartu kredit ikut dipotong.'
                    : 'Utang kartu tidak dipotong.',
                style: TextStyle(fontSize: 13, color: palette.sheetMute),
              ),
              const SizedBox(height: 14),
              InkWell(
                onTap: () => setS(() => showSim = !showSim),
                borderRadius: BorderRadius.circular(18),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  decoration: BoxDecoration(color: palette.sheetCard, borderRadius: BorderRadius.circular(18)),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Icon(showSim ? Icons.arrow_drop_down_rounded : Icons.play_arrow_rounded,
                              size: 20, color: palette.sheetFg),
                          const SizedBox(width: 6),
                          Text('Simulasi biaya transfer',
                              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15, color: palette.sheetFg)),
                        ],
                      ),
                      if (showSim) ...[
                        const SizedBox(height: 12),
                        TextField(
                          controller: simCtrl,
                          keyboardType: TextInputType.number,
                          onChanged: (_) => setS(() {}),
                          style: TextStyle(color: palette.sheetFg),
                          decoration: InputDecoration(
                            labelText: 'Nominal transfer (Rp)',
                            filled: true,
                            fillColor: palette.sheetBg,
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text('BI-FAST: ${fmtRp(biFast)} · Total: ${fmtRp(simVal + biFast)}',
                            style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: palette.posColor)),
                        Text('Transfer Online: ${fmtRp(simVal > 0 ? 6500 : 0)} · RTGS: ${fmtRp(rtgs)}',
                            style: TextStyle(fontSize: 12, color: palette.sheetMute)),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Text('Dompet yang disertakan',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: palette.sheetFg)),
              const SizedBox(height: 8),
              if (included.isEmpty)
                Text('Tidak ada.', style: TextStyle(color: palette.sheetMute))
              else
                for (final w in included)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 10,
                              height: 10,
                              decoration: BoxDecoration(shape: BoxShape.circle, color: parseHexColor(w.color)),
                            ),
                            const SizedBox(width: 8),
                            Text(w.name, style: TextStyle(fontWeight: FontWeight.w600, color: palette.sheetFg)),
                          ],
                        ),
                        Text(fmtRp(w.balance, hidden: hidden),
                            style: TextStyle(fontWeight: FontWeight.w700, color: palette.sheetFg)),
                      ],
                    ),
                  ),
              const SizedBox(height: 6),
              Align(
                alignment: Alignment.centerLeft,
                child: InkWell(
                  onTap: () {
                    Navigator.pop(ctx);
                    widget.onNavigate('/wallets');
                  },
                  child: Text(
                    'Atur saldo & dompet',
                    style: TextStyle(
                      decoration: TextDecoration.underline,
                      color: palette.sheetMute,
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Text('Dompet yang dikecualikan',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: palette.sheetFg)),
              const SizedBox(height: 8),
              if (excluded.isEmpty)
                Text('Tidak ada.', style: TextStyle(color: palette.sheetMute))
              else
                for (final w in excluded)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 5),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(w.name, style: TextStyle(color: palette.sheetMute)),
                        Text(fmtRp(w.balance, hidden: hidden), style: TextStyle(color: palette.sheetMute)),
                      ],
                    ),
                  ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _showWalletPeekDrawer(MoneykuPalette palette, List<WalletItem> wallets, bool hidden) async {
    await showMoneykuSheet<void>(
      context: context,
      palette: palette,
      title: 'Dompet Cepat',
      trailingBadge: '${wallets.length} dompet',
      builder: (ctx) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final w in wallets)
            Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: parseHexColor(w.color),
                borderRadius: BorderRadius.circular(18),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Icon(walletKindIcon(w.kind), color: Colors.white, size: 20),
                      const SizedBox(width: 10),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(w.name, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
                          Text(walletKindLabel(w.kind), style: TextStyle(color: Colors.white.withValues(alpha: 0.78), fontSize: 11.5)),
                        ],
                      ),
                    ],
                  ),
                  Text(
                    fmtRp(w.balance, hidden: hidden),
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 15),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 6),
          FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: palette.accent,
              foregroundColor: palette.accentOnColor,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
            ),
            onPressed: () {
              Navigator.pop(ctx);
              widget.onNavigate('/wallets');
            },
            icon: const Icon(Icons.account_balance_wallet_rounded),
            label: const Text('Buka Halaman Dompet', style: TextStyle(fontWeight: FontWeight.w800)),
          ),
        ],
      ),
    );
  }

  Future<void> _showFilterSheet(MoneykuPalette palette, List<WalletItem> wallets) async {
    await showMoneykuSheet<void>(
      context: context,
      palette: palette,
      title: 'Filter Transaksi',
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Dompet', style: TextStyle(fontWeight: FontWeight.w700, color: palette.sheetFg)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ChoiceChip(
                  label: const Text('Semua'),
                  selected: _filterWalletId == null,
                  onSelected: (_) {
                    setS(() => _filterWalletId = null);
                    setState(() => _filterWalletId = null);
                  },
                ),
                for (final w in wallets)
                  ChoiceChip(
                    label: Text(w.name),
                    selected: _filterWalletId == w.id,
                    onSelected: (_) {
                      setS(() => _filterWalletId = w.id);
                      setState(() => _filterWalletId = w.id);
                    },
                  ),
              ],
            ),
            const SizedBox(height: 14),
            Text('Kategori', style: TextStyle(fontWeight: FontWeight.w700, color: palette.sheetFg)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ChoiceChip(
                  label: const Text('Semua'),
                  selected: _filterCategoryId == null,
                  onSelected: (_) {
                    setS(() => _filterCategoryId = null);
                    setState(() => _filterCategoryId = null);
                  },
                ),
                for (final c in widget.data.categories.where((c) => c.parentId == null))
                  ChoiceChip(
                    label: Text(c.name),
                    selected: _filterCategoryId == c.id,
                    onSelected: (_) {
                      setS(() => _filterCategoryId = c.id);
                      setState(() => _filterCategoryId = c.id);
                    },
                  ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () {
                      setState(() {
                        _filterWalletId = null;
                        _filterCategoryId = null;
                      });
                      Navigator.pop(ctx);
                    },
                    child: const Text('Reset'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton(
                    style: FilledButton.styleFrom(backgroundColor: palette.accent, foregroundColor: palette.accentOnColor),
                    onPressed: () => Navigator.pop(ctx),
                    child: const Text('Terapkan', style: TextStyle(fontWeight: FontWeight.w800)),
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
    final rep = widget.data.report;
    final modeWallets = widget.data.wallets.where((w) => w.mode == widget.mode).toList();
    final totalBalance = modeWallets.where((w) => !w.excludeFromBalance).fold<int>(0, (a, w) => a + w.balance);
    final lockedGoals = widget.data.goals.where((g) => g.mode == widget.mode).fold<int>(0, (a, g) => a + g.lockedAmount);
    final freeSpendable = (rep.liquidAssets - lockedGoals).clamp(0, 1 << 60);

    final today = DateTime.now().toIso8601String().substring(0, 10);
    final hasTodayExpense = widget.data.transactions.any((t) =>
        t.mode == widget.mode && t.txType == 'expense' && t.date == today && t.approvalStatus == 'approved');
    final noSpendDates = List<String>.from(widget.data.streak['no_spend_dates'] as List? ?? []);
    final isTodayNoSpend = noSpendDates.contains(today);

    final modeTxs = widget.data.transactions
        .where((t) => t.mode == widget.mode && t.approvalStatus == 'approved' && t.date.startsWith(widget.ym))
        .where((t) => widget.txFilter == 'all' || t.txType == widget.txFilter)
        .where((t) => _filterWalletId == null || t.walletId == _filterWalletId || t.toWalletId == _filterWalletId)
        .where((t) => _filterCategoryId == null || t.categoryId == _filterCategoryId)
        .where((t) =>
            widget.search.isEmpty ||
            '${t.description} ${t.notes}'.toLowerCase().contains(widget.search.toLowerCase()))
        .toList();

    final fullName = widget.data.settings['full_name']?.toString() ?? 'F';
    final initial = fullName.trim().isNotEmpty ? fullName.trim()[0].toUpperCase() : 'M';
    final streakDays = widget.data.streak['current_streak'] ?? 0;
    final unreadNotifs = widget.data.notifications.where((n) => n['is_read'] != true).length;
    final budgetPct = rep.totalBudget > 0 ? rep.monthlyExpense / rep.totalBudget : 0.0;
    final tickerEnabled = widget.data.settings['ticker_enabled'] != false;
    final showNoSpend = widget.data.settings['show_no_spend_card'] != false && !_dismissNoSpend && !hasTodayExpense;
    final showHint = widget.data.settings['show_balance_hint'] != false;

    final marketQuotes = [
      ('USD/IDR', 'Rp 15.890'),
      ('SGD/IDR', 'Rp 11.840'),
      ('EUR/IDR', 'Rp 16.920'),
      ('EMAS/gr', 'Rp 1.545.000'),
      ('BTC/IDR', 'Rp 1.520 jt'),
      ('AUD/IDR', 'Rp 10.340'),
    ];

    return MoneykuHeroBackdrop(
      palette: palette,
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(height: MediaQuery.of(context).padding.top + 8),

            // Top Header Bar (Avatar, Streak Pill with Moku Mascot, AI button, Bell)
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
                      decoration: BoxDecoration(
                        color: palette.accent,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Center(
                        child: Text(
                          initial,
                          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: palette.accentOnColor),
                        ),
                      ),
                    ),
                  ),
                  if (widget.mode != 'personal') ...[
                    const SizedBox(width: 6),
                    Flexible(
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                        decoration: BoxDecoration(
                          color: palette.heroSurface,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            widget.mode == 'couple' ? 'Couple' : 'Bisnis',
                            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: palette.accent),
                          ),
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(width: 6),
                  Expanded(
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: InkWell(
                          onTap: () => widget.onNavigate('/streak'),
                          borderRadius: BorderRadius.circular(999),
                          child: Container(
                            padding: const EdgeInsets.fromLTRB(5, 4, 12, 4),
                            decoration: BoxDecoration(
                              color: palette.heroSurface,
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(color: palette.heroBorder),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Stack(
                                  clipBehavior: Clip.none,
                                  children: [
                                    Container(
                                      width: 34,
                                      height: 34,
                                      decoration: const BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: Color(0xFF0A1B18),
                                      ),
                                      child: ClipOval(
                                        child: MokuMascotImage(avatarOnly: true, size: 34),
                                      ),
                                    ),
                                    Positioned(
                                      right: -1,
                                      top: -1,
                                      child: Container(
                                        width: 10,
                                        height: 10,
                                        decoration: BoxDecoration(
                                          color: palette.accent,
                                          shape: BoxShape.circle,
                                          border: Border.all(color: palette.heroBg, width: 1.5),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  '$streakDays hari',
                                  style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: palette.heroFg),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  MoneykuCircleBtn(
                    icon: Icons.auto_awesome_rounded,
                    semanticLabel: 'Buka Moku AI',
                    bg: palette.heroSurface,
                    fg: palette.heroFg,
                    onTap: () => widget.onNavigate('/moku-ai'),
                  ),
                  const SizedBox(width: 8),
                  MoneykuCircleBtn(
                    icon: Icons.notifications_none_rounded,
                    semanticLabel: 'Notifikasi',
                    bg: palette.heroSurface,
                    fg: palette.heroFg,
                    hasDot: unreadNotifs > 0,
                    dotColor: palette.accent,
                    onTap: widget.onOpenNotifications,
                  ),
                ],
              ),
            ),

            // Market & Kurs Ticker
            if (tickerEnabled) ...[
              const SizedBox(height: 12),
              SizedBox(
                height: 24,
                child: ListView.separated(
                  controller: _tickerCtrl,
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 18),
                  itemCount: marketQuotes.length * 2,
                  separatorBuilder: (_, _) => const SizedBox(width: 18),
                  itemBuilder: (_, i) {
                    final q = marketQuotes[i % marketQuotes.length];
                    return Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(q.$1, style: TextStyle(fontSize: 12, color: palette.heroMute)),
                        const SizedBox(width: 5),
                        Text(q.$2, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: palette.heroFg)),
                      ],
                    );
                  },
                ),
              ),
            ],

            const SizedBox(height: 14),

            // Hero Balance + Right-Edge Wallet Peek Drawer Tab
            Stack(
              clipBehavior: Clip.none,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 0, 56, 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text('Saldo tercatat', style: TextStyle(fontSize: 14, color: palette.heroMute)),
                          const SizedBox(width: 8),
                          Semantics(
                            button: true,
                            label: hidden ? 'Tampilkan saldo' : 'Sembunyikan saldo',
                            excludeSemantics: true,
                            child: Tooltip(
                              message: hidden ? 'Tampilkan saldo' : 'Sembunyikan saldo',
                              child: InkWell(
                                onTap: widget.onToggleHideBalance,
                                borderRadius: BorderRadius.circular(999),
                                child: Padding(
                                  padding: const EdgeInsets.all(4),
                                  child: Icon(
                                    hidden ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                                    size: 17,
                                    color: palette.heroMute,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          fmtRp(totalBalance, hidden: hidden),
                          style: TextStyle(
                            fontSize: 38,
                            fontWeight: FontWeight.w800,
                            color: palette.heroFg,
                            letterSpacing: -1,
                          ),
                        ),
                      ),
                      if (showHint) ...[
                        const SizedBox(height: 6),
                        Text(
                          'Gabungan saldo dompet yang disertakan. Bukan dana dari satu dompet.',
                          style: TextStyle(fontSize: 12.5, color: palette.heroMute, height: 1.35),
                        ),
                        const SizedBox(height: 8),
                        InkWell(
                          onTap: () => _showRincianSaldoModal(palette, modeWallets, hidden),
                          child: Text(
                            'Rincian saldo tercatat',
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                              color: palette.heroFg,
                              decoration: TextDecoration.underline,
                              decorationColor: palette.heroFg.withValues(alpha: 0.7),
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          FilledButton.icon(
                            style: FilledButton.styleFrom(
                              backgroundColor: palette.accent,
                              foregroundColor: palette.accentOnColor,
                              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 13),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
                            ),
                            onPressed: widget.onOpenCatat,
                            icon: const Icon(Icons.add_rounded, size: 20),
                            label: const Text('Catat', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5)),
                          ),
                          const SizedBox(width: 10),
                          FilledButton.icon(
                            style: FilledButton.styleFrom(
                              backgroundColor: palette.heroSurface,
                              foregroundColor: palette.heroFg,
                              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
                            ),
                            onPressed: widget.onOpenTransfer,
                            icon: const Icon(Icons.swap_horiz_rounded, size: 19),
                            label: const Text('Transfer', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5)),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                // Right-edge stacked Wallet Peek Tab
                if (modeWallets.isNotEmpty)
                  Positioned(
                    right: 0,
                    top: 18,
                    child: GestureDetector(
                      onTap: () => _showWalletPeekDrawer(palette, modeWallets, hidden),
                      child: SizedBox(
                        width: 50,
                        height: 132,
                        child: Stack(
                          alignment: Alignment.centerRight,
                          children: [
                            if (modeWallets.length > 1)
                              Positioned(
                                right: 10,
                                child: Container(
                                  width: 38,
                                  height: 122,
                                  decoration: BoxDecoration(
                                    color: parseHexColor(modeWallets[1].color),
                                    borderRadius: const BorderRadius.horizontal(left: Radius.circular(18)),
                                  ),
                                ),
                              ),
                            Container(
                              width: 40,
                              height: 132,
                              decoration: BoxDecoration(
                                color: parseHexColor(modeWallets.first.color),
                                borderRadius: const BorderRadius.horizontal(left: Radius.circular(18)),
                                boxShadow: [
                                  BoxShadow(color: Colors.black.withValues(alpha: 0.28), blurRadius: 10),
                                ],
                              ),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                                children: [
                                  const Icon(Icons.account_balance_wallet_outlined, color: Colors.white, size: 18),
                                  Text(
                                    '${modeWallets.length}',
                                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 14),
                                  ),
                                  const Icon(Icons.chevron_left_rounded, color: Colors.white, size: 18),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),

            const SizedBox(height: 18),

            // 3-Card Horizontal Summary Carousel
            SizedBox(
              height: 112,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 18),
                children: [
                  _carouselCard(
                    palette: palette,
                    title: 'Pengeluaran ${ymShortLabel(widget.ym)}',
                    amount: fmtRp(rep.monthlyExpense, hidden: hidden),
                    sub: rep.totalBudget > 0
                        ? 'Aman ${fmtRp(rep.dailySafeSpend, hidden: hidden)}/hari'
                        : 'Atur anggaran bulan ini',
                    progress: budgetPct,
                    onTap: () => widget.onNavigate('/budget'),
                  ),
                  const SizedBox(width: 10),
                  _carouselCard(
                    palette: palette,
                    title: 'Kekayaan Bersih',
                    badge: 'Lv.${rep.mokuLevel}',
                    amount: fmtRp(rep.netWorth, hidden: hidden),
                    sub: rep.mokuStage,
                    onTap: () => widget.onNavigate('/assets'),
                  ),
                  const SizedBox(width: 10),
                  _carouselCard(
                    palette: palette,
                    title: 'Dapat dibelanjakan',
                    amount: fmtRp(freeSpendable, hidden: hidden),
                    sub: 'Likuid dikurangi target terkunci',
                    onTap: () => widget.onNavigate('/goals'),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // Elevated Content Sheet (No-Spend Card, Rapor Card with Moku Mascot, Transaksi Section)
            MoneykuElevatedSheet(
              palette: palette,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (showNoSpend) ...[
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: palette.sheetCard,
                        borderRadius: BorderRadius.circular(22),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  isTodayNoSpend ? 'Hari ini ditandai Tanpa Belanja' : 'Belum ada pengeluaran hari ini',
                                  style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800, color: palette.sheetFg),
                                ),
                              ),
                              InkWell(
                                onTap: () => setState(() => _dismissNoSpend = true),
                                child: Icon(Icons.close_rounded, size: 18, color: palette.sheetMute),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Kalau memang tidak belanja, tandai sekarang. Tanda dicabut otomatis kalau nanti ada pengeluaran hari ini.',
                            style: TextStyle(fontSize: 12.5, color: palette.sheetMute, height: 1.35),
                          ),
                          const SizedBox(height: 12),
                          FilledButton(
                            style: FilledButton.styleFrom(
                              backgroundColor: isTodayNoSpend ? palette.accent : palette.sheetFg,
                              foregroundColor: isTodayNoSpend ? palette.accentOnColor : palette.sheetBg,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
                              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                            ),
                            onPressed: () {
                              RustBridge.instance.call('toggle_no_spend', {'date': today, 'mode': widget.mode});
                              widget.onRefresh();
                            },
                            child: Text(
                              isTodayNoSpend ? 'Terpenuhi (+25 XP)' : 'Hari ini tanpa belanja',
                              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],

                  // Rapor Keuangan Card featuring Moku Mascot
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: palette.sheetCard,
                      borderRadius: BorderRadius.circular(22),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 52,
                          height: 52,
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            color: palette.sheetBg,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: palette.sheetLine),
                          ),
                          child: MokuMascotImage(level: rep.mokuLevel, size: 44),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Rapor ${ymLabel(widget.ym).split(' ').first} Siap',
                                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: palette.sheetFg),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Skor ${rep.score}/100 (${rep.grade}) · $streakDays hari',
                                style: TextStyle(fontSize: 12.5, color: palette.sheetMute),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        FilledButton(
                          style: FilledButton.styleFrom(
                            backgroundColor: palette.sheetFg,
                            foregroundColor: palette.sheetBg,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                          ),
                          onPressed: () => widget.onNavigate('/reports'),
                          child: const Text('Lihat', style: TextStyle(fontWeight: FontWeight.w700)),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),

                  // Transaksi Section Header (Filter, Title, Pilih, Search)
                  Row(
                    children: [
                      MoneykuCircleBtn(
                        icon: Icons.tune_rounded,
                        semanticLabel: 'Filter transaksi',
                        bg: (_filterWalletId != null || _filterCategoryId != null)
                            ? palette.accent.withValues(alpha: 0.22)
                            : palette.sheetCard,
                        fg: palette.sheetFg,
                        size: 38,
                        onTap: () => _showFilterSheet(palette, modeWallets),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Transaksi',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: palette.sheetFg),
                        ),
                      ),
                      InkWell(
                        onTap: () => setState(() {
                          _selectMode = !_selectMode;
                          _selectedIds.clear();
                        }),
                        borderRadius: BorderRadius.circular(999),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          child: Text(
                            _selectMode ? 'Batal' : 'Pilih',
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              color: _selectMode ? palette.negColor : palette.sheetFg,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 4),
                      MoneykuCircleBtn(
                        icon: _showSearch ? Icons.close_rounded : Icons.search_rounded,
                        semanticLabel: _showSearch ? 'Tutup pencarian' : 'Cari transaksi',
                        bg: palette.sheetCard,
                        fg: palette.sheetFg,
                        size: 38,
                        onTap: () => setState(() {
                          _showSearch = !_showSearch;
                          if (!_showSearch) widget.onSearch('');
                        }),
                      ),
                    ],
                  ),

                  if (_showSearch) ...[
                    const SizedBox(height: 10),
                    TextField(
                      onChanged: widget.onSearch,
                      style: TextStyle(color: palette.sheetFg),
                      decoration: InputDecoration(
                        prefixIcon: Icon(Icons.search_rounded, color: palette.sheetMute),
                        hintText: 'Cari transaksi atau catatan...',
                        filled: true,
                        fillColor: palette.sheetCard,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(999),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                  ],

                  const SizedBox(height: 12),

                  // Filter Chips Row (Semua | Keluar | Masuk | Transfer)
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        for (final f in [
                          ['all', 'Semua'],
                          ['expense', 'Keluar'],
                          ['income', 'Masuk'],
                          ['transfer', 'Transfer'],
                        ]) ...[
                          InkWell(
                            onTap: () => widget.onTxFilter(f[0]),
                            borderRadius: BorderRadius.circular(999),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
                              decoration: BoxDecoration(
                                color: widget.txFilter == f[0] ? palette.sheetFg : palette.sheetCard,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                f[1],
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: widget.txFilter == f[0] ? palette.sheetBg : palette.sheetMute,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                        ],
                      ],
                    ),
                  ),

                  const SizedBox(height: 10),
                  // Month Navigator inside sheet
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      IconButton(
                        tooltip: 'Bulan sebelumnya',
                        onPressed: () => widget.onShiftYm(-1),
                        icon: Icon(Icons.chevron_left_rounded, color: palette.sheetFg),
                        visualDensity: VisualDensity.compact,
                      ),
                      Text(
                        ymLabel(widget.ym),
                        style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: palette.sheetMute),
                      ),
                      IconButton(
                        tooltip: 'Bulan berikutnya',
                        onPressed: () => widget.onShiftYm(1),
                        icon: Icon(Icons.chevron_right_rounded, color: palette.sheetFg),
                        visualDensity: VisualDensity.compact,
                      ),
                    ],
                  ),

                  if (_selectMode && _selectedIds.isNotEmpty) ...[
                    Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      decoration: BoxDecoration(
                        color: GlassTokens.neg.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('${_selectedIds.length} dipilih',
                              style: TextStyle(fontWeight: FontWeight.w700, color: palette.sheetFg)),
                          FilledButton.icon(
                            style: FilledButton.styleFrom(backgroundColor: GlassTokens.neg, foregroundColor: Colors.white),
                            onPressed: () {
                              RustBridge.instance.call('batch_delete_tx', {'ids': _selectedIds.toList()});
                              setState(() {
                                _selectedIds.clear();
                                _selectMode = false;
                              });
                              widget.onRefresh();
                            },
                            icon: const Icon(Icons.delete_outline_rounded, size: 17),
                            label: const Text('Hapus'),
                          ),
                        ],
                      ),
                    ),
                  ],

                  if (modeTxs.isEmpty)
                    Container(
                      padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 16),
                      decoration: BoxDecoration(
                        color: palette.sheetCard,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Column(
                        children: [
                          Icon(Icons.receipt_long_rounded, size: 36, color: palette.sheetMute),
                          const SizedBox(height: 8),
                          Text(
                            'Belum ada transaksi di ${ymLabel(widget.ym)}',
                            style: TextStyle(fontWeight: FontWeight.w700, color: palette.sheetFg),
                          ),
                          const SizedBox(height: 8),
                          FilledButton(
                            style: FilledButton.styleFrom(
                              backgroundColor: palette.accent,
                              foregroundColor: palette.accentOnColor,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
                            ),
                            onPressed: widget.onOpenCatat,
                            child: const Text('+ Catat Transaksi', style: TextStyle(fontWeight: FontWeight.w800)),
                          ),
                        ],
                      ),
                    )
                  else
                    for (final tx in modeTxs)
                      TransactionRowTile(
                        tx: tx,
                        data: widget.data,
                        palette: palette,
                        hidden: hidden,
                        selectable: _selectMode,
                        selected: _selectedIds.contains(tx.id),
                        onTap: () {
                          if (_selectMode) {
                            setState(() {
                              if (_selectedIds.contains(tx.id)) {
                                _selectedIds.remove(tx.id);
                              } else {
                                _selectedIds.add(tx.id);
                              }
                            });
                          } else {
                            showTransactionDetailSheet(
                              context: context,
                              tx: tx,
                              data: widget.data,
                              palette: palette,
                              onRefresh: widget.onRefresh,
                            );
                          }
                        },
                      ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _carouselCard({
    required MoneykuPalette palette,
    required String title,
    String? badge,
    required String amount,
    required String sub,
    double? progress,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        width: 240,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: palette.heroSurface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: palette.heroBorder),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: Text(
                    title,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 12.5, color: palette.heroMute, fontWeight: FontWeight.w600),
                  ),
                ),
                if (badge != null)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: palette.accent.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(badge, style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: palette.accent)),
                  ),
              ],
            ),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                amount,
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: palette.heroFg),
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (progress != null) ...[
                  GlassProgressBar(progress: progress, over: progress > 1.0, color: palette.accent),
                  const SizedBox(height: 5),
                ],
                Text(
                  sub,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 11.5, color: palette.heroMute),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
