import 'dart:io';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:moneyku/bridge/rust_bridge.dart';
import 'package:moneyku/main.dart';

Future<void> pumpApp(WidgetTester tester, {Size size = const Size(412, 915)}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  await tester.pumpWidget(const MoneykuApp(key: ValueKey('moneyku-app')));
  await tester.pump(const Duration(milliseconds: 120));
}

Future<void> pumpUi(WidgetTester tester, [int ms = 120]) async {
  await tester.pump();
  await tester.pump(Duration(milliseconds: ms));
}

Future<void> openJelajahAndGo(WidgetTester tester, String label) async {
  await tester.tap(find.byTooltip('Jelajah'));
  await pumpUi(tester, 200);
  await tester.scrollUntilVisible(find.text(label).last, 150, scrollable: find.byType(Scrollable).last);
  await tester.tap(find.text(label).last);
  await pumpUi(tester, 250);
}

void main() {
  late Directory tempDir;

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    tempDir = Directory.systemTemp.createTempSync('moneyku_e2e_');
    await RustBridge.instance.init(dataDirOverride: tempDir.path);
  });

  tearDownAll(() {
    if (tempDir.existsSync()) {
      try {
        tempDir.deleteSync(recursive: true);
      } catch (_) {}
    }
  });

  setUp(() {
    RustBridge.instance.call('reset_db');
  });

  group('Moneyku End-to-End Tests', () {
    test('E2E-02 & E2E-08: batch_create_tx and update_tx revoke no_spend_dates on Personal expenses', () {
      final w = RustBridge.instance.call('create_wallet', {
        'name': 'BCA',
        'kind': 'bank',
        'balance': 1000000,
        'mode': 'personal',
      });
      final today = DateTime.now().toIso8601String().substring(0, 10);
      final yesterday = DateTime.now().subtract(const Duration(days: 1)).toIso8601String().substring(0, 10);

      RustBridge.instance.call('toggle_no_spend', {'date': today, 'mode': 'personal'});
      RustBridge.instance.call('toggle_no_spend', {'date': yesterday, 'mode': 'personal'});

      var state = RustBridge.instance.call('get_state', {'mode': 'personal'});
      expect(List<String>.from(state['db']['streak']['no_spend_dates'] as List), containsAll([today, yesterday]));

      // 1. batch_create_tx expense on today must revoke today
      RustBridge.instance.call('batch_create_tx', {
        'text': 'Kopi kenangan 24rb, Terima cashback 50rb',
        'wallet_id': w['id'],
        'mode': 'personal',
        'date': today,
      });

      state = RustBridge.instance.call('get_state', {'mode': 'personal'});
      expect(
        (state['db']['streak']['no_spend_dates'] as List).contains(today),
        false,
        reason: 'batch_create_tx expense on a no-spend date must revoke no_spend_dates',
      );
      expect(
        (state['db']['streak']['no_spend_dates'] as List).contains(yesterday),
        true,
      );

      // 2. update_tx moving an expense onto yesterday must revoke yesterday
      final incTx = RustBridge.instance.call('create_tx', {
        'tx_type': 'income',
        'amount': 50000,
        'date': yesterday,
        'description': 'Revisi',
        'category_id': 'cat-salary',
        'wallet_id': w['id'],
        'mode': 'personal',
      });
      // Income did not revoke yesterday
      state = RustBridge.instance.call('get_state', {'mode': 'personal'});
      expect((state['db']['streak']['no_spend_dates'] as List).contains(yesterday), true);

      // Updating that transaction to expense on yesterday must revoke yesterday
      RustBridge.instance.call('update_tx', {
        'id': incTx['id'],
        'tx_type': 'expense',
        'amount': 30000,
        'date': yesterday,
      });
      state = RustBridge.instance.call('get_state', {'mode': 'personal'});
      expect(
        (state['db']['streak']['no_spend_dates'] as List).contains(yesterday),
        false,
        reason: 'update_tx changing transaction to approved Personal expense must revoke no_spend_dates',
      );
    });

    testWidgets('E2E-04.2: Budgets scope by active month and separate expense vs income tabs', (tester) async {
      final now = DateTime.now();
      final ym1 = '${now.year}-${now.month.toString().padLeft(2, '0')}';
      final nextMonthDt = DateTime(now.year, now.month + 1, 1);
      final ym2 = '${nextMonthDt.year}-${nextMonthDt.month.toString().padLeft(2, '0')}';

      RustBridge.instance.call('upsert_budget', {
        'category_id': 'cat-food',
        'amount': 1500000,
        'month': now.month,
        'year': now.year,
        'group': 'needs',
        'mode': 'personal',
      });
      RustBridge.instance.call('copy_prev_budgets', {
        'month': nextMonthDt.month,
        'year': nextMonthDt.year,
        'mode': 'personal',
      });
      RustBridge.instance.call('upsert_budget', {
        'category_id': 'cat-salary',
        'amount': 10000000,
        'month': now.month,
        'year': now.year,
        'group': 'income',
        'mode': 'personal',
      });

      final state1 = RustBridge.instance.call('get_state', {'mode': 'personal', 'ym': ym1});
      expect(state1['report']['total_budget'], 1500000);

      final state2 = RustBridge.instance.call('get_state', {'mode': 'personal', 'ym': ym2});
      expect(state2['report']['total_budget'], 3000000);

      // Verify Anggaran UI separates expense vs income budgets (navigate via Dashboard Pengeluaran card)
      await pumpApp(tester);
      await tester.tap(find.textContaining('Pengeluaran ').first);
      await pumpUi(tester, 200);

      expect(find.text('Makan & Minum'), findsOneWidget);
      expect(find.text('Rp 1.500.000'), findsWidgets);

      await tester.tap(find.text('Pemasukan').last);
      await pumpUi(tester, 200);
      expect(find.text('Gaji'), findsOneWidget);
      expect(find.text('Makan & Minum'), findsNothing);
    });

    testWidgets('E2E-03 & E2E-10: Exclude pending/rejected txs from totals & include transfer adminFee in wallet monthOut', (tester) async {
      final w1 = RustBridge.instance.call('create_wallet', {
        'name': 'BCA Utama',
        'kind': 'bank',
        'balance': 2000000,
        'mode': 'personal',
      });
      final w2 = RustBridge.instance.call('create_wallet', {
        'name': 'GoPay',
        'kind': 'ewallet',
        'balance': 500000,
        'mode': 'personal',
      });
      final today = DateTime.now().toIso8601String().substring(0, 10);

      // Approved transfer 300k + admin 2.5k => wallet monthOut should be Rp 302.500
      RustBridge.instance.call('create_tx', {
        'tx_type': 'transfer',
        'amount': 300000,
        'admin_fee': 2500,
        'date': today,
        'description': 'Topup GoPay',
        'wallet_id': w1['id'],
        'to_wallet_id': w2['id'],
        'mode': 'personal',
      });

      // Rejected expense in personal mode shouldn't count in totals or budgets
      final badTx = RustBridge.instance.call('create_tx', {
        'tx_type': 'expense',
        'amount': 400000,
        'date': today,
        'description': 'Ditolak Admin',
        'category_id': 'cat-food',
        'wallet_id': w1['id'],
        'mode': 'personal',
      });
      RustBridge.instance.call('reject_tx', {'id': badTx['id']});

      // Check WalletsPage monthOut includes adminFee (302.500) and excludes rejected (400.000)
      await pumpApp(tester);
      await tester.tap(find.byTooltip('Dompet'));
      await pumpUi(tester, 200);
      expect(find.text('-Rp 302.500'), findsOneWidget);

      // Check TransactionsPage excludes rejected 400k from header total Pengeluaran and shows Ditolak badge
      await tester.tap(find.text('Lihat semua'));
      await pumpUi(tester, 200);
      expect(find.text('-Rp 0'), findsOneWidget);
      expect(find.text('Ditolak'), findsOneWidget);

      // Pending transfer in couple mode shouldn't touch wallet until approve_tx
      final cw1 = RustBridge.instance.call('create_wallet', {
        'name': 'Couple A',
        'kind': 'bank',
        'balance': 1000000,
        'mode': 'couple',
      });
      final cw2 = RustBridge.instance.call('create_wallet', {
        'name': 'Couple B',
        'kind': 'ewallet',
        'balance': 200000,
        'mode': 'couple',
      });
      final ptx = RustBridge.instance.call('create_tx', {
        'tx_type': 'transfer',
        'amount': 250000,
        'admin_fee': 2500,
        'date': today,
        'description': 'Transfer Pending',
        'wallet_id': cw1['id'],
        'to_wallet_id': cw2['id'],
        'mode': 'couple',
        'approval_status': 'pending',
      });
      var cState = RustBridge.instance.call('get_state', {'mode': 'couple'});
      expect((cState['db']['wallets'] as List).firstWhere((w) => w['id'] == cw1['id'])['balance'], 1000000);
      RustBridge.instance.call('approve_tx', {'id': ptx['id']});
      cState = RustBridge.instance.call('get_state', {'mode': 'couple'});
      expect((cState['db']['wallets'] as List).firstWhere((w) => w['id'] == cw1['id'])['balance'], 747500);
      expect((cState['db']['wallets'] as List).firstWhere((w) => w['id'] == cw2['id'])['balance'], 450000);
    });

    testWidgets('E2E-04.3: Calendar Hari ini returns to current month and excludes income recurrings from bills due', (tester) async {
      final now = DateTime.now();
      final curYm = '${now.year}-${now.month.toString().padLeft(2, '0')}';
      final dayStr = now.day.toString().padLeft(2, '0');
      final today = '$curYm-$dayStr';

      // Create an active income recurring and an active expense recurring
      RustBridge.instance.call('create_recurring', {
        'name': 'Gaji Bulanan',
        'amount': 10000000,
        'tx_type': 'income',
        'frequency': 'monthly',
        'next_date': today,
        'mode': 'personal',
      });
      RustBridge.instance.call('create_recurring', {
        'name': 'Tagihan Internet',
        'amount': 350000,
        'tx_type': 'expense',
        'frequency': 'monthly',
        'next_date': today,
        'mode': 'personal',
      });

      await pumpApp(tester);
      await tester.tap(find.byTooltip('Laporan'));
      await pumpUi(tester, 200);
      await tester.drag(find.text('Kategori'), const Offset(-260, 0));
      await pumpUi(tester, 150);
      await tester.tap(find.text('Kalender'));
      await pumpUi(tester, 200);

      // Bills due total should only sum expense recurrings (Rp 350.000, NOT Rp 10.350.000)
      expect(find.text('Rp 350.000'), findsWidgets);
      expect(find.text('Rp 10.350.000'), findsNothing);
      expect(find.text('Gaji Bulanan'), findsNothing);

      // Shift to next month, then tap Hari ini -> must jump back to current month AND select today
      final nextMonthDt = DateTime(now.year, now.month + 1, 1);
      final nextYm = '${nextMonthDt.year}-${nextMonthDt.month.toString().padLeft(2, '0')}';
      await tester.tap(find.byIcon(Icons.chevron_right_rounded).first);
      await pumpUi(tester, 200);

      await tester.tap(find.text('Hari ini'));
      await pumpUi(tester, 200);

      expect(find.text('Transaksi $today'), findsOneWidget);
      expect(find.text('Transaksi $nextYm-$dayStr'), findsNothing);
    });

    testWidgets('E2E-04.4: export_csv respects scope, negative_expense, mode and sanitizes commas/quotes/newlines', (tester) async {
      final w = RustBridge.instance.call('create_wallet', {
        'name': 'BCA, Utama',
        'kind': 'bank',
        'balance': 1000000,
        'mode': 'personal',
      });
      final today = DateTime.now().toIso8601String().substring(0, 10);
      RustBridge.instance.call('create_tx', {
        'tx_type': 'expense',
        'amount': 50000,
        'date': today,
        'description': 'Beli "Kopi", Susu',
        'notes': "Baris 1\nBaris 2",
        'category_id': 'cat-food',
        'wallet_id': w['id'],
        'mode': 'personal',
      });

      // Verify Rust options directly: negative_expense=true vs false, scope='tx' vs 'all', RFC escaping
      final csvNeg = RustBridge.instance.call('export_csv', {
        'scope': 'tx',
        'negative_expense': true,
        'mode': 'personal',
      })['csv'] as String;
      final linesNeg = csvNeg.trim().split('\n');
      expect(linesNeg.length, 2, reason: 'Newlines in notes must not break CSV row count');
      expect(linesNeg[1], contains(',-50000,'));
      expect(linesNeg[1], contains('"Beli ""Kopi"", Susu"'));
      expect(linesNeg[1], contains('"BCA, Utama"'));
      expect(csvNeg.contains('[Dompet]'), false);

      final csvAllPos = RustBridge.instance.call('export_csv', {
        'scope': 'all',
        'negative_expense': false,
        'mode': 'personal',
      })['csv'] as String;
      expect(csvAllPos, contains(',50000,'));
      expect(csvAllPos, contains('[Dompet]'));
      expect(csvAllPos, contains('"BCA, Utama"'));

      // Verify UI Ekspor Data modal passes Transaksi Saja + positive 50.000
      String? copiedCsv;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'Clipboard.setData') {
          copiedCsv = (call.arguments as Map)['text'] as String?;
        }
        return null;
      });
      addTearDown(() {
        tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null);
      });

      await pumpApp(tester);
      await tester.tap(find.byTooltip('Laporan'));
      await pumpUi(tester, 200);
      await tester.tap(find.byIcon(Icons.download_rounded));
      await pumpUi(tester, 200);

      await tester.tap(find.text('Transaksi Saja'));
      await pumpUi(tester, 100);
      await tester.tap(find.text('50.000'));
      await pumpUi(tester, 100);
      await tester.tap(find.text('Ekspor & Salin CSV'));
      await pumpUi(tester, 250);

      expect(copiedCsv, isNotNull);
      expect(copiedCsv!, contains(',50000,'));
      expect(copiedCsv!.contains(',-50000,'), false);
      expect(copiedCsv!.contains('[Dompet]'), false);
    });

    testWidgets('E2E-09.2: Installments scope by mode, deduct selected wallet on pay, and exclude completed from active count', (tester) async {
      final pWallet = RustBridge.instance.call('create_wallet', {
        'name': 'BCA Personal',
        'kind': 'bank',
        'balance': 1000000,
        'mode': 'personal',
      });
      final bWallet = RustBridge.instance.call('create_wallet', {
        'name': 'Mandiri Bisnis',
        'kind': 'bank',
        'balance': 5000000,
        'mode': 'business',
      });

      // Business installment should not leak into Personal SubscriptionsPage
      RustBridge.instance.call('create_installment', {
        'name': 'Mesin Kasir Bisnis',
        'total_amount': 2400000,
        'total_months': 12,
        'wallet_id': bWallet['id'],
        'mode': 'business',
      });

      // Personal 1-month installment via UI + payment deducts BCA Personal
      await pumpApp(tester);
      await openJelajahAndGo(tester, 'Rutin & Cicilan');

      expect(find.text('Mesin Kasir Bisnis'), findsNothing);

      // Tap '+' add button in SubscriptionsPage header
      await tester.tap(find.byIcon(Icons.add_rounded).first);
      await pumpUi(tester, 200);
      await tester.tap(find.text('Cicilan kartu kredit'));
      await pumpUi(tester, 200);

      await tester.enterText(find.widgetWithText(TextField, 'Nama Barang / Tagihan'), 'Earbuds');
      await tester.enterText(find.widgetWithText(TextField, 'Total Pokok (Rp)'), '600.000');
      await tester.enterText(find.widgetWithText(TextField, 'Tenor (bulan)'), '1');
      await tester.tap(find.text('Simpan Cicilan'));
      await pumpUi(tester, 250);

      expect(find.text('Earbuds'), findsOneWidget);
      expect(find.textContaining('1 tagihan ·'), findsOneWidget);

      // Pay month 1 -> deducts BCA Personal 600k & marks completed -> activeCount becomes 0 tagihan
      await tester.tap(find.text('Bayar Bulan Ini'));
      await pumpUi(tester, 250);

      final st = RustBridge.instance.call('get_state', {'mode': 'personal'});
      final pWallets = st['db']['wallets'] as List;
      final updatedWallet = pWallets.firstWhere((w) => w['id'] == pWallet['id']);
      expect(updatedWallet['balance'], 400000, reason: 'pay_installment must deduct from selected wallet, not missing w-cc-bca');
      expect(find.textContaining('0 tagihan ·'), findsOneWidget);
    });

    testWidgets('E2E-02.3: CatatSheet shows visible inline errors, guards batch count == 0, and blocks transfer with < 2 wallets', (tester) async {
      RustBridge.instance.call('create_wallet', {
        'name': 'Dompet Tunggal',
        'kind': 'cash',
        'balance': 500000,
        'mode': 'personal',
      });

      await pumpApp(tester);

      // 1. Tapping Transfer on Dashboard with only 1 wallet must show snackbar and NOT open CatatSheet with transfer mismatch
      await tester.tap(find.text('Transfer').first);
      await pumpUi(tester, 200);
      expect(find.textContaining('minimal 2 dompet'), findsOneWidget);
      expect(find.text('Catat transaksi'), findsNothing);

      // 2. Open CatatSheet and submit 0 -> must display inline error inside sheet (visible above keypad)
      await tester.tap(find.text('Catat').first);
      await pumpUi(tester, 200);
      await tester.tap(find.text('Simpan'));
      await pumpUi(tester, 200);
      expect(find.text('Nominal harus lebih dari 0'), findsOneWidget);

      // 3. Batch create with no amount must keep CatatSheet open and show inline error
      await tester.tap(find.byIcon(Icons.more_horiz_rounded));
      await pumpUi(tester, 200);
      await tester.tap(find.textContaining('Banyak transaksi'));
      await pumpUi(tester, 200);
      await tester.enterText(find.byType(TextField).last, 'hanya teks tanpa nominal');
      await tester.tap(find.text('Proses & Catat'));
      await pumpUi(tester, 250);

      expect(find.text('Catat transaksi'), findsOneWidget, reason: 'CatatSheet must remain open when batch_create_tx finds 0 transactions');
      expect(find.textContaining('Tidak ditemukan nominal'), findsOneWidget);
    });

    testWidgets('E2E-02.4: update_tx validates positive amount & non-empty description and parses dot-formatted UI input', (tester) async {
      final w = RustBridge.instance.call('create_wallet', {
        'name': 'BCA Test',
        'kind': 'bank',
        'balance': 1000000,
        'mode': 'personal',
      });
      final today = DateTime.now().toIso8601String().substring(0, 10);
      final tx = RustBridge.instance.call('create_tx', {
        'tx_type': 'expense',
        'amount': 50000,
        'date': today,
        'description': 'Sarapan',
        'category_id': 'cat-food',
        'wallet_id': w['id'],
        'mode': 'personal',
      });

      // Backend validation: 0/negative amount & empty description must throw
      expect(
        () => RustBridge.instance.call('update_tx', {'id': tx['id'], 'amount': 0}),
        throwsA(isA<StateError>()),
      );
      expect(
        () => RustBridge.instance.call('update_tx', {'id': tx['id'], 'description': '   '}),
        throwsA(isA<StateError>()),
      );

      // UI flow: open transaction detail sheet -> Ubah -> invalid 0 rejected -> formatted 75.000 saved
      await pumpApp(tester);
      await tester.ensureVisible(find.text('Sarapan'));
      await tester.tap(find.text('Sarapan'));
      await pumpUi(tester, 200);
      await tester.tap(find.text('Ubah'));
      await pumpUi(tester, 200);

      await tester.enterText(find.widgetWithText(TextField, 'Nominal (Rp)'), '0');
      await tester.tap(find.text('Simpan'));
      await pumpUi(tester, 200);
      expect(find.textContaining('Nominal harus lebih dari'), findsOneWidget);

      await tester.enterText(find.widgetWithText(TextField, 'Deskripsi'), '   ');
      await tester.tap(find.text('Simpan'));
      await pumpUi(tester, 200);
      expect(find.textContaining('Deskripsi tidak boleh kosong'), findsOneWidget);

      await tester.enterText(find.widgetWithText(TextField, 'Deskripsi'), 'Makan Siang');
      await tester.enterText(find.widgetWithText(TextField, 'Nominal (Rp)'), '75.000');
      await tester.tap(find.text('Simpan'));
      await pumpUi(tester, 250);

      final st = RustBridge.instance.call('get_state', {'mode': 'personal'});
      final updatedWallet = (st['db']['wallets'] as List).firstWhere((x) => x['id'] == w['id']);
      expect(updatedWallet['balance'], 925000, reason: '75.000 must parse as 75000 and adjust wallet balance');
      expect(find.text('Makan Siang'), findsOneWidget);
    });

    testWidgets('E2E-ALL-UI: Every screen, subtab, mode, and Streak Share modal renders cleanly at 412x915 without framework exceptions or overflows', (tester) async {
      // Seed realistic sample records so cards & lists render across pages
      final pw = RustBridge.instance.call('create_wallet', {
        'name': 'BCA Utama',
        'kind': 'bank',
        'balance': 3500000,
        'mode': 'personal',
      });
      RustBridge.instance.call('create_tx', {
        'tx_type': 'expense',
        'amount': 45000,
        'date': DateTime.now().toIso8601String().substring(0, 10),
        'description': 'Kopi Susu',
        'category_id': 'cat-food',
        'wallet_id': pw['id'],
        'mode': 'personal',
      });
      RustBridge.instance.call('create_goal', {
        'name': 'Dana Darurat',
        'target_amount': 10000000,
        'deadline': '2026-12-31',
        'mode': 'personal',
      });
      RustBridge.instance.call('create_split', {
        'label': 'Makan Tim Malam Ini',
        'total': 300000,
        'participants': ['Budi'],
        'items': [],
      });

      final uiErrors = <String>[];
      final prevOnError = FlutterError.onError;
      FlutterError.onError = (details) {
        final str = details.toString();
        final fileLine = RegExp(r'lib/[^\s\)]+').firstMatch(str)?.group(0) ?? '';
        uiErrors.add('${details.exceptionAsString().split('\n').first} ($fileLine)');
      };
      Future<void> returnToDock() async {
        for (int i = 0; i < 4; i++) {
          if (find.byTooltip('Jelajah').evaluate().isNotEmpty) return;
          if (find.byIcon(Icons.arrow_back_rounded).evaluate().isNotEmpty) {
            await tester.tap(find.byIcon(Icons.arrow_back_rounded).first);
            await pumpUi(tester, 200);
          } else {
            break;
          }
        }
      }

      try {
        await pumpApp(tester);

        // Dock tabs: Dompet, Laporan (all 5 subtabs), Semua transaksi
        await tester.tap(find.byTooltip('Dompet'));
        await pumpUi(tester, 200);

        await tester.tap(find.byTooltip('Laporan'));
        await pumpUi(tester, 200);
        for (final sub in ['Kategori', 'Tren', 'Anggaran', 'Kalender']) {
          if (find.text(sub).evaluate().isEmpty) {
            await tester.drag(find.text('Kategori').evaluate().isNotEmpty ? find.text('Kategori') : find.text('Tren'), const Offset(-260, 0));
            await pumpUi(tester, 150);
          }
          await tester.tap(find.text(sub));
          await pumpUi(tester, 200);
        }

        // Streak & Share Poster modal
        await tester.tap(find.byTooltip('Beranda'));
        await pumpUi(tester, 200);
        await tester.tap(find.textContaining('hari').first);
        await pumpUi(tester, 200);
        if (find.textContaining('Bagikan').evaluate().isNotEmpty) {
          await tester.ensureVisible(find.textContaining('Bagikan').first);
          await pumpUi(tester, 100);
          await tester.tap(find.textContaining('Bagikan').first);
          await pumpUi(tester, 200);
          if (find.byIcon(Icons.close_rounded).evaluate().isNotEmpty) {
            await tester.tap(find.byIcon(Icons.close_rounded).last);
            await pumpUi(tester, 200);
          }
        }
        await returnToDock();

        // Jelajah routes (Personal)
        for (final label in [
          'Target',
          'Hutang & Piutang',
          'Patungan',
          'Rutin & Cicilan',
          'Aset',
          'Moku AI',
          'Pengaturan',
          'Langganan Pro',
          'Referral',
          'Bantuan',
        ]) {
          await returnToDock();
          await openJelajahAndGo(tester, label);
        }

        Future<void> switchMode(String label) async {
          await returnToDock();
          await tester.tap(find.byTooltip('Jelajah'));
          await pumpUi(tester, 200);
          await tester.tap(find.text('Ganti'));
          await pumpUi(tester, 200);
          await tester.tap(find.textContaining(label).last);
          await pumpUi(tester, 250);
        }

        // Switch to Couple mode & visit Couple screens
        await switchMode('Couple');
        for (final label in ['Konfirmasi', 'Ruang Couple']) {
          await returnToDock();
          await openJelajahAndGo(tester, label);
        }

        // Switch to Business mode & visit Business screens
        await switchMode('Bisnis');
        for (final label in ['Persetujuan', 'Prive Pemilik', 'Tim & Peran']) {
          await returnToDock();
          await openJelajahAndGo(tester, label);
        }
      } finally {
        FlutterError.onError = prevOnError;
      }

      expect(uiErrors, isEmpty, reason: 'Found ${uiErrors.length} UI/Layout errors:\n${uiErrors.join('\n')}');
    });

    testWidgets('E2E-09.3: Debts payment & Patungan wizard validate inputs and persist split menu items', (tester) async {
      // 1. Debt payment rejects 0 and parses dot-formatted 50.000
      final debt = RustBridge.instance.call('create_debt', {
        'debt_type': 'owed_by_me',
        'person_name': 'Andi',
        'amount': 200000,
        'description': 'Pinjam',
        'mode': 'personal',
      });
      expect(
        () => RustBridge.instance.call('pay_debt', {'id': debt['id'], 'amount': 0}),
        throwsA(isA<StateError>()),
      );

      await pumpApp(tester);
      await openJelajahAndGo(tester, 'Hutang & Piutang');
      await tester.ensureVisible(find.text('Catat Pembayaran'));
      await tester.tap(find.text('Catat Pembayaran'));
      await pumpUi(tester, 200);

      await tester.enterText(find.widgetWithText(TextField, 'Nominal Pembayaran (Rp)'), '0');
      await tester.tap(find.text('Konfirmasi Pembayaran'));
      await pumpUi(tester, 200);
      expect(find.textContaining('lebih dari Rp 0'), findsOneWidget);

      await tester.enterText(find.widgetWithText(TextField, 'Nominal Pembayaran (Rp)'), '50.000');
      await tester.tap(find.text('Konfirmasi Pembayaran'));
      await pumpUi(tester, 250);
      expect(find.text('Rp 150.000'), findsWidgets);

      // Return to dashboard dock cleanly
      await tester.ensureVisible(find.byIcon(Icons.arrow_back_rounded).first);
      await pumpUi(tester, 100);
      await tester.tap(find.byIcon(Icons.arrow_back_rounded).first);
      await pumpUi(tester, 200);

      // 2. Patungan wizard validates Step 1 empty label, Step 3 empty participants, and persists menu items
      await openJelajahAndGo(tester, 'Patungan');
      await tester.tap(find.text('Patungan baru'));
      await pumpUi(tester, 200);

      // Step 1 empty 'Untuk apa' must stay on Step 1 with error
      await tester.tap(find.text('Lanjut ke Rincian Menu'));
      await pumpUi(tester, 200);
      expect(find.textContaining('Langkah 1 dari 3'), findsOneWidget);

      await tester.enterText(find.widgetWithText(TextField, 'Mis. Bakmi GM'), 'Makan Siang');
      await tester.tap(find.text('Lanjut ke Rincian Menu'));
      await pumpUi(tester, 200);
      expect(find.textContaining('Langkah 2 dari 3'), findsOneWidget);

      // Add 2 menu items on Step 2
      await tester.enterText(find.widgetWithText(TextField, 'Nama menu'), 'Nasi Goreng');
      await tester.enterText(find.widgetWithText(TextField, 'Harga'), '75.000');
      await tester.tap(find.byTooltip('Tambah item menu'));
      await pumpUi(tester, 150);
      await tester.enterText(find.widgetWithText(TextField, 'Nama menu'), 'Es Teh');
      await tester.enterText(find.widgetWithText(TextField, 'Harga'), '25.000');
      await tester.tap(find.byTooltip('Tambah item menu'));
      await pumpUi(tester, 150);

      await tester.tap(find.text('Lanjut'));
      await pumpUi(tester, 200);
      expect(find.textContaining('Langkah 3 dari 3'), findsOneWidget);

      // Step 3 empty participants must stay open & show error
      await tester.enterText(find.widgetWithText(TextField, 'Budi, Ani, Raka'), '');
      await pumpUi(tester, 150);
      expect(find.textContaining('dibagi 1 orang'), findsOneWidget);
      await tester.tap(find.text('Simpan Patungan'));
      await pumpUi(tester, 250);
      expect(find.textContaining('Minimal 1 teman'), findsOneWidget);

      await tester.enterText(find.widgetWithText(TextField, 'Budi, Ani, Raka'), 'Budi');
      await pumpUi(tester, 150);
      expect(find.textContaining('dibagi 2 orang'), findsOneWidget);
      await tester.tap(find.text('Simpan Patungan'));
      await pumpUi(tester, 250);
      expect(find.text('Simpan Patungan'), findsNothing);

      final st = RustBridge.instance.call('get_state', {'mode': 'personal'});
      final splits = st['db']['splits'] as List;
      expect(splits.length, 1);
      expect((splits.first['items'] as List).length, 2, reason: 'Step 2 menu items must persist in create_split');
      expect(find.text('Nasi Goreng'), findsOneWidget);
      expect(find.text('Es Teh'), findsOneWidget);
    });

    testWidgets('E2E-09.4: Wallets, Goals & Assets validate inputs, parse formatted amounts, and clamp allocation percentages', (tester) async {
      // Negative wallet balance must NOT cause -50000000% allocation on AssetsPage
      final w = RustBridge.instance.call('create_wallet', {
        'name': 'Dompet Minus',
        'kind': 'bank',
        'balance': -500000,
        'mode': 'personal',
      });
      final g = RustBridge.instance.call('create_goal', {
        'name': 'Laptop Baru',
        'target_amount': 10000000,
        'deadline': '2027-01-01',
        'mode': 'personal',
      });

      // Backend validations must reject empty/non-positive values
      expect(
        () => RustBridge.instance.call('update_wallet', {'id': w['id'], 'name': '   '}),
        throwsA(isA<StateError>()),
      );
      expect(
        () => RustBridge.instance.call('create_goal', {'name': 'Bad', 'target_amount': 0, 'mode': 'personal'}),
        throwsA(isA<StateError>()),
      );
      expect(
        () => RustBridge.instance.call('contribute_goal', {'id': g['id'], 'amount': -50000}),
        throwsA(isA<StateError>()),
      );
      expect(
        () => RustBridge.instance.call('create_asset', {'name': 'Emas', 'purchase_price': 0, 'current_value': 0, 'mode': 'personal'}),
        throwsA(isA<StateError>()),
      );

      // 1. AssetsPage with negative liquid balance must show 0%, NOT negative huge %
      await pumpApp(tester);
      await openJelajahAndGo(tester, 'Aset');
      expect(find.textContaining('0% · 1 dompet'), findsOneWidget);

      // Try creating Rp 0 asset -> inline error; then 2.500.000 -> succeeds
      await tester.tap(find.byIcon(Icons.add_rounded).first);
      await pumpUi(tester, 200);
      await tester.enterText(find.widgetWithText(TextField, 'Nama Aset (mis. Emas Antam, Motor)'), 'Emas Antam');
      await tester.enterText(find.widgetWithText(TextField, 'Nilai Sekarang (Rp)'), '0');
      await tester.tap(find.text('Simpan'));
      await pumpUi(tester, 200);
      expect(find.textContaining('lebih dari Rp 0'), findsOneWidget);

      await tester.enterText(find.widgetWithText(TextField, 'Nilai Sekarang (Rp)'), '2.500.000');
      await pumpUi(tester, 150);
      await tester.tap(find.text('Simpan'));
      await pumpUi(tester, 250);
      expect(find.text('Emas Antam'), findsOneWidget);
      expect(find.text('Rp 2.500.000'), findsWidgets);

      // Return to dock -> GoalsPage contribute rejects 0 and parses dot-formatted 250.000
      await tester.ensureVisible(find.byIcon(Icons.arrow_back_rounded).first);
      await tester.tap(find.byIcon(Icons.arrow_back_rounded).first);
      await pumpUi(tester, 200);
      await openJelajahAndGo(tester, 'Target');
      await tester.ensureVisible(find.textContaining('Nabung'));
      await tester.tap(find.textContaining('Nabung'));
      await pumpUi(tester, 200);

      await tester.enterText(find.widgetWithText(TextField, 'Nominal Setoran (Rp)'), '0');
      await tester.tap(find.text('Tambah Tabungan'));
      await pumpUi(tester, 200);
      expect(find.textContaining('lebih dari Rp 0'), findsOneWidget);

      await tester.enterText(find.widgetWithText(TextField, 'Nominal Setoran (Rp)'), '250.000');
      await pumpUi(tester, 150);
      await tester.tap(find.text('Tambah Tabungan'));
      await pumpUi(tester, 250);
      expect(find.textContaining('Rp 250.000'), findsWidgets);

      // Return to dock -> WalletsPage rename rejects blank & updates formatted 1.250.000
      await tester.ensureVisible(find.byIcon(Icons.arrow_back_rounded).first);
      await tester.tap(find.byIcon(Icons.arrow_back_rounded).first);
      await pumpUi(tester, 200);
      await tester.tap(find.byTooltip('Dompet'));
      await pumpUi(tester, 200);
      await tester.tap(find.byIcon(Icons.north_east_rounded).first);
      await pumpUi(tester, 200);

      await tester.enterText(find.widgetWithText(TextField, 'Nama Dompet'), '   ');
      await tester.tap(find.text('Simpan'));
      await pumpUi(tester, 200);
      expect(find.textContaining('Nama dompet'), findsOneWidget);

      await tester.enterText(find.widgetWithText(TextField, 'Nama Dompet'), 'BCA Utama');
      await tester.enterText(find.widgetWithText(TextField, 'Sesuaikan Saldo (Rp)'), '1.250.000');
      await pumpUi(tester, 150);
      await tester.tap(find.text('Simpan'));
      await pumpUi(tester, 250);

      final st = RustBridge.instance.call('get_state', {'mode': 'personal'});
      final updated = (st['db']['wallets'] as List).firstWhere((x) => x['id'] == w['id']);
      expect(updated['name'], 'BCA Utama');
      expect(updated['balance'], 1250000);
    });

    test('E2E-12.1: moku_ocr parses individual currency tokens instead of concatenating all digits on a line', () {
      final res1 = RustBridge.instance.call('moku_ocr', {
        'raw_text': 'KOPI SENJA\nTOTAL (2 item) Rp 86.350',
      });
      expect(res1['amount'], 86350);

      final res2 = RustBridge.instance.call('moku_ocr', {
        'raw_text': 'TOKO ABC\nEs Kopi x2 50.000\nRoti 15.000',
      });
      expect(res2['amount'], 50000);

      final res3 = RustBridge.instance.call('moku_ocr', {
        'raw_text': 'CAFE XYZ\n10/04/2026 GRAND TOTAL Rp 45.000,00\nTunai 100.000\nKembali 55.000',
      });
      expect(res3['amount'], 45000);
    });

    testWidgets('E2E-07 & E2E-12.2: Moku AI formats negative cashflow properly, streak advances on active days, and StreakPage matches Rust levels', (tester) async {
      final w = RustBridge.instance.call('create_wallet', {
        'name': 'BCA',
        'kind': 'bank',
        'balance': 2000000,
        'mode': 'personal',
      });
      final now = DateTime.now();
      final today = now.toIso8601String().substring(0, 10);
      final yesterday = now.subtract(const Duration(days: 1)).toIso8601String().substring(0, 10);

      // Yesterday expense + Today income/expense -> streak progresses 1 -> 2 and net cashflow = -200k
      RustBridge.instance.call('create_tx', {
        'tx_type': 'income',
        'amount': 300000,
        'date': yesterday,
        'description': 'Bonus',
        'category_id': 'cat-salary',
        'wallet_id': w['id'],
        'mode': 'personal',
      });
      var st = RustBridge.instance.call('get_state', {'mode': 'personal'});
      expect(st['db']['streak']['current_streak'], 1);
      expect(st['db']['streak']['total_days'], 1);

      RustBridge.instance.call('create_tx', {
        'tx_type': 'expense',
        'amount': 500000,
        'date': today,
        'description': 'Belanja',
        'category_id': 'cat-shop',
        'wallet_id': w['id'],
        'mode': 'personal',
      });
      st = RustBridge.instance.call('get_state', {'mode': 'personal'});
      expect(st['db']['streak']['current_streak'], 2);
      expect(st['db']['streak']['longest_streak'], 2);
      expect(st['db']['streak']['total_days'], 2);

      // Moku AI negative cashflow must render '-Rp 200.000', never '+Rp -200.000'
      final chatRes = RustBridge.instance.call('moku_chat', {'message': 'apakah budget bulan ini aman?'});
      final reply = chatRes['content'] as String;
      expect(reply, contains('-Rp 200.000'));
      expect(reply.contains('+Rp -'), false);

      // Verify reset_streak resets streak & consecutive 21 days yields Lv.5 matching Rust moku_level == 5
      RustBridge.instance.call('reset_streak');
      st = RustBridge.instance.call('get_state', {'mode': 'personal'});
      expect(st['db']['streak']['current_streak'], 0);
      RustBridge.instance.call('toggle_no_spend', {
        'date': now.subtract(const Duration(days: 22)).toIso8601String().substring(0, 10),
        'mode': 'personal',
      });
      st = RustBridge.instance.call('get_state', {'mode': 'personal'});
      expect(st['db']['streak']['current_streak'], 1);

      for (int daysAgo = 21; daysAgo >= 2; daysAgo--) {
        RustBridge.instance.call('toggle_no_spend', {
          'date': now.subtract(Duration(days: daysAgo)).toIso8601String().substring(0, 10),
          'mode': 'personal',
        });
      }
      st = RustBridge.instance.call('get_state', {'mode': 'personal'});
      expect(st['db']['streak']['current_streak'], 21);
      expect(st['report']['moku_level'], 5);
      await pumpApp(tester);
      await tester.tap(find.textContaining('hari').first);
      await pumpUi(tester, 200);
      expect(find.text('Lv5 · Penjaga Hemat'), findsOneWidget);
    });

    testWidgets('E2E-11.2: Mode switches clear stale filters and Couple/Business views render safely without blank labels or crashes', (tester) async {
      final pw = RustBridge.instance.call('create_wallet', {
        'name': 'Dompet Pribadi',
        'kind': 'bank',
        'balance': 1000000,
        'mode': 'personal',
      });
      final cw = RustBridge.instance.call('create_wallet', {
        'name': 'Dompet Couple',
        'kind': 'bank',
        'balance': 2000000,
        'mode': 'couple',
      });
      final today = DateTime.now().toIso8601String().substring(0, 10);
      RustBridge.instance.call('create_tx', {
        'tx_type': 'expense',
        'amount': 20000,
        'date': today,
        'description': 'Belanja Pribadi',
        'wallet_id': pw['id'],
        'mode': 'personal',
      });
      RustBridge.instance.call('create_tx', {
        'tx_type': 'expense',
        'amount': 80000,
        'date': today,
        'description': 'Makan Couple',
        'wallet_id': cw['id'],
        'mode': 'couple',
      });
      // Edge case: member with empty name in Business must not crash BusinessTeamPage substring(0, 1)
      RustBridge.instance.call('add_business_member', {
        'name': '',
        'email': 'anon@bisnis.id',
        'role': 'staff',
      });

      await pumpApp(tester);
      // Enable selection mode / verify Personal item, then switch to Couple mode -> stale selection/filters must clear
      expect(find.text('Belanja Pribadi'), findsOneWidget);
      await tester.ensureVisible(find.text('Pilih'));
      await tester.tap(find.text('Pilih'));
      await pumpUi(tester, 150);
      expect(find.text('Batal'), findsOneWidget);

      await tester.tap(find.byTooltip('Jelajah'));
      await pumpUi(tester, 200);
      await tester.tap(find.text('Ganti'));
      await pumpUi(tester, 200);
      await tester.tap(find.textContaining('Couple').last);
      await pumpUi(tester, 250);
      expect(find.text('Makan Couple'), findsOneWidget);
      expect(find.text('Batal'), findsNothing);

      // CoupleTeamPage: must not render blank 'Kode Undangan:  · Aktif s/d '
      await openJelajahAndGo(tester, 'Ruang Couple');
      expect(find.textContaining('· Aktif s/d '), findsNothing);
      await tester.enterText(find.widgetWithText(TextField, 'Ubah Nama Ruang Bersama'), 'Keluarga Harmonis');
      await tester.ensureVisible(find.text('Simpan Nama Ruang'));
      await tester.tap(find.text('Simpan Nama Ruang'));
      await pumpUi(tester, 250);
      expect(find.text('Keluarga Harmonis'), findsWidgets);
      expect(find.text('Nama ruang bersama diperbarui'), findsOneWidget);
      ScaffoldMessenger.of(tester.element(find.byType(Scaffold).last)).removeCurrentSnackBar();
      await tester.ensureVisible(find.byIcon(Icons.arrow_back_rounded).first);
      await tester.tap(find.byIcon(Icons.arrow_back_rounded).first);
      await pumpUi(tester, 200);

      // Switch to Business mode -> check Prive Pemilik empty state & Tim & Peran no RangeError
      await tester.tap(find.byTooltip('Jelajah'));
      await pumpUi(tester, 200);
      await tester.tap(find.text('Ganti'));
      await pumpUi(tester, 200);
      await tester.tap(find.textContaining('Bisnis').last);
      await pumpUi(tester, 250);

      await openJelajahAndGo(tester, 'Prive Pemilik');
      expect(find.textContaining('Belum ada transaksi prive'), findsOneWidget);
      await tester.tap(find.byIcon(Icons.arrow_back_rounded).first);
      await pumpUi(tester, 200);

      await openJelajahAndGo(tester, 'Tim & Peran');
      expect(find.text('?'), findsOneWidget, reason: 'Empty member name must fallback safely without RangeError');
      expect(find.textContaining('· Aktif s/d '), findsNothing);
    });
  });
}
