import 'dart:io';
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
  await tester.scrollUntilVisible(find.text(label), 150, scrollable: find.byType(Scrollable).last);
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
  });
}
