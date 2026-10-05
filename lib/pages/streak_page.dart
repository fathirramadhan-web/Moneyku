import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../bridge/rust_bridge.dart';
import '../models/moneyku_models.dart';
import '../theme/glass_theme.dart';
import '../widgets/lencana_widgets.dart';

class _StageDef {
  final String key;
  final String label;
  final String rangeLabel;
  final int minDays;
  final int previewLevel;

  const _StageDef({
    required this.key,
    required this.label,
    required this.rangeLabel,
    required this.minDays,
    required this.previewLevel,
  });
}

class _LevelDef {
  final int level;
  final String name;
  final int minDays;
  final String stageKey;

  const _LevelDef(this.level, this.name, this.minDays, this.stageKey);
}

class _RaporSubject {
  final String key;
  final String name;
  final int weight;
  final int score;
  final String tip;

  const _RaporSubject({
    required this.key,
    required this.name,
    required this.weight,
    required this.score,
    required this.tip,
  });

  String get grade {
    if (score >= 85) return 'A';
    if (score >= 75) return 'B';
    if (score >= 65) return 'C';
    return 'D';
  }
}

const List<_StageDef> _kStages = [
  _StageDef(key: 'egg', label: 'Telur', rangeLabel: 'Lv1–3', minDays: 0, previewLevel: 1),
  _StageDef(key: 'baby', label: 'Bayi', rangeLabel: 'Lv4–6', minDays: 14, previewLevel: 4),
  _StageDef(key: 'knight', label: 'Ksatria', rangeLabel: 'Lv7–9', minDays: 60, previewLevel: 7),
  _StageDef(key: 'king', label: 'Raja', rangeLabel: 'Lv10', minDays: 365, previewLevel: 10),
];

const List<_LevelDef> _kLevels = [
  _LevelDef(1, 'Telur Baru', 0, 'egg'),
  _LevelDef(2, 'Mulai Retak', 3, 'egg'),
  _LevelDef(3, 'Menetas', 7, 'egg'),
  _LevelDef(4, 'Bayi Naga', 14, 'baby'),
  _LevelDef(5, 'Penjaga Hemat', 21, 'baby'),
  _LevelDef(6, 'Ksatria Muda', 30, 'baby'),
  _LevelDef(7, 'Ksatria Emas', 60, 'knight'),
  _LevelDef(8, 'Master Arus Kas', 90, 'knight'),
  _LevelDef(9, 'Legenda Finansial', 180, 'knight'),
  _LevelDef(10, 'Raja Finansial', 365, 'king'),
];

const int _kKkm = 65;

const List<String> _kMonthsId = [
  'Januari',
  'Februari',
  'Maret',
  'April',
  'Mei',
  'Juni',
  'Juli',
  'Agustus',
  'September',
  'Oktober',
  'November',
  'Desember',
];

class StreakPage extends StatefulWidget {
  final MoneykuStateData data;
  final String mode;
  final VoidCallback onBack;
  final VoidCallback onRefresh;
  final ValueChanged<String>? onOpenCatatForDate;
  final String? initialShareBadgeId;
  final VoidCallback? onClearShareBadge;

  const StreakPage({
    super.key,
    required this.data,
    this.mode = 'personal',
    required this.onBack,
    required this.onRefresh,
    this.onOpenCatatForDate,
    this.initialShareBadgeId,
    this.onClearShareBadge,
  });

  @override
  State<StreakPage> createState() => _StreakPageState();
}

class _StreakPageState extends State<StreakPage> {
  MoneykuStateData get data => widget.data;
  VoidCallback get onBack => widget.onBack;
  VoidCallback get onRefresh => widget.onRefresh;

  static const List<String> _kWeekdaysLong = [
    'Senin',
    'Selasa',
    'Rabu',
    'Kamis',
    'Jumat',
    'Sabtu',
    'Minggu',
  ];

  String _formatDateLongId(String dateStr) {
    final dt = DateTime.tryParse(dateStr);
    if (dt == null) return dateStr;
    final wd = _kWeekdaysLong[(dt.weekday - 1).clamp(0, 6)];
    final mo = _kMonthsId[(dt.month - 1).clamp(0, 11)];
    return '$wd, ${dt.day} $mo';
  }

  @override
  void initState() {
    super.initState();
    if (widget.initialShareBadgeId != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _triggerShareForBadge(widget.initialShareBadgeId!);
        widget.onClearShareBadge?.call();
      });
    }
  }

  void _triggerShareForBadge(String badgeId) {
    final palette = MoneykuPalette.fromSettings(data.settings);
    final rep = data.report;
    final st = data.streak;
    final now = DateTime.now();
    final ymPrefix = '${now.year}-${now.month.toString().padLeft(2, '0')}';
    final monthName = _kMonthsId[now.month - 1];
    final streakDays = (st['current_streak'] as num?)?.toInt() ?? 0;
    final levelDef = _levelForDays(streakDays);
    final currentStageIndex = math.max(0, _kStages.indexWhere((s) => s.key == levelDef.stageKey));
    final nextStage = currentStageIndex + 1 < _kStages.length ? _kStages[currentStageIndex + 1] : null;
    final daysToNext = nextStage != null ? math.max(0, nextStage.minDays - streakDays) : 0;
    final monthTx = data.transactions
        .where((t) => t.mode == widget.mode && t.approvalStatus == 'approved' && t.date.startsWith(ymPrefix))
        .toList();
    final loggedDaysSet = monthTx.map((t) => t.date).toSet();
    final hasEnoughData = monthTx.length >= 3 && rep.monthlyIncome > 0;
    final mood = _moodKey(rep.score, hasEnoughData);
    final moodLabel = _moodLabel(mood);
    final subjects = _buildSubjects(rep);
    final verdictLabel = rep.score >= 75
        ? 'Naik kelas'
        : rep.score >= _kKkm
            ? 'Stabil'
            : 'Remedial';
    final earnedIds = resolveEarnedBadgeIds(data).toList();
    final showcaseIds = resolveShowcaseIds(data, earnedIds.toSet());
    _openShareModal(
      context,
      palette,
      streakDays: streakDays,
      levelDef: levelDef,
      rep: rep,
      year: now.year,
      monthName: monthName,
      mood: mood,
      moodLabel: moodLabel,
      verdictLabel: verdictLabel,
      hasEnoughData: hasEnoughData,
      subjects: subjects,
      presentDays: loggedDaysSet.length,
      elapsedDays: now.day,
      nextStageName: nextStage?.label,
      daysToNext: daysToNext,
      badges: earnedIds,
      showcaseIds: showcaseIds,
      initialKind: 'lencana',
      initialBadgeId: badgeId,
    );
  }

  _LevelDef _levelForDays(int days) {
    _LevelDef current = _kLevels.first;
    for (final lv in _kLevels) {
      if (days >= lv.minDays) current = lv;
    }
    return current;
  }

  String _moodKey(int score, bool hasEnoughData) {
    if (!hasEnoughData) return 'noData';
    if (score >= 65) return 'happy';
    if (score >= 50) return 'okay';
    if (score >= 35) return 'tired';
    return 'sick';
  }

  String _moodLabel(String mood) => switch (mood) {
        'happy' => 'Segar',
        'okay' => 'Biasa',
        'tired' => 'Lemes',
        'sick' => 'Sakit',
        _ => 'Belum cukup data',
      };

  String _mascotSpeech(String mood, bool isTodayNoSpend) {
    if (isTodayNoSpend) {
      return 'Aman sih, hari ini nggak ada pengeluaran. Aku bangga sama kamu!';
    }
    return switch (mood) {
      'happy' => 'Emas kita aman bulan ini. Aku bangga sama kamu.',
      'okay' => 'Aman sih. Tapi gudangku masih muat banyak, lho.',
      'tired' => 'Lemes… tanggal tua kerasa banget. Tahan checkout dulu, ya.',
      'sick' => 'Aku meriang. Bulan ini keluar lebih banyak dari yang masuk.',
      _ => 'Catatanmu bulan ini masih sedikit, aku belum bisa cek kesehatan.',
    };
  }

  List<_RaporSubject> _buildSubjects(HealthReportModel rep) {
    final savingsScore = (rep.savingsRatePct * 3.5).round().clamp(0, 100);

    int goalScore = 70;
    final modeGoals = data.goals.where((g) => g.mode == widget.mode).toList();
    if (modeGoals.isNotEmpty) {
      double totalPct = 0;
      for (final g in modeGoals) {
        totalPct += g.targetAmount > 0 ? (g.currentAmount * 100.0 / g.targetAmount).clamp(0.0, 100.0) : 100.0;
      }
      goalScore = (totalPct / modeGoals.length).round().clamp(0, 100);
    }

    int budgetScore = 70;
    if (rep.totalBudget > 0) {
      if (rep.monthlyExpense <= rep.totalBudget) {
        final headroom = ((rep.totalBudget - rep.monthlyExpense) / rep.totalBudget * 30).round();
        budgetScore = (75 + headroom).clamp(0, 100);
      } else {
        final ratio = rep.totalBudget / math.max(1, rep.monthlyExpense);
        budgetScore = (ratio * 70).round().clamp(0, 100);
      }
    }

    int debtScore = 100;
    if (rep.liabilities > 0) {
      final base = math.max(1, rep.monthlyIncome + rep.liquidAssets);
      final burden = rep.liabilities / base;
      debtScore = (100 - (burden * 65).round()).clamp(10, 100);
    }

    final efScore = rep.emergencyFundTarget > 0
        ? (rep.emergencyFundCovered * 100 / rep.emergencyFundTarget).round().clamp(0, 100)
        : 70;

    return [
      _RaporSubject(
        key: 'savingsRate',
        name: 'Tabungan',
        weight: 30,
        score: savingsScore,
        tip: 'Sisihkan di awal bulan, bukan dari sisa.',
      ),
      _RaporSubject(
        key: 'goalProgress',
        name: 'Target',
        weight: 25,
        score: goalScore,
        tip: 'Target belum banyak bergerak. Setoran kecil tetap dihitung.',
      ),
      _RaporSubject(
        key: 'budgetAdherence',
        name: 'Anggaran',
        weight: 20,
        score: budgetScore,
        tip: 'Ada anggaran yang jebol. Cek kategori yang paling boros.',
      ),
      _RaporSubject(
        key: 'debtHealth',
        name: 'Utang',
        weight: 15,
        score: debtScore,
        tip: 'Cicilan memakan porsi besar dari pemasukan.',
      ),
      _RaporSubject(
        key: 'emergencyFund',
        name: 'Dana darurat',
        weight: 10,
        score: efScore,
        tip: 'Dana darurat belum cukup menutup beberapa bulan pengeluaran.',
      ),
    ];
  }

  void _toggleNoSpendDate(BuildContext context, String dateStr, bool alreadyMarked, int newStreakDays) {
    try {
      final res = RustBridge.instance.call('toggle_no_spend', {'date': dateStr, 'mode': widget.mode});
      onRefresh();
      final actualStreak = (res['current_streak'] as num?)?.toInt() ?? newStreakDays;
      final msg = alreadyMarked
          ? 'Tersimpan. Tanda tanpa belanja dicabut.'
          : (dateStr == DateTime.now().toIso8601String().substring(0, 10)
              ? 'Hari ini terhitung. Streak $actualStreak hari.'
              : '${_formatDateLongId(dateStr)} ditandai. Streak $actualStreak hari.');
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
    }
  }

  void _showNoSpendActionSheet(
    BuildContext context,
    MoneykuPalette palette, {
    required String dateStr,
    required bool isToday,
    required bool isMarked,
    required int streakDays,
    required int monthNoSpendCount,
    required int estimatedSaved,
  }) {
    final expensesOnDay = data.transactions
        .where((t) =>
            t.date == dateStr &&
            t.txType == 'expense' &&
            t.mode == widget.mode &&
            t.approvalStatus == 'approved')
        .toList();
    final spendTx = expensesOnDay.isNotEmpty ? expensesOnDay.first : null;
    final hasSpend = spendTx != null;

    showModalBottomSheet(
      context: context,
      backgroundColor: palette.sheetBg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 18, 22, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      isMarked
                          ? (isToday ? 'Hari ini tanpa belanja' : 'Kemarin tanpa belanja')
                          : (isToday ? 'Hari ini tanpa belanja?' : 'Kemarin tanpa belanja?'),
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: palette.sheetFg),
                    ),
                  ),
                  if (isMarked)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: palette.sheetCard,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        isToday ? 'SEMENTARA' : 'FINAL',
                        style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: palette.sheetMute),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 2),
              Text(
                _formatDateLongId(dateStr),
                style: TextStyle(fontSize: 13, color: palette.sheetMute),
              ),
              const SizedBox(height: 14),
              if (isMarked) ...[
                Text(
                  isToday
                      ? (estimatedSaved > 0
                          ? 'Final pukul 24.00. Siklus ini $monthNoSpendCount hari tanpa belanja, sekitar ± ${fmtRp(estimatedSaved)} tidak keluar.'
                          : 'Final pukul 24.00. Siklus ini $monthNoSpendCount hari tanpa belanja.')
                      : 'Tanda tanpa belanja untuk kemarin sudah final.',
                  style: TextStyle(fontSize: 13.5, color: palette.sheetMute, height: 1.45),
                ),
                const SizedBox(height: 16),
                OutlinedButton(
                  onPressed: () {
                    Navigator.of(ctx).pop();
                    _toggleNoSpendDate(context, dateStr, true, streakDays);
                  },
                  style: OutlinedButton.styleFrom(
                    foregroundColor: palette.sheetFg,
                    side: BorderSide(color: palette.sheetLine),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  child: const Text('Urungkan', style: TextStyle(fontWeight: FontWeight.w700)),
                ),
              ] else ...[
                _NoSpendCheckRow(
                  ok: !hasSpend,
                  text: hasSpend
                      ? 'Ada ${spendTx.description} ${fmtRp(spendTx.amount)} di tanggal itu, jadi tidak bisa ditandai.'
                      : (isToday
                          ? 'Belum ada pengeluaran tercatat hari ini'
                          : 'Belum ada pengeluaran tercatat kemarin'),
                  palette: palette,
                ),
                const SizedBox(height: 8),
                _NoSpendCheckRow(
                  ok: true,
                  text: 'Tidak ada transaksi dari notifikasi yang menunggu',
                  palette: palette,
                ),
                const SizedBox(height: 12),
                Text(
                  isToday
                      ? 'Tanda ini sementara sampai 24.00 dan dicabut otomatis kalau ada pengeluaran bertanggal hari ini.'
                      : 'Tanda untuk kemarin langsung final, karena hari itu sudah lewat.',
                  style: TextStyle(fontSize: 12.5, color: palette.sheetMute, height: 1.4),
                ),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: hasSpend
                      ? null
                      : () {
                          Navigator.of(ctx).pop();
                          _toggleNoSpendDate(context, dateStr, false, streakDays);
                        },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: palette.sheetFg,
                    foregroundColor: palette.sheetBg,
                    disabledBackgroundColor: palette.sheetCard,
                    disabledForegroundColor: palette.sheetMute,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(vertical: 15),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  child: Text(
                    isToday ? 'Ya, hari ini tanpa belanja' : 'Ya, kemarin tanpa belanja',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
                const SizedBox(height: 8),
                ElevatedButton(
                  onPressed: () {
                    Navigator.of(ctx).pop();
                    widget.onOpenCatatForDate?.call(dateStr);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: palette.sheetCard,
                    foregroundColor: palette.sheetFg,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(vertical: 15),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  child: const Text('Ada, catat sekarang', style: TextStyle(fontWeight: FontWeight.w700)),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  void _showLoggedDaySheet(BuildContext context, MoneykuPalette palette, String dateStr, bool isNs) {
    final dayTxs = data.transactions
        .where((t) => t.date == dateStr && t.mode == widget.mode && t.approvalStatus == 'approved')
        .toList();
    showModalBottomSheet(
      context: context,
      backgroundColor: palette.sheetBg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 20, 22, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _formatDateLongId(dateStr),
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: palette.sheetFg),
              ),
              const SizedBox(height: 6),
              Text(
                isNs
                    ? 'Ditandai Tanpa Belanja (Final). Tidak ada pengeluaran tercatat pada hari ini.'
                    : '${dayTxs.length} transaksi tercatat pada tanggal ini.',
                style: TextStyle(fontSize: 13.5, color: palette.sheetMute, height: 1.4),
              ),
              if (dayTxs.isNotEmpty) ...[
                const SizedBox(height: 12),
                for (final t in dayTxs.take(4))
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            t.description,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: palette.sheetFg),
                          ),
                        ),
                        Text(
                          fmtRp(t.amount),
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: t.txType == 'income' ? palette.posColor : palette.sheetFg,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: palette.sheetFg,
                    foregroundColor: palette.sheetBg,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  child: const Text('Tutup', style: TextStyle(fontWeight: FontWeight.w700)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _useShield(BuildContext context) {
    try {
      RustBridge.instance.call('use_shield', {});
      onRefresh();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Perisai berhasil dipakai untuk menjaga streak!')),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
    }
  }

  void _showTooOldDayDialog(BuildContext context, MoneykuPalette palette, String dateStr, int shields) {
    showModalBottomSheet(
      context: context,
      backgroundColor: palette.sheetBg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(22, 20, 22, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${_formatDateLongId(dateStr)} tidak bisa ditandai',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: palette.sheetFg),
            ),
            const SizedBox(height: 8),
            Text(
              'Hari tanpa belanja hanya bisa ditandai untuk hari ini dan kemarin, supaya catatanmu tetap jujur.',
              style: TextStyle(fontSize: 13.5, color: palette.sheetMute, height: 1.45),
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: palette.sheetCard,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                children: [
                  Icon(Icons.shield_rounded, color: palette.accent, size: 22),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Perisai menjaga streak',
                          style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: palette.sheetFg),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Bolos sehari, satu perisai terpakai ($shields tersisa).',
                          style: TextStyle(fontSize: 12.5, color: palette.sheetMute),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => Navigator.of(ctx).pop(),
                style: ElevatedButton.styleFrom(
                  backgroundColor: palette.sheetFg,
                  foregroundColor: palette.sheetBg,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                child: const Text('Tutup', style: TextStyle(fontWeight: FontWeight.w700)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _openShareModal(
    BuildContext context,
    MoneykuPalette palette, {
    required int streakDays,
    required _LevelDef levelDef,
    required HealthReportModel rep,
    required int year,
    required String monthName,
    required String mood,
    required String moodLabel,
    required String verdictLabel,
    required bool hasEnoughData,
    required List<_RaporSubject> subjects,
    required int presentDays,
    required int elapsedDays,
    required String? nextStageName,
    required int daysToNext,
    required List<String> badges,
    List<String> showcaseIds = const [],
    String? initialKind,
    String? initialBadgeId,
  }) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: palette.sheetBg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (_) => _ShareCardSheet(
        palette: palette,
        streakDays: streakDays,
        levelDef: levelDef,
        rep: rep,
        year: year,
        monthName: monthName,
        mood: mood,
        moodLabel: moodLabel,
        verdictLabel: verdictLabel,
        hasEnoughData: hasEnoughData,
        subjects: subjects,
        presentDays: presentDays,
        elapsedDays: elapsedDays,
        nextStageName: nextStageName,
        daysToNext: daysToNext,
        badges: badges,
        showcaseIds: showcaseIds,
        initialKind: initialKind,
        initialBadgeId: initialBadgeId,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = MoneykuPalette.fromSettings(data.settings);
    final rep = data.report;
    final st = data.streak;
    final now = DateTime.now();
    final today = '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
    final yesterdayDt = now.subtract(const Duration(days: 1));
    final yesterday =
        '${yesterdayDt.year}-${yesterdayDt.month.toString().padLeft(2, '0')}-${yesterdayDt.day.toString().padLeft(2, '0')}';
    final ymPrefix = '${now.year}-${now.month.toString().padLeft(2, '0')}';
    final monthName = _kMonthsId[now.month - 1];

    final noSpendDates = Set<String>.from(List<String>.from(st['no_spend_dates'] as List? ?? []));
    final isTodayNoSpend = noSpendDates.contains(today);
    final badges = resolveEarnedBadgeIds(data).toList();
    final showcaseIds = resolveShowcaseIds(data, badges.toSet());
    final streakDays = (st['current_streak'] as num?)?.toInt() ?? 0;
    final shields = (st['shields_available'] as num?)?.toInt() ?? 0;

    final levelDef = _levelForDays(streakDays);
    final currentStageIndex = math.max(0, _kStages.indexWhere((s) => s.key == levelDef.stageKey));
    final nextStage = currentStageIndex + 1 < _kStages.length ? _kStages[currentStageIndex + 1] : null;
    final currStageMin = _kStages[currentStageIndex].minDays;
    final double stageProgress = nextStage != null
        ? ((streakDays - currStageMin) / math.max(1, nextStage.minDays - currStageMin)).clamp(0.0, 1.0)
        : 1.0;
    final daysToNext = nextStage != null ? math.max(0, nextStage.minDays - streakDays) : 0;

    final monthTx = data.transactions
        .where((t) => t.mode == widget.mode && t.approvalStatus == 'approved' && t.date.startsWith(ymPrefix))
        .toList();
    final loggedDaysSet = monthTx.map((t) => t.date).toSet();
    final monthExpenseTx = monthTx.where((t) => t.txType == 'expense').toList();
    final hasEnoughData = monthTx.length >= 3 && rep.monthlyIncome > 0;
    final mood = _moodKey(rep.score, hasEnoughData);
    final moodLabel = _moodLabel(mood);
    final speech = _mascotSpeech(mood, isTodayNoSpend);

    final subjects = _buildSubjects(rep);
    final weakest = subjects.reduce((a, b) => a.score <= b.score ? a : b);
    final verdictLabel = rep.score >= 75
        ? 'Naik kelas'
        : rep.score >= _kKkm
            ? 'Stabil'
            : 'Remedial';
    final verdictColor = rep.score >= 75
        ? palette.sheetFg
        : rep.score >= _kKkm
            ? palette.sheetMute
            : palette.negColor;

    final monthNoSpendCount = noSpendDates.where((d) => d.startsWith(ymPrefix)).length;
    final avgDailyExpense = now.day > 0 ? (rep.monthlyExpense / now.day).round() : 0;
    final estimatedSaved = avgDailyExpense * monthNoSpendCount;

    final daysInMonth = DateTime(now.year, now.month + 1, 0).day;
    final firstWeekdayOffset = (DateTime(now.year, now.month, 1).weekday + 6) % 7;

    return Scaffold(
      backgroundColor: palette.sheetBg,
      body: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: MoneykuHeroBackdrop(
              palette: palette,
              child: Stack(
                children: [
                  Positioned.fill(
                    child: IgnorePointer(
                      child: CustomPaint(
                        painter: _PixelGridPainter(
                          color: palette.heroFg.withValues(alpha: 0.045),
                        ),
                      ),
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SafeArea(
                        bottom: false,
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  MoneykuCircleBtn(
                                    icon: Icons.arrow_back_rounded,
                                    onTap: onBack,
                                    bg: palette.heroSurface,
                                    fg: palette.heroFg,
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Text(
                                      'Moku',
                                      style: TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.w700,
                                        color: palette.heroFg,
                                      ),
                                    ),
                                  ),
                                  MoneykuCircleBtn(
                                    icon: Icons.ios_share_rounded,
                                    onTap: () => _openShareModal(
                                      context,
                                      palette,
                                      streakDays: streakDays,
                                      levelDef: levelDef,
                                      rep: rep,
                                      year: now.year,
                                      monthName: monthName,
                                      mood: mood,
                                      moodLabel: moodLabel,
                                      verdictLabel: verdictLabel,
                                      hasEnoughData: hasEnoughData,
                                      subjects: subjects,
                                      presentDays: loggedDaysSet.length,
                                      elapsedDays: now.day,
                                      nextStageName: nextStage?.label,
                                      daysToNext: daysToNext,
                                      badges: badges,
                                      showcaseIds: showcaseIds,
                                    ),
                                    bg: palette.heroSurface,
                                    fg: palette.heroFg,
                                  ),
                                ],
                              ),
                              const SizedBox(height: 14),
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text(
                                    '$streakDays',
                                    style: TextStyle(
                                      fontSize: 84,
                                      fontWeight: FontWeight.w800,
                                      color: palette.accent,
                                      height: 0.85,
                                      letterSpacing: -3,
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Container(
                                    margin: const EdgeInsets.only(bottom: 4),
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                    decoration: BoxDecoration(
                                      color: palette.accent,
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Text(
                                      'HARI STREAK',
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w800,
                                        color: palette.accentOnColor,
                                        letterSpacing: 0.4,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 16),
                              _HeroMetaRow(
                                label: 'Tahap',
                                value: 'Lv${levelDef.level} · ${levelDef.name}',
                                palette: palette,
                              ),
                              const SizedBox(height: 5),
                              _HeroMetaRow(
                                label: 'Health',
                                value: hasEnoughData ? '${rep.score} · $moodLabel' : 'Belum cukup data',
                                palette: palette,
                              ),
                              const SizedBox(height: 5),
                              _HeroMetaRow(
                                label: 'Perisai',
                                value: '$shields sisa',
                                palette: palette,
                              ),
                              const SizedBox(height: 12),
                              Align(
                                alignment: Alignment.centerRight,
                                child: Padding(
                                  padding: const EdgeInsets.only(right: 48),
                                  child: _PixelSpeechBubble(
                                    text: speech,
                                    palette: palette,
                                  ),
                                ),
                              ),
                              Center(
                                child: MokuMascotImage(
                                  level: levelDef.level,
                                  useGif: true,
                                  size: 180,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      CustomPaint(
                        size: const Size(double.infinity, 24),
                        painter: _PixelHillPainter(fillColor: palette.sheetBg),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Container(
              color: palette.sheetBg,
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 124),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // 1. Jalur Evolusi (4-Stage Card matching base grid-cols-4)
                  Container(
                    padding: const EdgeInsets.fromLTRB(14, 16, 14, 14),
                    decoration: BoxDecoration(
                      color: palette.sheetCard,
                      borderRadius: BorderRadius.circular(22),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Stack(
                          alignment: Alignment.topCenter,
                          children: [
                            Positioned(
                              top: 25,
                              left: 36,
                              right: 36,
                              child: Container(
                                height: 3,
                                decoration: BoxDecoration(
                                  color: palette.sheetFg.withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: FractionallySizedBox(
                                  alignment: Alignment.centerLeft,
                                  widthFactor: (currentStageIndex / (_kStages.length - 1)).clamp(0.0, 1.0),
                                  child: Container(
                                    decoration: BoxDecoration(
                                      color: palette.sheetFg,
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            Row(
                              children: [
                                for (int i = 0; i < _kStages.length; i++)
                                  Expanded(
                                    child: _StageNode(
                                      stage: _kStages[i],
                                      isCurrent: i == currentStageIndex,
                                      isPassed: i < currentStageIndex,
                                      isLocked: i > currentStageIndex,
                                      palette: palette,
                                    ),
                                  ),
                              ],
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        Text(
                          nextStage != null
                              ? '$daysToNext hari menuju ${nextStage.label}'
                              : 'Tahap tertinggi. Jaga streak-nya.',
                          style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w500, color: palette.sheetMute),
                        ),
                        const SizedBox(height: 6),
                        GlassProgressBar(
                          progress: stageProgress,
                          color: palette.sheetFg,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 22),

                  // 2. Rapor Bulanan (Monthly Health Breakdown with 5 weights & KKM)
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Rapor $monthName',
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: palette.sheetFg),
                        ),
                      ),
                      Transform.rotate(
                        angle: -0.09,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(
                              color: hasEnoughData ? verdictColor : palette.sheetMute,
                              width: 1.8,
                            ),
                          ),
                          child: Text(
                            hasEnoughData ? verdictLabel : 'Belum lengkap',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: hasEnoughData ? verdictColor : palette.sheetMute,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    hasEnoughData ? '${rep.score} · $moodLabel (${rep.grade})' : 'Belum cukup data bulan ini',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: palette.sheetMute),
                  ),
                  const SizedBox(height: 12),
                  if (!hasEnoughData)
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: palette.sheetCard,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Catatan $monthName belum cukup',
                            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: palette.sheetFg),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Moku butuh minimal 3 transaksi dan satu pemasukan untuk menghitung rapor kesehatan lengkap.',
                            style: TextStyle(fontSize: 13, color: palette.sheetMute, height: 1.4),
                          ),
                        ],
                      ),
                    )
                  else ...[
                    for (final s in subjects) _SubjectRow(subject: s, palette: palette),
                    const SizedBox(height: 4),
                    Text(
                      'KKM $_kKkm: nilai di bawahnya ditulis merah.',
                      style: TextStyle(fontSize: 12, color: palette.sheetMute),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Kehadiran', style: TextStyle(fontSize: 13.5, color: palette.sheetFg)),
                        Text(
                          '${loggedDaysSet.length} dari ${now.day} hari',
                          style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: palette.sheetFg),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: palette.sheetCard,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Catatan wali kelas',
                            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: palette.sheetMute),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            'Paling perlu dirawat: ${weakest.name}',
                            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: palette.sheetFg),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            weakest.tip,
                            style: TextStyle(fontSize: 13, color: palette.sheetMute, height: 1.4),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 22),

                  // 3. Hari Tanpa Belanja (exact match of base NoSpend un + ve)
                  Text(
                    'Hari tanpa belanja',
                    style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700, color: palette.sheetFg),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                          decoration: BoxDecoration(
                            color: palette.sheetCard,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '$monthNoSpendCount hari',
                                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: palette.sheetFg),
                              ),
                              Text(
                                'tanpa belanja',
                                style: TextStyle(fontSize: 12, color: palette.sheetMute),
                              ),
                            ],
                          ),
                        ),
                      ),
                      if (avgDailyExpense > 0) ...[
                        const SizedBox(width: 10),
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                            decoration: BoxDecoration(
                              color: palette.sheetCard,
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '± ${fmtRp(estimatedSaved)}',
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: palette.sheetFg),
                                ),
                                Text(
                                  'tidak keluar',
                                  style: TextStyle(fontSize: 12, color: palette.sheetMute),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    monthExpenseTx.isNotEmpty
                        ? '$monthNoSpendCount × rata-rata pengeluaran harianmu ${fmtRp(avgDailyExpense)}.'
                        : 'Perkiraan uang yang tidak keluar muncul setelah ada 14 hari data.',
                    style: TextStyle(fontSize: 12, color: palette.sheetMute, height: 1.35),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: const ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min']
                        .map(
                          (d) => Expanded(
                            child: Center(
                              child: Text(
                                d,
                                style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Color(0xFF71717A)),
                              ),
                            ),
                          ),
                        )
                        .toList(),
                  ),
                  const SizedBox(height: 6),
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: firstWeekdayOffset + daysInMonth,
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 7,
                      mainAxisSpacing: 5,
                      crossAxisSpacing: 5,
                    ),
                    itemBuilder: (context, idx) {
                      if (idx < firstWeekdayOffset) return const SizedBox.shrink();
                      final day = idx - firstWeekdayOffset + 1;
                      final dateStr = '$ymPrefix-${day.toString().padLeft(2, '0')}';
                      final isFuture = day > now.day;
                      final isToday = dateStr == today;
                      final isNs = noSpendDates.contains(dateStr);
                      final hasLog = loggedDaysSet.contains(dateStr);

                      // Map to exact 6 states in base: ns, prov, log, today, miss, future
                      Color bg = Colors.transparent;
                      Color fg = palette.sheetFg;
                      Border? border;

                      if (isFuture) {
                        fg = palette.sheetMute.withValues(alpha: 0.45);
                      } else if (isNs && isToday) {
                        // prov (Sementara: crisp 2px outline until 24.00)
                        border = Border.all(color: palette.sheetFg, width: 2.0);
                      } else if (isNs) {
                        // ns (Tanpa belanja: confirmed solid fill)
                        bg = palette.sheetFg;
                        fg = palette.sheetBg;
                      } else if (hasLog) {
                        // log (Ada catatan)
                        bg = palette.sheetCard;
                      } else if (isToday) {
                        // today (unmarked)
                        border = Border.all(color: palette.sheetFg, width: 1.2);
                      } else {
                        // miss (Bolos)
                        fg = palette.sheetMute;
                        border = Border.all(color: palette.sheetMute.withValues(alpha: 0.45));
                      }

                      return Material(
                        color: Colors.transparent,
                        child: InkWell(
                          borderRadius: BorderRadius.circular(10),
                          onTap: isFuture
                              ? null
                              : () {
                                  if (dateStr == today || dateStr == yesterday) {
                                    _showNoSpendActionSheet(
                                      context,
                                      palette,
                                      dateStr: dateStr,
                                      isToday: dateStr == today,
                                      isMarked: isNs,
                                      streakDays: streakDays,
                                      monthNoSpendCount: monthNoSpendCount,
                                      estimatedSaved: estimatedSaved,
                                    );
                                  } else if (isNs || hasLog) {
                                    _showLoggedDaySheet(context, palette, dateStr, isNs);
                                  } else {
                                    _showTooOldDayDialog(context, palette, dateStr, shields);
                                  }
                                },
                          child: Container(
                            decoration: BoxDecoration(
                              color: bg,
                              border: border,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              '$day',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: isNs || isToday ? FontWeight.w700 : FontWeight.w500,
                                color: fg,
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 12,
                    runSpacing: 6,
                    children: [
                      _LegendDot(label: 'Tanpa belanja', color: palette.sheetFg, palette: palette),
                      _LegendDot(
                        label: 'Sementara',
                        color: Colors.transparent,
                        borderColor: palette.sheetFg,
                        borderWidth: 2,
                        palette: palette,
                      ),
                      _LegendDot(label: 'Ada catatan', color: palette.sheetCard, palette: palette),
                      _LegendDot(
                        label: 'Bolos',
                        color: Colors.transparent,
                        borderColor: palette.sheetMute.withValues(alpha: 0.55),
                        palette: palette,
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (isTodayNoSpend)
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: palette.sheetCard,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Text(
                                      'Hari ini tanpa belanja',
                                      style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: palette.sheetFg),
                                    ),
                                    const SizedBox(width: 6),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: palette.sheetBg,
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: Text(
                                        'SEMENTARA',
                                        style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w800, color: palette.sheetMute),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Final pukul 24.00. Siklus ini $monthNoSpendCount hari tanpa belanja.',
                                  style: TextStyle(fontSize: 12, color: palette.sheetMute),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          OutlinedButton(
                            onPressed: () => _showNoSpendActionSheet(
                              context,
                              palette,
                              dateStr: today,
                              isToday: true,
                              isMarked: true,
                              streakDays: streakDays,
                              monthNoSpendCount: monthNoSpendCount,
                              estimatedSaved: estimatedSaved,
                            ),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: palette.sheetFg,
                              side: BorderSide(color: palette.sheetLine),
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                            ),
                            child: const Text('Urungkan', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
                          ),
                        ],
                      ),
                    )
                  else
                    OutlinedButton.icon(
                      onPressed: () => _showNoSpendActionSheet(
                        context,
                        palette,
                        dateStr: today,
                        isToday: true,
                        isMarked: false,
                        streakDays: streakDays,
                        monthNoSpendCount: monthNoSpendCount,
                        estimatedSaved: estimatedSaved,
                      ),
                      icon: const Icon(Icons.eco_rounded, size: 18),
                      label: const Text(
                        'Hari ini tanpa belanja',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: palette.sheetFg,
                        side: BorderSide(color: palette.sheetLine),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                    ),
                  const SizedBox(height: 18),

                  // 4. Perisai Menjaga Streak Card
                  InkWell(
                    borderRadius: BorderRadius.circular(18),
                    onTap: shields > 0 ? () => _useShield(context) : null,
                    child: Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: palette.sheetCard,
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.shield_rounded, color: palette.sheetFg, size: 24),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Perisai menjaga streak',
                                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: palette.sheetFg),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Bolos sehari, satu perisai terpakai. Moku tidak jatuh sakit karena lupa mencatat.',
                                  style: TextStyle(fontSize: 12.5, color: palette.sheetMute, height: 1.35),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                            decoration: BoxDecoration(
                              color: palette.sheetFg,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              shields > 0 ? 'Pakai ($shields)' : '0 sisa',
                              style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: palette.sheetBg),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 22),

                  // 5. Rak Lencana & Etalase (15 Pixel Coins matching base)
                  LencanaRackSection(
                    data: data,
                    palette: palette,
                    onRefresh: onRefresh,
                    onShareBadge: (badgeId) => _openShareModal(
                      context,
                      palette,
                      streakDays: streakDays,
                      levelDef: levelDef,
                      rep: rep,
                      year: now.year,
                      monthName: monthName,
                      mood: mood,
                      moodLabel: moodLabel,
                      verdictLabel: verdictLabel,
                      hasEnoughData: hasEnoughData,
                      subjects: subjects,
                      presentDays: loggedDaysSet.length,
                      elapsedDays: now.day,
                      nextStageName: nextStage?.label,
                      daysToNext: daysToNext,
                      badges: badges,
                      showcaseIds: showcaseIds,
                      initialKind: 'lencana',
                      initialBadgeId: badgeId,
                    ),
                  ),

                  const SizedBox(height: 22),

                  // 6. Bagikan Rapor / Streak Primary CTA (matching base bottom lime button)
                  ElevatedButton(
                    onPressed: () => _openShareModal(
                      context,
                      palette,
                      streakDays: streakDays,
                      levelDef: levelDef,
                      rep: rep,
                      year: now.year,
                      monthName: monthName,
                      mood: mood,
                      moodLabel: moodLabel,
                      verdictLabel: verdictLabel,
                      hasEnoughData: hasEnoughData,
                      subjects: subjects,
                      presentDays: loggedDaysSet.length,
                      elapsedDays: now.day,
                      nextStageName: nextStage?.label,
                      daysToNext: daysToNext,
                      badges: badges,
                      showcaseIds: showcaseIds,
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: palette.accent,
                      foregroundColor: palette.accentOnColor,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      elevation: 0,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                    ),
                    child: Text(
                      hasEnoughData ? 'Bagikan rapor' : 'Bagikan streak',
                      style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroMetaRow extends StatelessWidget {
  final String label;
  final String value;
  final MoneykuPalette palette;

  const _HeroMetaRow({
    required this.label,
    required this.value,
    required this.palette,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: [
        SizedBox(
          width: 88,
          child: Text(
            label,
            style: TextStyle(fontSize: 13.5, color: palette.heroMute, fontWeight: FontWeight.w500),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: TextStyle(fontSize: 15.5, color: palette.heroFg, fontWeight: FontWeight.w600),
          ),
        ),
      ],
    );
  }
}

class _PixelSpeechBubble extends StatelessWidget {
  final String text;
  final MoneykuPalette palette;

  const _PixelSpeechBubble({required this.text, required this.palette});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          constraints: const BoxConstraints(maxWidth: 266),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: palette.sheetBg,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: palette.heroBg, width: 2),
          ),
          child: Text(
            text,
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
              color: palette.sheetFg,
              height: 1.38,
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(right: 46),
          child: CustomPaint(
            size: const Size(18, 9),
            painter: _BubblePointerPainter(fillColor: palette.sheetBg),
          ),
        ),
      ],
    );
  }
}

class _BubblePointerPainter extends CustomPainter {
  final Color fillColor;
  const _BubblePointerPainter({required this.fillColor});

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width * 0.55, size.height)
      ..close();
    canvas.drawPath(path, Paint()..color = fillColor);
  }

  @override
  bool shouldRepaint(covariant _BubblePointerPainter old) => old.fillColor != fillColor;
}

class _PixelGridPainter extends CustomPainter {
  final Color color;
  const _PixelGridPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    const step = 36.0;
    final cols = (size.width / step).ceil();
    final rows = (size.height / step).ceil();
    for (int r = 0; r < rows; r++) {
      for (int c = 0; c < cols; c++) {
        if ((c * 73 + r * 151 + c * r * 31) % 17 < 3) {
          canvas.drawRect(Rect.fromLTWH(c * step, r * step, step, step), paint);
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant _PixelGridPainter old) => old.color != color;
}

class _PixelHillPainter extends CustomPainter {
  final Color fillColor;
  const _PixelHillPainter({required this.fillColor});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = fillColor;
    const stepW = 14.0;
    for (double x = 0; x < size.width; x += stepW) {
      final norm = ((x + stepW / 2 - size.width / 2) / (size.width * 0.58)).clamp(-1.0, 1.0);
      final arch = math.sqrt(math.max(0.0, 1.0 - norm * norm));
      final topY = (size.height * (1.0 - arch) / 6.0).round() * 6.0;
      canvas.drawRect(
        Rect.fromLTWH(x, topY.clamp(0.0, size.height - 4), stepW + 0.5, size.height - topY + 2),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _PixelHillPainter old) => old.fillColor != fillColor;
}

class _StageNode extends StatelessWidget {
  final _StageDef stage;
  final bool isCurrent;
  final bool isPassed;
  final bool isLocked;
  final MoneykuPalette palette;

  const _StageNode({
    required this.stage,
    required this.isCurrent,
    required this.isPassed,
    required this.isLocked,
    required this.palette,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          width: 52,
          height: 52,
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: isLocked ? palette.sheetLine : palette.sheetBg,
            border: isCurrent ? Border.all(color: palette.sheetFg, width: 2.5) : null,
          ),
          child: Opacity(
            opacity: isLocked ? 0.35 : 1.0,
            child: MokuMascotImage(
              level: stage.previewLevel,
              aiMode: stage.key == 'knight',
              useGif: false,
              size: 42,
            ),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          stage.label,
          style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: palette.sheetFg),
        ),
        Text(
          isPassed ? 'lewat' : stage.rangeLabel,
          style: TextStyle(fontSize: 11, color: palette.sheetMute),
        ),
      ],
    );
  }
}

class _SubjectRow extends StatelessWidget {
  final _RaporSubject subject;
  final MoneykuPalette palette;

  const _SubjectRow({required this.subject, required this.palette});

  @override
  Widget build(BuildContext context) {
    final underKkm = subject.score < _kKkm;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: RichText(
                  text: TextSpan(
                    style: TextStyle(fontSize: 13.5, color: palette.sheetFg),
                    children: [
                      TextSpan(text: subject.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                      TextSpan(
                        text: ' · bobot ${subject.weight}%',
                        style: TextStyle(fontSize: 12, color: palette.sheetMute),
                      ),
                    ],
                  ),
                ),
              ),
              Text(
                '${subject.score}',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: underKkm ? palette.negColor : palette.sheetFg,
                ),
              ),
              const SizedBox(width: 8),
              Container(
                width: 30,
                height: 26,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: underKkm ? palette.negColor.withValues(alpha: 0.14) : palette.sheetCard,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  subject.grade,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    color: underKkm ? palette.negColor : palette.sheetFg,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 5),
          GlassProgressBar(
            progress: (subject.score / 100.0).clamp(0.0, 1.0),
            over: underKkm,
            color: palette.accent,
          ),
        ],
      ),
    );
  }
}

class _NoSpendCheckRow extends StatelessWidget {
  final bool ok;
  final String text;
  final MoneykuPalette palette;

  const _NoSpendCheckRow({
    required this.ok,
    required this.text,
    required this.palette,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 20,
          height: 20,
          margin: const EdgeInsets.only(top: 1),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: ok ? palette.sheetFg : Colors.transparent,
            border: ok ? null : Border.all(color: palette.sheetMute, width: 1.5),
          ),
          alignment: Alignment.center,
          child: Icon(
            ok ? Icons.check_rounded : Icons.close_rounded,
            size: 13,
            color: ok ? palette.sheetBg : palette.sheetMute,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            text,
            style: TextStyle(fontSize: 13.5, color: palette.sheetFg, height: 1.35),
          ),
        ),
      ],
    );
  }
}

class _LegendDot extends StatelessWidget {
  final String label;
  final Color color;
  final Color? borderColor;
  final double borderWidth;
  final MoneykuPalette palette;

  const _LegendDot({
    required this.label,
    required this.color,
    this.borderColor,
    this.borderWidth = 1.0,
    required this.palette,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: color,
            border: borderColor != null ? Border.all(color: borderColor!, width: borderWidth) : null,
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        const SizedBox(width: 5),
        Text(label, style: TextStyle(fontSize: 11.5, color: palette.sheetMute)),
      ],
    );
  }
}

const List<String> _kMoneykuQrMatrix = [
  '1111111001101011101111111',
  '1000001011001110001000001',
  '1011101010111101001011101',
  '1011101011001000001011101',
  '1011101000101000101011101',
  '1000001000010000001000001',
  '1111111010101010101111111',
  '0000000011101010000000000',
  '1000001011101001111001110',
  '1100110110010101000111110',
  '0011101101101111101111011',
  '1011000101001100011001001',
  '0001101010101101101000001',
  '1000100001000001110100010',
  '1011001001111001011111011',
  '1010110001010001000101101',
  '1010011011110000111110100',
  '0000000010101110100010000',
  '1111111000010000101010001',
  '1000001000101100100010011',
  '1011101001001011111110101',
  '1011101001000010011000011',
  '1011101000011001010001101',
  '1000001001110011111110001',
  '1111111011000110110001001',
];

class _ShareCardSheet extends StatefulWidget {
  final MoneykuPalette palette;
  final int streakDays;
  final _LevelDef levelDef;
  final HealthReportModel rep;
  final int year;
  final String monthName;
  final String mood;
  final String moodLabel;
  final String verdictLabel;
  final bool hasEnoughData;
  final List<_RaporSubject> subjects;
  final int presentDays;
  final int elapsedDays;
  final String? nextStageName;
  final int daysToNext;
  final List<String> badges;
  final List<String> showcaseIds;
  final String? initialKind;
  final String? initialBadgeId;

  const _ShareCardSheet({
    required this.palette,
    required this.streakDays,
    required this.levelDef,
    required this.rep,
    required this.year,
    required this.monthName,
    required this.mood,
    required this.moodLabel,
    required this.verdictLabel,
    required this.hasEnoughData,
    required this.subjects,
    required this.presentDays,
    required this.elapsedDays,
    required this.nextStageName,
    required this.daysToNext,
    required this.badges,
    this.showcaseIds = const [],
    this.initialKind,
    this.initialBadgeId,
  });

  @override
  State<_ShareCardSheet> createState() => _ShareCardSheetState();
}

class _ShareCardSheetState extends State<_ShareCardSheet> {
  final GlobalKey _posterKey = GlobalKey();
  final TextEditingController _customCtrl = TextEditingController();
  late String _kind;
  late BadgeDef _activeBadge;
  String _format = 'story'; // 'story' | 'feed'
  String _theme = 'ink'; // 'ink' | 'accent'
  bool _showHealth = true;
  int _captionIdx = 0; // -1 for custom
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _kind = widget.initialKind ?? (widget.hasEnoughData ? 'rapor' : 'streak');
    final fallbackId = widget.badges.isNotEmpty ? widget.badges.last : kBadgeCatalog.first.id;
    _activeBadge = findBadgeById(widget.initialBadgeId ?? fallbackId) ?? kBadgeCatalog.first;
  }

  @override
  void dispose() {
    _customCtrl.dispose();
    super.dispose();
  }

  List<String> _captionsFor() {
    if (_kind == 'rapor') {
      if (!_showHealth || !widget.hasEnoughData) {
        return [
          'Rapor ${widget.monthName} sudah keluar',
          'Moku dijaga, bukan dipelihara asal',
          'Pelihara Moku, jaga dompet',
        ];
      }
      final rem = widget.subjects.where((s) => s.score < _kKkm).toList();
      final list = switch (widget.verdictLabel) {
        'Naik kelas' => [
            'Naik kelas di rapor ${widget.monthName}',
            'Rapor ${widget.monthName}: ${widget.rep.score}, Moku ${widget.moodLabel}',
            'Pelan-pelan naik kelas',
          ],
        'Remedial' => [
            'Rapor merah, streak tetap jalan',
            'Rapor ${widget.monthName}: ${widget.rep.score}, bulan depan remedial',
            'Turun dulu, naik lagi nanti',
          ],
        _ => [
            'Rapor ${widget.monthName} stabil',
            'Rapor ${widget.monthName}: ${widget.rep.score}, Moku ${widget.moodLabel}',
            'Konsisten itu juga prestasi',
          ],
      };
      if (rem.isNotEmpty) {
        list.add('Nilai ${rem.first.name} masih remedial');
      }
      return list;
    }

    if (_kind == 'lencana') {
      final bName = _activeBadge.name;
      return [
        'Lencana baru: $bName',
        '$bName masuk lemari',
        'Koleksi ${widget.badges.length} dari ${kBadgeCatalog.length}',
      ];
    }

    if (_showHealth && widget.hasEnoughData) {
      return switch (widget.mood) {
        'happy' => [
            'Moku-ku lagi sehat walafiat',
            'Moku dijaga, bukan dipelihara asal',
            '${widget.streakDays} hari nyatet tanpa bolos',
          ],
        'tired' => [
            'Moku lemes nunggu gajian',
            'Tanggal tua edition',
            'Lemes, tapi ${widget.streakDays} hari nggak bolos',
          ],
        'sick' => [
            'Moku lagi meriang, bulan depan diobatin',
            'Rapor merah, streak tetap jalan',
            '${widget.streakDays} hari nyatet, dompet masih belajar',
          ],
        _ => [
            'Moku aman, belum kenyang',
            '${widget.streakDays} hari konsisten',
            'Pelan, tapi nyatet terus',
          ],
      };
    }

    return [
      '${widget.streakDays} hari nyatet bareng Moku',
      'Moku dijaga, bukan dipelihara asal',
      'Pelihara Moku, jaga dompet',
    ];
  }

  Future<void> _exportPoster({required bool alsoCopyText}) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      String savedNote = '';
      final boundary = _posterKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
      if (boundary != null) {
        final image = await boundary.toImage(pixelRatio: 2.5);
        final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
        if (byteData != null) {
          final bytes = byteData.buffer.asUint8List();
          final filename = 'moneyku_${_kind}_${widget.monthName.toLowerCase()}_${widget.year}_$_format.png';
          Directory targetDir = Directory('/storage/emulated/0/Download');
          if (!targetDir.existsSync()) {
            targetDir = Directory.systemTemp;
          }
          final file = File('${targetDir.path}/$filename');
          await file.writeAsBytes(bytes, flush: true);
          savedNote = 'Gambar disimpan: ${file.path}';
        }
      }

      if (alsoCopyText) {
        final captions = _captionsFor();
        final headline = _captionIdx == -1 && _customCtrl.text.trim().isNotEmpty
            ? _customCtrl.text.trim()
            : captions[_captionIdx.clamp(0, captions.length - 1)];
        await Clipboard.setData(ClipboardData(text: '$headline · moneyku.app'));
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                savedNote.isNotEmpty
                    ? '$savedNote & teks bagikan disalin!'
                    : 'Teks kartu "$_kind" disalin ke clipboard!',
              ),
            ),
          );
        }
      } else if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(savedNote.isNotEmpty ? savedNote : 'Gambar siap disimpan.'),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal membuat gambar: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.palette;
    final kinds = <String>[
      'streak',
      if (widget.hasEnoughData) 'rapor',
      if (widget.badges.isNotEmpty) 'lencana',
    ];
    if (!kinds.contains(_kind)) _kind = 'streak';

    final captions = _captionsFor();
    final safeIdx = _captionIdx == -1 ? -1 : _captionIdx.clamp(0, captions.length - 1);
    final headline = safeIdx == -1 && _customCtrl.text.trim().isNotEmpty
        ? _customCtrl.text.trim()
        : captions[math.max(0, safeIdx)];

    final healthSwitchDisabled = _kind == 'lencana' || (_kind == 'streak' && !widget.hasEnoughData);
    final effectiveShowHealth = _showHealth && !healthSwitchDisabled;

    final modalTitle = switch (_kind) {
      'rapor' => 'Bagikan rapor ${widget.monthName}',
      'lencana' => 'Bagikan lencana',
      _ => 'Bagikan streak',
    };

    final showHealthHint = switch (_kind) {
      'rapor' => 'Mati: angka diganti hari hadir, mapel hanya huruf',
      'lencana' => 'Kartu lencana tidak memuat health',
      _ => 'Mati: kartu hanya berisi streak dan level',
    };

    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(18, 14, 18, 16 + bottomInset),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      modalTitle,
                      style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: p.sheetFg),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: Icon(Icons.close_rounded, color: p.sheetFg),
                  ),
                ],
              ),
              const SizedBox(height: 8),

              // Poster preview area matching base's compact preview box
              Container(
                height: 245,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: p.sheetCard,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Center(
                  child: AspectRatio(
                    aspectRatio: _format == 'story' ? 9 / 16 : 1.0,
                    child: Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.28),
                            blurRadius: 16,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: FittedBox(
                        fit: BoxFit.contain,
                        child: RepaintBoundary(
                          key: _posterKey,
                          child: _SharePosterCard(
                            palette: p,
                            isStory: _format == 'story',
                            darkTheme: _theme == 'ink',
                            kind: _kind,
                            showHealth: effectiveShowHealth,
                            headline: headline,
                            streakDays: widget.streakDays,
                            levelDef: widget.levelDef,
                            rep: widget.rep,
                            year: widget.year,
                            monthName: widget.monthName,
                            moodLabel: widget.moodLabel,
                            subjects: widget.subjects,
                            presentDays: widget.presentDays,
                            elapsedDays: widget.elapsedDays,
                            nextStageName: widget.nextStageName,
                            daysToNext: widget.daysToNext,
                            badges: widget.badges,
                            showcaseIds: widget.showcaseIds,
                            activeBadge: _activeBadge,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),

              // Kind segmented control (Streak / Rapor / Lencana)
              if (kinds.length > 1) ...[
                SegmentedButton<String>(
                  showSelectedIcon: false,
                  segments: kinds
                      .map(
                        (k) => ButtonSegment(
                          value: k,
                          label: Text(
                            k == 'rapor' ? 'Rapor' : (k == 'lencana' ? 'Lencana' : 'Streak'),
                            maxLines: 1,
                          ),
                        ),
                      )
                      .toList(),
                  selected: {_kind},
                  onSelectionChanged: (s) => setState(() {
                    _kind = s.first;
                    _captionIdx = 0;
                  }),
                ),
                const SizedBox(height: 10),
              ],

              // Format (Story/Feed) + Theme (Ink/Emerald) 2-column grid
              Row(
                children: [
                  Expanded(
                    child: SegmentedButton<String>(
                      showSelectedIcon: false,
                      segments: const [
                        ButtonSegment(value: 'story', label: Text('Story', maxLines: 1)),
                        ButtonSegment(value: 'feed', label: Text('Feed', maxLines: 1)),
                      ],
                      selected: {_format},
                      onSelectionChanged: (s) => setState(() => _format = s.first),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: SegmentedButton<String>(
                      showSelectedIcon: false,
                      segments: const [
                        ButtonSegment(value: 'ink', label: Text('Gelap', maxLines: 1)),
                        ButtonSegment(value: 'accent', label: Text('Mint', maxLines: 1)),
                      ],
                      selected: {_theme},
                      onSelectionChanged: (s) => setState(() => _theme = s.first),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),

              // Show Health switch + hint
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Tampilkan health',
                          style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: p.sheetFg),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          showHealthHint,
                          style: TextStyle(fontSize: 11.5, color: p.sheetMute),
                        ),
                      ],
                    ),
                  ),
                  Switch.adaptive(
                    value: effectiveShowHealth,
                    onChanged: healthSwitchDisabled
                        ? null
                        : (v) => setState(() {
                              _showHealth = v;
                              if (_captionIdx >= 0) _captionIdx = 0;
                            }),
                  ),
                ],
              ),
              const SizedBox(height: 10),

              // Caption preset pills + Tulis sendiri
              Text(
                'Kalimat',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: p.sheetMute),
              ),
              const SizedBox(height: 6),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (int i = 0; i < captions.length; i++) ...[
                      ChoiceChip(
                        label: Text(captions[i], style: const TextStyle(fontSize: 12.5)),
                        selected: safeIdx == i,
                        onSelected: (_) => setState(() => _captionIdx = i),
                      ),
                      const SizedBox(width: 6),
                    ],
                    ChoiceChip(
                      label: const Text('Tulis sendiri', style: TextStyle(fontSize: 12.5)),
                      selected: safeIdx == -1,
                      onSelected: (_) => setState(() => _captionIdx = -1),
                    ),
                  ],
                ),
              ),
              if (safeIdx == -1) ...[
                const SizedBox(height: 8),
                TextField(
                  controller: _customCtrl,
                  maxLength: 60,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    hintText: 'Tulis kalimatmu',
                    filled: true,
                    fillColor: p.sheetCard,
                    counterText: '',
                    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 14),

              // Action footer: Simpan gambar + Bagikan (matching base's Xt footer)
              Row(
                children: [
                  Expanded(
                    flex: 2,
                    child: OutlinedButton(
                      onPressed: _busy ? null : () => _exportPoster(alsoCopyText: false),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: p.sheetFg,
                        side: BorderSide(color: p.sheetLine),
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                      child: const Text(
                        'Simpan gambar',
                        maxLines: 1,
                        style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 3,
                    child: ElevatedButton(
                      onPressed: _busy ? null : () => _exportPoster(alsoCopyText: true),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: p.accent,
                        foregroundColor: p.accentOnColor,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        elevation: 0,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                      child: Text(
                        _busy ? 'Memproses...' : 'Bagikan',
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SharePosterCard extends StatelessWidget {
  final MoneykuPalette palette;
  final bool isStory;
  final bool darkTheme;
  final String kind;
  final bool showHealth;
  final String headline;
  final int streakDays;
  final _LevelDef levelDef;
  final HealthReportModel rep;
  final int year;
  final String monthName;
  final String moodLabel;
  final List<_RaporSubject> subjects;
  final int presentDays;
  final int elapsedDays;
  final String? nextStageName;
  final int daysToNext;
  final List<String> badges;
  final List<String> showcaseIds;
  final BadgeDef activeBadge;

  const _SharePosterCard({
    required this.palette,
    required this.isStory,
    required this.darkTheme,
    required this.kind,
    required this.showHealth,
    required this.headline,
    required this.streakDays,
    required this.levelDef,
    required this.rep,
    required this.year,
    required this.monthName,
    required this.moodLabel,
    required this.subjects,
    required this.presentDays,
    required this.elapsedDays,
    required this.nextStageName,
    required this.daysToNext,
    required this.badges,
    required this.showcaseIds,
    required this.activeBadge,
  });

  @override
  Widget build(BuildContext context) {
    final w = 360.0;
    final h = isStory ? 640.0 : 360.0;

    final bg = darkTheme ? palette.heroBg : palette.accent;
    final fg = darkTheme ? Colors.white : const Color(0xFF0A1412);
    final mute = darkTheme ? const Color(0xFF9CA3AF) : const Color(0xFF0A1412).withValues(alpha: 0.65);
    final heroColor = darkTheme ? palette.accent : const Color(0xFF0A1412);
    final onHeroColor = darkTheme ? palette.accentOnColor : palette.accent;
    final blockColor = darkTheme ? Colors.white.withValues(alpha: 0.05) : Colors.black.withValues(alpha: 0.06);
    final groundColor = darkTheme ? const Color(0xFFF3F5F4) : const Color(0xFF0E1514);
    final gFg = darkTheme ? const Color(0xFF111827) : Colors.white;
    final gMute = darkTheme ? const Color(0xFF6B7280) : const Color(0xFF9CA3AF);
    final negColor = darkTheme ? const Color(0xFFFF6B70) : const Color(0xFFB91C1C);

    final isCompact = kind == 'rapor' || kind == 'lencana';
    final mascotSize = isStory ? (isCompact ? 156.0 : 196.0) : 148.0;
    final groundBandH = isStory ? 84.0 : 54.0;

    final kicker = switch (kind) {
      'rapor' => 'Rapor $monthName $year',
      'lencana' => 'Lencana Moku · $monthName $year',
      _ => 'Streak Moku · $monthName $year',
    };

    final heroNum = switch (kind) {
      'rapor' => showHealth ? '${rep.score}' : '$presentDays',
      'lencana' => '${badges.length}',
      _ => '$streakDays',
    };

    final badgeText = switch (kind) {
      'rapor' => showHealth ? 'HEALTH · ${moodLabel.toUpperCase()}' : 'HARI HADIR',
      'lencana' => activeBadge.name.toUpperCase(),
      _ => 'HARI STREAK',
    };

    final List<(String, String, bool)> rows = switch (kind) {
      'rapor' => [
          for (final s in subjects)
            (
              s.name,
              showHealth ? '${s.score} · ${s.grade}' : s.grade,
              s.score < _kKkm,
            ),
          if (showHealth) ('Kehadiran', '$presentDays dari $elapsedDays hari', false),
        ],
      'lencana' => [
          ('Rak', activeBadge.rackLabel, false),
          ('Koleksi', '${badges.length} dari ${kBadgeCatalog.length}', false),
        ],
      _ => [
          if (showHealth) ('Health', '${rep.score} · $moodLabel', false),
          ('Tahap', 'Lv${levelDef.level} · ${levelDef.name}', false),
          if (nextStageName != null) ('Berikutnya', '$nextStageName, $daysToNext hari lagi', false),
        ],
    };

    final visibleRows = isCompact ? rows : rows.take(isStory ? 3 : 2).toList();

    return SizedBox(
      width: w,
      height: h,
      child: Container(
        color: bg,
        child: Stack(
          children: [
            Positioned.fill(
              child: CustomPaint(painter: _PixelGridPainter(color: blockColor)),
            ),

            // Bottom pixel mound + footer strip (matching base Yt)
            Positioned(
              left: 0,
              right: 0,
              bottom: groundBandH - 1,
              child: CustomPaint(
                size: Size(w, isStory ? 44 : 22),
                painter: _PixelHillPainter(fillColor: groundColor),
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              height: groundBandH,
              child: Container(
                color: groundColor,
                padding: EdgeInsets.fromLTRB(22, isStory ? 10 : 6, 22, isStory ? 14 : 10),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          RichText(
                            text: TextSpan(
                              style: TextStyle(
                                fontSize: isStory ? 17 : 13,
                                fontWeight: FontWeight.w800,
                                color: gFg,
                                letterSpacing: -0.4,
                              ),
                              children: [
                                const TextSpan(text: 'MONEYKU'),
                                TextSpan(
                                  text: '.',
                                  style: TextStyle(color: palette.accent),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 1),
                          Text(
                            'Pelihara Moku-mu sendiri',
                            style: TextStyle(fontSize: isStory ? 10.5 : 8.5, color: gMute),
                          ),
                          Text(
                            'moneyku.app',
                            style: TextStyle(
                              fontSize: isStory ? 10.5 : 8.5,
                              fontWeight: FontWeight.w700,
                              color: gFg,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.all(5),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: CustomPaint(
                        size: Size(isStory ? 46 : 34, isStory ? 46 : 34),
                        painter: const _QrPainter(),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Mascot standing above mound
            Positioned(
              right: isStory ? 18 : 10,
              bottom: groundBandH + (isStory ? 6 : 2),
              child: MokuMascotImage(level: levelDef.level, useGif: true, size: mascotSize),
            ),

            // Foreground poster typography & stats
            Padding(
              padding: EdgeInsets.fromLTRB(22, isStory ? 24 : 16, 22, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(7),
                        child: Image.asset(
                          'assets/icon/moneyku_icon.png',
                          width: isStory ? 24 : 20,
                          height: isStory ? 24 : 20,
                          errorBuilder: (_, _, _) => Icon(Icons.savings_rounded, color: heroColor, size: 22),
                        ),
                      ),
                      const SizedBox(width: 7),
                      RichText(
                        text: TextSpan(
                          style: TextStyle(
                            fontSize: isStory ? 16 : 13.5,
                            fontWeight: FontWeight.w800,
                            color: fg,
                            letterSpacing: -0.3,
                          ),
                          children: [
                            const TextSpan(text: 'MONEYKU'),
                            TextSpan(
                              text: '.',
                              style: TextStyle(color: darkTheme ? heroColor : fg),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          kicker,
                          textAlign: TextAlign.right,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: isStory ? 11 : 9.5, color: mute),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: isStory ? 18 : 10),
                  SizedBox(
                    width: isStory ? double.infinity : 205,
                    child: Text(
                      headline.toUpperCase(),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: isStory ? 21 : 15,
                        fontWeight: FontWeight.w800,
                        color: fg,
                        height: 1.15,
                      ),
                    ),
                  ),
                  SizedBox(height: isStory ? 14 : 8),
                  if (isStory)
                    Wrap(
                      crossAxisAlignment: WrapCrossAlignment.end,
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        if (kind == 'lencana')
                          OctagonCoinBadge(badge: activeBadge, earned: true, size: 72)
                        else
                          Text(
                            heroNum,
                            style: TextStyle(
                              fontSize: 68,
                              fontWeight: FontWeight.w800,
                              color: heroColor,
                              height: 0.86,
                              letterSpacing: -2.0,
                            ),
                          ),
                        Container(
                          margin: const EdgeInsets.only(bottom: 4),
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          decoration: BoxDecoration(
                            color: heroColor,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            badgeText,
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                              color: onHeroColor,
                            ),
                          ),
                        ),
                      ],
                    )
                  else ...[
                    if (kind == 'lencana')
                      OctagonCoinBadge(badge: activeBadge, earned: true, size: 54)
                    else
                      Text(
                        heroNum,
                        style: TextStyle(
                          fontSize: 54,
                          fontWeight: FontWeight.w800,
                          color: heroColor,
                          height: 0.88,
                          letterSpacing: -2,
                        ),
                      ),
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: heroColor,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        badgeText,
                        style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w800, color: onHeroColor),
                      ),
                    ),
                  ],
                  SizedBox(height: isStory ? 16 : 10),
                  for (final (label, val, isNeg) in visibleRows)
                    Padding(
                      padding: EdgeInsets.only(bottom: isCompact ? (isStory ? 5 : 2.5) : (isStory ? 8 : 4)),
                      child: SizedBox(
                        width: isStory ? 210 : 190,
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                label,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: isCompact ? (isStory ? 11.5 : 9) : (isStory ? 12 : 9.5),
                                  color: mute,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            ConstrainedBox(
                              constraints: BoxConstraints(maxWidth: isStory ? 115 : 100),
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerRight,
                                child: Text(
                                  val,
                                  style: TextStyle(
                                    fontSize: isCompact ? (isStory ? 12.5 : 9.5) : (isStory ? 13 : 10.5),
                                    fontWeight: FontWeight.w700,
                                    color: isNeg ? negColor : fg,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  if (isStory && showcaseIds.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        for (final sid in showcaseIds.take(3))
                          if (findBadgeById(sid) != null)
                            Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: OctagonCoinBadge(badge: findBadgeById(sid)!, earned: true, size: 32),
                            ),
                      ],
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

class _QrPainter extends CustomPainter {
  const _QrPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final cell = size.width / _kMoneykuQrMatrix.length;
    final paint = Paint()..color = const Color(0xFF121212);
    for (int r = 0; r < _kMoneykuQrMatrix.length; r++) {
      final row = _kMoneykuQrMatrix[r];
      for (int c = 0; c < row.length; c++) {
        if (row[c] == '1') {
          canvas.drawRect(Rect.fromLTWH(c * cell, r * cell, cell + 0.1, cell + 0.1), paint);
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant _QrPainter old) => false;
}
