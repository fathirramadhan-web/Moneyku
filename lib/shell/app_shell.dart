import 'dart:ui';
import 'package:material_ui/material_ui.dart';
import '../models/moneyku_models.dart';
import '../theme/glass_theme.dart';

class AppShell extends StatelessWidget {
  final MoneykuStateData data;
  final String mode;
  final String route;
  final ValueChanged<String> onNavigate;
  final VoidCallback onOpenCatat;
  final VoidCallback onOpenTransfer;
  final VoidCallback onOpenModeSwitch;
  final VoidCallback onOpenJelajah;
  final VoidCallback onToggleHideBalance;
  final Widget child;

  const AppShell({
    super.key,
    required this.data,
    required this.mode,
    required this.route,
    required this.onNavigate,
    required this.onOpenCatat,
    required this.onOpenTransfer,
    required this.onOpenModeSwitch,
    required this.onOpenJelajah,
    required this.onToggleHideBalance,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final palette = MoneykuPalette.fromSettings(data.settings);
    final wide = MediaQuery.of(context).size.width >= 1024;
    final hidden = data.settings['balance_hidden'] == true;
    final totalBalance = data.wallets
        .where((w) => w.mode == mode && !w.excludeFromBalance)
        .fold<int>(0, (a, w) => a + w.balance);

    if (wide) {
      return Row(
        children: [
          _buildSidebar(palette, totalBalance, hidden),
          Expanded(child: child),
        ],
      );
    }

    return Stack(
      children: [
        Positioned.fill(child: child),
        Positioned(
          left: 18,
          right: 18,
          bottom: 14 + MediaQuery.of(context).padding.bottom * 0.4,
          child: _buildMobileDock(palette),
        ),
      ],
    );
  }

  Widget _buildSidebar(MoneykuPalette palette, int totalBalance, bool hidden) {
    final baseNav = [
      ('/dashboard', Icons.home_rounded, 'Beranda'),
      ('/wallets', Icons.account_balance_wallet_rounded, 'Dompet'),
      ('/transactions', Icons.swap_vert_rounded, 'Transaksi'),
      ('/reports', Icons.pie_chart_rounded, 'Laporan'),
      ('/budget', Icons.donut_large_rounded, 'Anggaran'),
      ('/calendar', Icons.calendar_month_rounded, 'Kalender'),
    ];
    final secNav = [
      ('/goals', Icons.track_changes_rounded, 'Target'),
      ('/debts', Icons.handshake_rounded, 'Hutang & Piutang'),
      ('/patungan', Icons.groups_rounded, 'Patungan'),
      ('/subscriptions', Icons.repeat_rounded, 'Rutin & Cicilan'),
      ('/assets', Icons.inventory_2_rounded, 'Aset'),
      ('/streak', Icons.local_fire_department_rounded, 'Streak & Moku'),
      ('/moku-ai', Icons.auto_awesome_rounded, 'Moku AI'),
    ];
    if (mode == 'couple') {
      secNav.insertAll(0, [
        ('/couple/review', Icons.fact_check_rounded, 'Perlu Konfirmasi'),
        ('/couple/team', Icons.favorite_rounded, 'Ruang Couple'),
      ]);
    } else if (mode == 'business') {
      baseNav.add(('/business/approvals', Icons.verified_rounded, 'Persetujuan'));
      secNav.insertAll(0, [
        ('/business/prive', Icons.sync_alt_rounded, 'Prive'),
        ('/business/team', Icons.apartment_rounded, 'Tim & Peran'),
      ]);
    }

    final modeLabel = mode == 'couple' ? 'Couple' : mode == 'business' ? 'Bisnis' : 'Personal';

    return Container(
      width: 276,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF071311),
        border: Border(right: BorderSide(color: Colors.white.withValues(alpha: 0.08))),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: InkWell(
                  onTap: () => onNavigate('/dashboard'),
                  child: Row(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: Image.asset('assets/icon/moneyku_icon.png', width: 32, height: 32),
                      ),
                      const SizedBox(width: 8),
                      const Flexible(
                        child: Text(
                          'Moneyku.',
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: Colors.white),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 6),
              InkWell(
                onTap: onOpenModeSwitch,
                borderRadius: BorderRadius.circular(999),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(modeLabel, style: const TextStyle(color: Colors.white, fontSize: 12.5, fontWeight: FontWeight.w700)),
                      const SizedBox(width: 4),
                      const Icon(Icons.keyboard_arrow_down_rounded, size: 16, color: Colors.white70),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              gradient: LinearGradient(
                colors: [
                  palette.accent.withValues(alpha: 0.22),
                  Colors.white.withValues(alpha: 0.06),
                ],
              ),
              border: Border.all(color: palette.accent.withValues(alpha: 0.35)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        'Saldo tercatat ($modeLabel)',
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 11.5, color: Color(0xFF9BB0AB)),
                      ),
                    ),
                    Semantics(
                      button: true,
                      label: hidden ? 'Tampilkan saldo' : 'Sembunyikan saldo',
                      excludeSemantics: true,
                      child: Tooltip(
                        message: hidden ? 'Tampilkan saldo' : 'Sembunyikan saldo',
                        child: InkWell(
                          onTap: onToggleHideBalance,
                          borderRadius: BorderRadius.circular(999),
                          child: Padding(
                            padding: const EdgeInsets.all(4),
                            child: Icon(
                              hidden ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                              size: 18,
                              color: Colors.white70,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  fmtRp(totalBalance, hidden: hidden),
                  style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w800, color: Colors.white),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: palette.accent,
                    foregroundColor: palette.accentOnColor,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
                  ),
                  onPressed: onOpenCatat,
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: const Text('Catat', style: TextStyle(fontWeight: FontWeight.w800)),
                ),
              ),
              const SizedBox(width: 8),
              OutlinedButton(
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.white,
                  side: BorderSide(color: Colors.white.withValues(alpha: 0.2)),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
                ),
                onPressed: onOpenTransfer,
                child: const Icon(Icons.swap_horiz_rounded, size: 18),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Expanded(
            child: ListView(
              children: [
                for (final item in baseNav) _sideItem(palette, item.$1, item.$2, item.$3),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Divider(color: Colors.white.withValues(alpha: 0.08), height: 1),
                ),
                for (final item in secNav) _sideItem(palette, item.$1, item.$2, item.$3),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Divider(color: Colors.white.withValues(alpha: 0.08), height: 1),
                ),
                _sideItem(palette, '/profile', Icons.person_outline_rounded, 'Profil & Lencana'),
                _sideItem(palette, '/settings', Icons.settings_outlined, 'Pengaturan'),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _sideItem(MoneykuPalette palette, String path, IconData icon, String label) {
    final active = route == path;
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: InkWell(
        onTap: () => onNavigate(path),
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            color: active ? palette.accent.withValues(alpha: 0.16) : Colors.transparent,
          ),
          child: Row(
            children: [
              Icon(icon, size: 19, color: active ? palette.accent : const Color(0xFF9BB0AB)),
              const SizedBox(width: 11),
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: active ? FontWeight.w800 : FontWeight.w600,
                    color: active ? Colors.white : const Color(0xFFCBD5E1),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMobileDock(MoneykuPalette palette) {
    final isGlass = data.settings['navbar_glass'] == true;
    final isHome = route == '/dashboard';
    final isWallets = route == '/wallets';
    final isReports = route == '/reports' || route == '/budget' || route == '/calendar';
    final isJelajah = !isHome && !isWallets && !isReports;

    final capsule = Container(
      height: 66,
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
      decoration: BoxDecoration(
        color: isGlass
            ? const Color(0xFF0A1715).withValues(alpha: 0.80)
            : const Color(0xFF0D1816),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: isGlass ? Colors.white.withValues(alpha: 0.16) : Colors.white.withValues(alpha: 0.08),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.28),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: _dockTab(
              label: 'Beranda',
              icon: Icons.home_rounded,
              active: isHome,
              onTap: () => onNavigate('/dashboard'),
            ),
          ),
          Expanded(
            child: _dockTab(
              label: 'Dompet',
              icon: Icons.account_balance_wallet_outlined,
              active: isWallets,
              onTap: () => onNavigate('/wallets'),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Semantics(
              button: true,
              label: 'Catat transaksi',
              excludeSemantics: true,
              child: Tooltip(
                message: 'Catat transaksi',
                child: GestureDetector(
                  onTap: onOpenCatat,
                  child: Container(
                    width: 58,
                    height: 54,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: palette.accent,
                      boxShadow: [
                        BoxShadow(
                          color: palette.accent.withValues(alpha: 0.38),
                          blurRadius: 12,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: Icon(Icons.add_rounded, size: 28, color: palette.accentOnColor),
                  ),
                ),
              ),
            ),
          ),
          Expanded(
            child: _dockTab(
              label: 'Laporan',
              icon: Icons.pie_chart_outline_rounded,
              active: isReports,
              onTap: () => onNavigate('/reports'),
            ),
          ),
          Expanded(
            child: _dockTab(
              label: 'Jelajah',
              icon: Icons.grid_view_rounded,
              active: isJelajah,
              onTap: onOpenJelajah,
            ),
          ),
        ],
      ),
    );

    if (!isGlass) return capsule;
    return ClipRRect(
      borderRadius: BorderRadius.circular(999),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
        child: capsule,
      ),
    );
  }

  Widget _dockTab({
    required String label,
    required IconData icon,
    required bool active,
    required VoidCallback onTap,
  }) {
    return Semantics(
      button: true,
      selected: active,
      label: label,
      excludeSemantics: true,
      child: Tooltip(
        message: label,
        child: GestureDetector(
          onTap: onTap,
          behavior: HitTestBehavior.opaque,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            height: 54,
            decoration: BoxDecoration(
              color: active ? Colors.white : Colors.transparent,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Icon(
              icon,
              size: 24,
              color: active ? const Color(0xFF0A1715) : const Color(0xFF8FA39E),
            ),
          ),
        ),
      ),
    );
  }
}
