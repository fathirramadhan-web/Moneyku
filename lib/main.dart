import 'package:material_ui/material_ui.dart';
import 'bridge/rust_bridge.dart';
import 'models/moneyku_models.dart';
import 'pages/assets_page.dart';
import 'pages/dashboard_page.dart';
import 'pages/debts_page.dart';
import 'pages/goals_page.dart';
import 'pages/modes_pages.dart';
import 'pages/patungan_page.dart';
import 'pages/profile_and_extra_pages.dart';
import 'pages/reports_page.dart';
import 'pages/moku_ai_page.dart';
import 'pages/settings_page.dart';
import 'pages/streak_page.dart';
import 'pages/subscriptions_page.dart';
import 'pages/transactions_page.dart';
import 'pages/wallets_page.dart';
import 'shell/app_shell.dart';
import 'theme/glass_theme.dart';
import 'widgets/catat_sheet.dart';
import 'widgets/jelajah_sheet.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await RustBridge.instance.init();
  runApp(const MoneykuApp());
}

class MoneykuApp extends StatefulWidget {
  const MoneykuApp({super.key});

  @override
  State<MoneykuApp> createState() => _MoneykuAppState();
}

class _MoneykuAppState extends State<MoneykuApp> {
  MoneykuStateData? _data;
  String _mode = 'personal';
  String _ym = DateTime.now().toIso8601String().substring(0, 7);
  String _route = '/dashboard';
  String _txFilter = 'all';
  String _search = '';
  bool _locked = false;
  String? _shareBadgeId;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  void _refresh() {
    final resp = RustBridge.instance.call('get_state', {'mode': _mode, 'ym': _ym});
    final parsed = MoneykuStateData.fromResponse(resp);
    final isFirstLoad = _data == null;
    setState(() {
      _data = parsed;
      if (isFirstLoad && parsed.settings['pin_enabled'] == true) {
        _locked = true;
      }
    });
  }

  void _resetAllState() {
    setState(() {
      _mode = 'personal';
      _ym = DateTime.now().toIso8601String().substring(0, 7);
      _txFilter = 'all';
      _search = '';
      _locked = false;
      _shareBadgeId = null;
    });
    _refresh();
  }

  void _openCatat(
    BuildContext ctx, {
    String type = 'expense',
    String? date,
    bool prive = false,
    String? walletId,
  }) {
    final d = _data;
    if (d == null) return;
    if (type == 'transfer' && d.wallets.where((w) => w.mode == _mode).length < 2) {
      ScaffoldMessenger.of(ctx).showSnackBar(
        const SnackBar(content: Text('Buat minimal 2 dompet di mode ini untuk transfer antar dompet')),
      );
      return;
    }
    showModalBottomSheet(
      context: ctx,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => CatatSheet(
        data: d,
        mode: _mode,
        initialType: type,
        initialDate: date ?? DateTime.now().toIso8601String().substring(0, 10),
        initialPrive: prive,
        initialWalletId: walletId,
        onSaved: _refresh,
      ),
    );
  }

  void _openNotifications(BuildContext ctx) {
    final d = _data;
    if (d == null) return;
    final palette = MoneykuPalette.fromSettings(d.settings);
    showMoneykuSheet<void>(
      context: ctx,
      palette: palette,
      title: 'Notifikasi',
      builder: (sCtx) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (d.notifications.isEmpty)
            Container(
              padding: const EdgeInsets.symmetric(vertical: 34),
              decoration: BoxDecoration(color: palette.sheetCard, borderRadius: BorderRadius.circular(20)),
              child: Column(
                children: [
                  Icon(Icons.notifications_off_outlined, size: 40, color: palette.sheetMute),
                  const SizedBox(height: 8),
                  Text('Tidak ada notifikasi', style: TextStyle(fontWeight: FontWeight.w800, color: palette.sheetFg)),
                  const SizedBox(height: 4),
                  Text('Kami akan kabari kalau ada yang penting', style: TextStyle(fontSize: 12.5, color: palette.sheetMute)),
                ],
              ),
            )
          else ...[
            for (final n in d.notifications)
              Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: n['is_read'] == true ? palette.sheetCard : palette.accent.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(n['title'].toString(),
                              style: TextStyle(fontWeight: FontWeight.w800, color: palette.sheetFg)),
                        ),
                        Text(n['created_at'].toString(), style: TextStyle(fontSize: 11, color: palette.sheetMute)),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(n['body'].toString(), style: TextStyle(fontSize: 13, color: palette.sheetMute)),
                  ],
                ),
              ),
            const SizedBox(height: 6),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: palette.accent,
                foregroundColor: palette.accentOnColor,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
              ),
              onPressed: () {
                RustBridge.instance.call('read_notifications');
                _refresh();
                Navigator.pop(sCtx);
              },
              child: const Text('Tandai Semua Dibaca', style: TextStyle(fontWeight: FontWeight.w800)),
            ),
          ],
        ],
      ),
    );
  }

  void _navigate(String next) {
    setState(() => _route = next);
  }

  Widget _buildRouteBody(BuildContext ctx) {
    final d = _data!;
    switch (_route) {
      case '/wallets':
        return WalletsPage(
          data: d,
          mode: _mode,
          onRefresh: _refresh,
          onOpenCatat: (wid) => _openCatat(ctx, walletId: wid),
          onOpenTransfer: () => _openCatat(ctx, type: 'transfer'),
          onNavigate: _navigate,
        );
      case '/transactions':
        return TransactionsPage(
          data: d,
          mode: _mode,
          ym: _ym,
          onShiftYm: (delta) {
            setState(() => _ym = shiftYm(_ym, delta));
            _refresh();
          },
          onBack: () => _navigate('/dashboard'),
          onOpenCatat: () => _openCatat(ctx),
          onRefresh: _refresh,
        );
      case '/reports':
      case '/budget':
      case '/calendar':
        final initTab = _route == '/budget'
            ? 'anggaran'
            : _route == '/calendar'
                ? 'kalender'
                : 'ringkasan';
        return ReportsPage(
          data: d,
          mode: _mode,
          ym: _ym,
          initialTab: initTab,
          onShiftYm: (delta) {
            setState(() => _ym = shiftYm(_ym, delta));
            _refresh();
          },
          onNavigate: _navigate,
          onRefresh: _refresh,
          onOpenCatatForDate: (date) => _openCatat(ctx, date: date),
        );
      case '/goals':
        return GoalsPage(
          data: d,
          mode: _mode,
          onBack: () => _navigate('/dashboard'),
          onRefresh: _refresh,
        );
      case '/debts':
        return DebtsPage(
          data: d,
          mode: _mode,
          onBack: () => _navigate('/dashboard'),
          onRefresh: _refresh,
        );
      case '/patungan':
        return PatunganPage(
          data: d,
          onBack: () => _navigate('/dashboard'),
          onRefresh: _refresh,
        );
      case '/subscriptions':
        return SubscriptionsPage(
          data: d,
          mode: _mode,
          onBack: () => _navigate('/dashboard'),
          onRefresh: _refresh,
        );
      case '/assets':
        return AssetsPage(
          data: d,
          mode: _mode,
          onBack: () => _navigate('/dashboard'),
          onToggleHideBalance: () {
            final next = Map<String, dynamic>.from(d.settings)
              ..['balance_hidden'] = !(d.settings['balance_hidden'] == true);
            RustBridge.instance.call('update_settings', next);
            _refresh();
          },
          onRefresh: _refresh,
        );
      case '/streak':
        return StreakPage(
          data: d,
          mode: _mode,
          onBack: () => _navigate('/dashboard'),
          onRefresh: _refresh,
          onOpenCatatForDate: (date) => _openCatat(ctx, date: date),
          initialShareBadgeId: _shareBadgeId,
          onClearShareBadge: () {
            if (_shareBadgeId != null) {
              setState(() => _shareBadgeId = null);
            }
          },
        );
      case '/moku-ai':
        return MokuAiPage(
          data: d,
          onBack: () => _navigate('/dashboard'),
          onRefresh: _refresh,
        );
      case '/profile':
        return ProfilePage(
          data: d,
          onBack: () => _navigate('/dashboard'),
          onNavigate: _navigate,
          onRefresh: _refresh,
          onShareBadge: (badgeId) {
            setState(() {
              _shareBadgeId = badgeId;
              _route = '/streak';
            });
          },
        );
      case '/billing':
        return BillingPage(data: d, onBack: () => _navigate('/dashboard'));
      case '/referral':
        return ReferralPage(data: d, onBack: () => _navigate('/dashboard'));
      case '/support':
        return SupportPage(data: d, onBack: () => _navigate('/dashboard'), onRefresh: _refresh);
      case '/settings':
        return SettingsPage(
          data: d,
          onBack: () => _navigate('/dashboard'),
          onRefresh: _refresh,
          onLockNow: () => setState(() => _locked = true),
          onNavigate: _navigate,
          onResetAll: _resetAllState,
        );
      case '/couple/review':
        return CoupleReviewPage(data: d, onBack: () => _navigate('/dashboard'), onRefresh: _refresh);
      case '/couple/team':
        return CoupleTeamPage(data: d, onBack: () => _navigate('/dashboard'), onRefresh: _refresh);
      case '/business/approvals':
        return BusinessApprovalsPage(data: d, onBack: () => _navigate('/dashboard'), onRefresh: _refresh);
      case '/business/prive':
        return BusinessPrivePage(
          data: d,
          onBack: () => _navigate('/dashboard'),
          onAddPrive: () => _openCatat(ctx, type: 'expense', prive: true),
        );
      case '/business/team':
        return BusinessTeamPage(data: d, onBack: () => _navigate('/dashboard'), onRefresh: _refresh);
      default:
        return DashboardPage(
          data: d,
          mode: _mode,
          ym: _ym,
          txFilter: _txFilter,
          search: _search,
          onShiftYm: (delta) {
            setState(() => _ym = shiftYm(_ym, delta));
            _refresh();
          },
          onTxFilter: (f) => setState(() => _txFilter = f),
          onSearch: (q) => setState(() => _search = q),
          onNavigate: _navigate,
          onOpenCatat: () => _openCatat(ctx),
          onOpenTransfer: () => _openCatat(ctx, type: 'transfer'),
          onOpenNotifications: () => _openNotifications(ctx),
          onToggleHideBalance: () {
            final next = Map<String, dynamic>.from(d.settings)
              ..['balance_hidden'] = !(d.settings['balance_hidden'] == true);
            RustBridge.instance.call('update_settings', next);
            _refresh();
          },
          onRefresh: _refresh,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final d = _data;
    final palette = d != null ? MoneykuPalette.fromSettings(d.settings) : const MoneykuPalette();
    final brightness = palette.sheetIsDark ? Brightness.dark : Brightness.light;

    return MaterialApp(
      title: 'Moneyku',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: brightness,
        colorSchemeSeed: palette.accent,
        useMaterial3: true,
        scaffoldBackgroundColor: palette.heroBg,
      ),
      home: d == null
          ? const Scaffold(
              backgroundColor: Color(0xFF071311),
              body: Center(child: CircularProgressIndicator(color: Color(0xFF00E599))),
            )
          : Builder(
              builder: (ctx) => PopScope(
                canPop: _route == '/dashboard' && !_locked,
                onPopInvokedWithResult: (didPop, _) {
                  if (!didPop && !_locked && _route != '/dashboard') {
                    _navigate('/dashboard');
                  }
                },
                child: Stack(
                  children: [
                    Scaffold(
                    backgroundColor: palette.heroBg,
                    body: AppShell(
                      data: d,
                      mode: _mode,
                      route: _route,
                      onNavigate: _navigate,
                      onOpenCatat: () => _openCatat(ctx),
                      onOpenTransfer: () => _openCatat(ctx, type: 'transfer'),
                      onOpenModeSwitch: () => showModeSwitcherModal(
                        context: ctx,
                        data: d,
                        currentMode: _mode,
                        onSelectMode: (m) {
                          setState(() {
                            _mode = m;
                            _route = '/dashboard';
                          });
                          _refresh();
                        },
                        onNavigate: _navigate,
                      ),
                      onOpenJelajah: () => showJelajahSheet(
                        context: ctx,
                        data: d,
                        mode: _mode,
                        onNavigate: _navigate,
                        onOpenModeSwitch: () => showModeSwitcherModal(
                          context: ctx,
                          data: d,
                          currentMode: _mode,
                          onSelectMode: (m) {
                            setState(() {
                              _mode = m;
                              _route = '/dashboard';
                            });
                            _refresh();
                          },
                          onNavigate: _navigate,
                        ),
                      ),
                      onToggleHideBalance: () {
                        final next = Map<String, dynamic>.from(d.settings)
                          ..['balance_hidden'] = !(d.settings['balance_hidden'] == true);
                        RustBridge.instance.call('update_settings', next);
                        _refresh();
                      },
                      child: _buildRouteBody(ctx),
                    ),
                  ),
                    if (_locked)
                      _PinLockOverlay(
                        expectedPin: d.settings['pin_code']?.toString() ?? '123456',
                        palette: palette,
                        onUnlock: () => setState(() => _locked = false),
                      ),
                  ],
                ),
              ),
            ),
    );
  }
}

class _PinLockOverlay extends StatefulWidget {
  final String expectedPin;
  final MoneykuPalette palette;
  final VoidCallback onUnlock;
  const _PinLockOverlay({
    required this.expectedPin,
    required this.palette,
    required this.onUnlock,
  });

  @override
  State<_PinLockOverlay> createState() => _PinLockOverlayState();
}

class _PinLockOverlayState extends State<_PinLockOverlay> {
  final _ctrl = TextEditingController();
  String? _err;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _check() {
    if (_ctrl.text == widget.expectedPin) {
      widget.onUnlock();
    } else {
      setState(() => _err = 'PIN salah, coba lagi');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFF071311).withValues(alpha: 0.96),
      child: Center(
        child: Container(
          width: 340,
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: const Color(0xFF0E1F1C),
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: widget.palette.accent.withValues(alpha: 0.35)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const MokuMascotImage(level: 5, size: 88),
              const SizedBox(height: 12),
              const Text('Moneyku Terkunci',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: Colors.white)),
              const SizedBox(height: 6),
              const Text('Masukkan PIN keamanan untuk membuka dompetmu',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12.5, color: Color(0xFF9BB0AB))),
              const SizedBox(height: 16),
              TextField(
                controller: _ctrl,
                obscureText: true,
                keyboardType: TextInputType.number,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white, fontSize: 22, letterSpacing: 6),
                onSubmitted: (_) => _check(),
                decoration: InputDecoration(
                  hintText: '••••••',
                  errorText: _err,
                  filled: true,
                  fillColor: Colors.white.withValues(alpha: 0.08),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                ),
              ),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: widget.palette.accent,
                    foregroundColor: widget.palette.accentOnColor,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
                  ),
                  onPressed: _check,
                  child: const Text('Buka Moneyku', style: TextStyle(fontWeight: FontWeight.w800)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
