import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moneyku/models/moneyku_models.dart';
import 'package:moneyku/pages/dashboard_page.dart';
import 'package:moneyku/pages/streak_page.dart';
import 'package:moneyku/theme/glass_theme.dart';
import 'package:moneyku/widgets/custom_icons.dart';
import 'package:moneyku/widgets/glass_charts.dart';

void main() {
  test('fmtRp formats Indonesian Rupiah cleanly', () {
    expect(fmtRp(35354500), 'Rp 35.354.500');
    expect(fmtRp(-45000), '-Rp 45.000');
    expect(fmtRp(1000, hidden: true), 'Rp ••••••');
  });

  test('MoneykuPalette switches dual-tone, light, and dark modes cleanly', () {
    final dual = MoneykuPalette.fromSettings({'display_mode': 'dua_warna', 'accent_theme': 'mint'});
    expect(dual.heroIsDark, true);
    expect(dual.sheetIsDark, false);

    final light = MoneykuPalette.fromSettings({'display_mode': 'terang', 'accent_theme': 'ocean'});
    expect(light.heroIsDark, false);
    expect(light.sheetIsDark, false);

    final dark = MoneykuPalette.fromSettings({'display_mode': 'gelap', 'accent_theme': 'amber'});
    expect(dark.heroIsDark, true);
    expect(dark.sheetIsDark, true);
  });

  testWidgets('GlassCard renders child widget inside BackdropFilter', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: GlassCard(child: Text('Moneyku Glass')),
        ),
      ),
    );
    expect(find.text('Moneyku Glass'), findsOneWidget);
    expect(find.byType(BackdropFilter), findsOneWidget);
  });

  testWidgets('MoneykuSegmentedPill updates selection and MokuMascotImage renders', (tester) async {
    String selected = 'expense';
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StatefulBuilder(
            builder: (_, setS) => Column(
              children: [
                const MokuMascotImage(level: 5, size: 64),
                const HeroDonutRing(
                  slices: [],
                  topLabel: 'Pengeluaran',
                  centerAmount: 'Rp 0',
                  bottomLabel: '0 kategori',
                  trackColor: Colors.grey,
                  fgColor: Colors.white,
                  muteColor: Colors.white54,
                ),
                MoneykuSegmentedPill(
                  items: const [('expense', 'Keluar'), ('income', 'Masuk')],
                  value: selected,
                  onChanged: (v) => setS(() => selected = v),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    expect(find.text('Keluar'), findsOneWidget);
    expect(find.text('Masuk'), findsOneWidget);
    await tester.tap(find.text('Masuk'));
    await tester.pump();
    expect(selected, 'income');
  });

  test('MokuMascotImage resolves .gif assets when useGif is true', () {
    expect(const MokuMascotImage(level: 1, useGif: true).assetPath, 'assets/mascot/moku_egg.gif');
    expect(const MokuMascotImage(level: 4, useGif: true).assetPath, 'assets/mascot/moku_happy.gif');
    expect(const MokuMascotImage(level: 7, useGif: true).assetPath, 'assets/mascot/moku_master.gif');
    expect(const MokuMascotImage(aiMode: true, useGif: true).assetPath, 'assets/mascot/moku_ai.gif');
    expect(const MokuMascotImage(level: 1, useGif: false).assetPath, 'assets/mascot/moku_egg.png');
  });

  testWidgets('StreakPage renders base-matched sections and animated GIF mascot', (tester) async {
    final now = DateTime.now();
    final ym = '${now.year}-${now.month.toString().padLeft(2, '0')}';
    final sampleData = MoneykuStateData(
      rawDb: const {},
      settings: const {'display_mode': 'dua_warna', 'accent_theme': 'mint'},
      wallets: const [],
      categories: const [],
      transactions: [
        TransactionItem(
          id: 't1',
          txType: 'income',
          amount: 10000000,
          date: '$ym-01',
          time: '09:00',
          description: 'Gaji',
          categoryId: null,
          walletId: 'w1',
          toWalletId: null,
          adminFee: 0,
          notes: '',
          mode: 'personal',
          approvalStatus: 'approved',
          submittedBy: '',
          isPrive: false,
        ),
        TransactionItem(
          id: 't2',
          txType: 'expense',
          amount: 50000,
          date: '$ym-02',
          time: '12:00',
          description: 'Makan',
          categoryId: null,
          walletId: 'w1',
          toWalletId: null,
          adminFee: 0,
          notes: '',
          mode: 'personal',
          approvalStatus: 'approved',
          submittedBy: '',
          isPrive: false,
        ),
        TransactionItem(
          id: 't3',
          txType: 'expense',
          amount: 35000,
          date: '$ym-03',
          time: '18:00',
          description: 'Kopi',
          categoryId: null,
          walletId: 'w1',
          toWalletId: null,
          adminFee: 0,
          notes: '',
          mode: 'personal',
          approvalStatus: 'approved',
          submittedBy: '',
          isPrive: false,
        ),
      ],
      budgets: const [],
      goals: const [],
      debts: const [],
      splits: const [],
      recurrings: const [],
      installments: const [],
      fixedAssets: const [],
      investments: const [],
      streak: {
        'current_streak': 15,
        'shields_available': 2,
        'no_spend_dates': ['$ym-01'],
        'unlocked_badges': ['first_step'],
        'showcase': ['first_step'],
      },
      mokuMessages: const [],
      mokuMemories: const [],
      couple: const {},
      business: const {},
      notifications: const [],
      monthlyNotes: const [],
      tickets: const [],
      report: HealthReportModel(
        score: 78,
        grade: 'B',
        savingsRatePct: 24,
        monthlyIncome: 10000000,
        monthlyExpense: 3000000,
        netCashflow: 7000000,
        totalBudget: 4000000,
        dailySafeSpend: 100000,
        remainingDays: 10,
        emergencyFundTarget: 18000000,
        emergencyFundCovered: 12000000,
        netWorth: 25000000,
        liquidAssets: 12000000,
        investmentAssets: 13000000,
        fixedAssetsValue: 0,
        liabilities: 0,
        mokuLevel: 4,
        mokuStage: 'Toddler',
        insights: const [],
      ),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: StreakPage(
          data: sampleData,
          onBack: () {},
          onRefresh: () {},
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('Moku'), findsOneWidget);
    expect(find.text('HARI STREAK'), findsOneWidget);
    expect(find.text('Telur'), findsOneWidget);
    expect(find.text('Bayi'), findsOneWidget);
    expect(find.text('Ksatria'), findsOneWidget);
    expect(find.text('Raja'), findsOneWidget);
    expect(find.text('Hari tanpa belanja'), findsOneWidget);
    expect(find.text('Perisai menjaga streak'), findsOneWidget);
    expect(find.text('Bagikan rapor'), findsOneWidget);

    final heroMascot = tester.widgetList<MokuMascotImage>(find.byType(MokuMascotImage)).firstWhere((w) => w.useGif);
    expect(heroMascot.assetPath, endsWith('.gif'));

    await tester.tap(find.byIcon(Icons.ios_share_rounded));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Story'), findsOneWidget);
    expect(find.text('Feed'), findsOneWidget);
    expect(find.text('Tampilkan health'), findsOneWidget);
    expect(find.text('Tulis sendiri'), findsOneWidget);
    expect(find.text('Simpan gambar'), findsOneWidget);
  });

  testWidgets('DashboardPage and StreakPage render cleanly in completely empty state', (tester) async {
    final now = DateTime.now();
    final ym = '${now.year}-${now.month.toString().padLeft(2, '0')}';
    final emptyData = MoneykuStateData(
      rawDb: const {},
      settings: const {'display_mode': 'dua_warna', 'accent_theme': 'mint', 'full_name': 'Pengguna Moneyku'},
      wallets: const [],
      categories: const [],
      transactions: const [],
      budgets: const [],
      goals: const [],
      debts: const [],
      splits: const [],
      recurrings: const [],
      installments: const [],
      fixedAssets: const [],
      investments: const [],
      streak: const {
        'current_streak': 0,
        'shields_available': 0,
        'no_spend_dates': <String>[],
        'unlocked_badges': <String>[],
        'showcase': <String>[],
      },
      mokuMessages: const [],
      mokuMemories: const [],
      couple: const {'id': 'cs-1', 'name': 'Ruang Couple', 'members': <dynamic>[]},
      business: const {'id': 'org-1', 'name': 'Bisnis Saya', 'members': <dynamic>[]},
      notifications: const [],
      monthlyNotes: const [],
      tickets: const [],
      report: HealthReportModel(
        score: 0,
        grade: 'D',
        savingsRatePct: 0,
        monthlyIncome: 0,
        monthlyExpense: 0,
        netCashflow: 0,
        totalBudget: 0,
        dailySafeSpend: 0,
        remainingDays: 15,
        emergencyFundTarget: 0,
        emergencyFundCovered: 0,
        netWorth: 0,
        liquidAssets: 0,
        investmentAssets: 0,
        fixedAssetsValue: 0,
        liabilities: 0,
        mokuLevel: 1,
        mokuStage: 'Telur',
        insights: const [],
      ),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: DashboardPage(
            data: emptyData,
            mode: 'personal',
            ym: ym,
            txFilter: 'all',
            search: '',
            onShiftYm: (_) {},
            onTxFilter: (_) {},
            onSearch: (_) {},
            onNavigate: (_) {},
            onOpenCatat: () {},
            onOpenTransfer: () {},
            onOpenNotifications: () {},
            onToggleHideBalance: () {},
            onRefresh: () {},
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.text('Rp 0'), findsWidgets);

    await tester.pumpWidget(
      MaterialApp(
        home: StreakPage(
          data: emptyData,
          onBack: () {},
          onRefresh: () {},
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.text('Belum cukup data'), findsOneWidget);
    expect(find.text('0/15'), findsOneWidget);
  });

  testWidgets('MoneykuCustomIcon renders custom vector icons for all keys', (tester) async {
    const keys = [
      'holiday',
      'emergency',
      'home',
      'gadget',
      'vehicle',
      'wedding',
      'target',
      'bank',
      'ewallet',
      'cash',
      'credit_card',
      'food',
      'coffee',
      'bills',
      'shopping',
      'entertainment',
      'savings',
      'salary',
      'tag',
      'person',
    ];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Wrap(
            children: [
              for (final k in keys) MoneykuCustomIcon(iconKey: k),
            ],
          ),
        ),
      ),
    );
    expect(find.byType(MoneykuCustomIcon), findsNWidgets(keys.length));
  });
}
