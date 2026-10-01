import 'dart:ui';
import 'package:material_ui/material_ui.dart';

class GlassTokens {
  static const Color bgDark = Color(0xFF071311);
  static const Color bgHeroMid = Color(0xFF0C221E);
  static const Color bgLight = Color(0xFFF3F6F5);
  static const Color emerald = Color(0xFF00E599);
  static const Color emeraldDeep = Color(0xFF10B981);
  static const Color cyan = Color(0xFF06B6D4);
  static const Color lime = Color(0xFF00E599);
  static const Color violet = Color(0xFF8B5CF6);
  static const Color amber = Color(0xFFF59E0B);
  static const Color pos = Color(0xFF15803D);
  static const Color posBright = Color(0xFF34D399);
  static const Color neg = Color(0xFFDC2626);
  static const Color negBright = Color(0xFFFB7185);
  static const Color warn = Color(0xFFF59E0B);

  static Color fg(bool isDark) => isDark ? const Color(0xFFF8FAFC) : const Color(0xFF111827);
  static Color mute(bool isDark) => isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B);
  static Color glassFill(bool isDark) => isDark ? Colors.white.withValues(alpha: 0.08) : Colors.white;
  static Color glassStrong(bool isDark) => isDark ? Colors.white.withValues(alpha: 0.14) : const Color(0xFFF8FAFC);
  static Color glassBorder(bool isDark) => isDark ? Colors.white.withValues(alpha: 0.14) : const Color(0xFFE2E8F0);
}

class MoneykuPalette {
  final String displayMode; // "dua_warna" | "terang" | "gelap"
  final String accentTheme; // "mint" | "ocean" | "amber" | "violet"

  const MoneykuPalette({
    this.displayMode = 'dua_warna',
    this.accentTheme = 'mint',
  });

  factory MoneykuPalette.fromSettings(Map<String, dynamic> settings) {
    return MoneykuPalette(
      displayMode: settings['display_mode']?.toString() ?? 'dua_warna',
      accentTheme: settings['accent_theme']?.toString() ?? 'mint',
    );
  }

  bool get heroIsDark => displayMode != 'terang';
  bool get sheetIsDark => displayMode == 'gelap';

  Color get accent {
    switch (accentTheme) {
      case 'ocean':
        return const Color(0xFF22D3EE);
      case 'amber':
        return const Color(0xFFFBBF24);
      case 'violet':
        return const Color(0xFFA78BFA);
      default:
        return const Color(0xFF00E599);
    }
  }

  Color get accentOnColor => accentTheme == 'violet' ? Colors.white : const Color(0xFF052018);

  Color get heroBg => heroIsDark ? const Color(0xFF071311) : const Color(0xFFF1F5F4);
  Color get heroGlow => accent.withValues(alpha: heroIsDark ? 0.18 : 0.12);
  Color get heroFg => heroIsDark ? Colors.white : const Color(0xFF0F172A);
  Color get heroMute => heroIsDark ? const Color(0xFF9BB0AB) : const Color(0xFF64748B);
  Color get heroSurface => heroIsDark ? Colors.white.withValues(alpha: 0.09) : Colors.black.withValues(alpha: 0.06);
  Color get heroBorder => heroIsDark ? Colors.white.withValues(alpha: 0.14) : Colors.black.withValues(alpha: 0.08);

  Color get sheetBg => sheetIsDark ? const Color(0xFF0E1B18) : Colors.white;
  Color get sheetCard => sheetIsDark ? const Color(0xFF152723) : const Color(0xFFF5F7F6);
  Color get sheetFg => sheetIsDark ? const Color(0xFFF8FAFC) : const Color(0xFF111827);
  Color get sheetMute => sheetIsDark ? const Color(0xFF94A3B8) : const Color(0xFF6B7280);
  Color get sheetLine => sheetIsDark ? Colors.white.withValues(alpha: 0.10) : const Color(0xFFEAECEF);
  Color get posColor => sheetIsDark ? const Color(0xFF34D399) : const Color(0xFF157A41);
  Color get negColor => sheetIsDark ? const Color(0xFFFB7185) : const Color(0xFFC42F36);
}

String fmtRp(int amount, {bool hidden = false}) {
  if (hidden) return 'Rp ••••••';
  final neg = amount < 0;
  final s = amount.abs().toString();
  final buf = StringBuffer();
  for (int i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) buf.write('.');
    buf.write(s[i]);
  }
  return neg ? '-Rp $buf' : 'Rp $buf';
}

String fmtSignedRp(int amount, String txType, {bool hidden = false}) {
  if (hidden) return '••••••';
  final abs = fmtRp(amount.abs()).replaceFirst('Rp ', '');
  if (txType == 'income') return '+Rp $abs';
  if (txType == 'expense') return '-Rp $abs';
  return 'Rp $abs';
}

String ymLabel(String ym) {
  final parts = ym.split('-');
  if (parts.length != 2) return ym;
  final y = parts[0];
  final m = int.tryParse(parts[1]) ?? 1;
  const names = [
    'Januari', 'Februari', 'Maret', 'April', 'Mei', 'Juni',
    'Juli', 'Agustus', 'September', 'Oktober', 'November', 'Desember'
  ];
  return '${names[(m - 1).clamp(0, 11)]} $y';
}

String ymShortLabel(String ym) {
  final parts = ym.split('-');
  if (parts.length != 2) return ym;
  final m = int.tryParse(parts[1]) ?? 1;
  const names = ['Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', 'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'];
  return names[(m - 1).clamp(0, 11)];
}

String shiftYm(String ym, int delta) {
  final parts = ym.split('-');
  final y = int.tryParse(parts[0]) ?? 2026;
  final m = int.tryParse(parts[1]) ?? 1;
  final d = DateTime(y, m + delta, 1);
  return '${d.year}-${d.month.toString().padLeft(2, '0')}';
}

Color parseHexColor(String hex, [Color fallback = GlassTokens.emeraldDeep]) {
  final clean = hex.replaceAll('#', '');
  if (clean.length == 6) {
    final v = int.tryParse('FF$clean', radix: 16);
    if (v != null) return Color(v);
  }
  return fallback;
}

IconData walletKindIcon(String kind) {
  switch (kind) {
    case 'ewallet':
      return Icons.phone_android_rounded;
    case 'cash':
      return Icons.payments_rounded;
    case 'credit_card':
      return Icons.credit_card_rounded;
    default:
      return Icons.account_balance_rounded;
  }
}

String walletKindLabel(String kind) {
  switch (kind) {
    case 'ewallet':
      return 'E-Wallet';
    case 'cash':
      return 'Tunai';
    case 'credit_card':
      return 'Kartu Kredit';
    default:
      return 'Bank';
  }
}

IconData categoryVectorIcon(String? id, String? name) {
  final s = '${id ?? ''} ${name ?? ''}'.toLowerCase();
  if (s.contains('food') || s.contains('makan') || s.contains('kopi')) return Icons.restaurant_rounded;
  if (s.contains('transport') || s.contains('bensin') || s.contains('ojek')) return Icons.directions_car_rounded;
  if (s.contains('shop') || s.contains('belanja')) return Icons.shopping_bag_rounded;
  if (s.contains('bill') || s.contains('tagih') || s.contains('listrik')) return Icons.receipt_long_rounded;
  if (s.contains('health') || s.contains('sehat') || s.contains('obat')) return Icons.favorite_rounded;
  if (s.contains('fun') || s.contains('hibur') || s.contains('nonton')) return Icons.movie_rounded;
  if (s.contains('edu') || s.contains('belajar')) return Icons.school_rounded;
  if (s.contains('salary') || s.contains('gaji')) return Icons.work_rounded;
  if (s.contains('bonus') || s.contains('hadiah')) return Icons.card_giftcard_rounded;
  if (s.contains('invest') || s.contains('saham')) return Icons.trending_up_rounded;
  if (s.contains('save') || s.contains('tabung') || s.contains('darurat')) return Icons.savings_rounded;
  if (s.contains('transfer')) return Icons.swap_horiz_rounded;
  return Icons.label_rounded;
}

class MokuMascotImage extends StatelessWidget {
  final int level;
  final bool aiMode;
  final bool avatarOnly;
  final bool useGif;
  final double size;

  const MokuMascotImage({
    super.key,
    this.level = 1,
    this.aiMode = false,
    this.avatarOnly = false,
    this.useGif = false,
    this.size = 64,
  });

  String get assetPath {
    if (avatarOnly) return 'assets/mascot/moku_avatar.png';
    final ext = useGif ? 'gif' : 'png';
    if (aiMode) return 'assets/mascot/moku_ai.$ext';
    if (level <= 3) return 'assets/mascot/moku_egg.$ext';
    if (level <= 6) return 'assets/mascot/moku_happy.$ext';
    return 'assets/mascot/moku_master.$ext';
  }

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      assetPath,
      width: size,
      height: size,
      fit: BoxFit.contain,
      gaplessPlayback: true,
      errorBuilder: (_, _, _) => Icon(Icons.pets_rounded, size: size * 0.7, color: GlassTokens.emerald),
    );
  }
}

class MoneykuHeroBackdrop extends StatelessWidget {
  final MoneykuPalette palette;
  final Widget child;
  const MoneykuHeroBackdrop({super.key, required this.palette, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: palette.heroBg,
      child: Stack(
        children: [
          Positioned(
            top: -110,
            right: -70,
            child: IgnorePointer(
              child: Container(
                width: 340,
                height: 340,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [palette.heroGlow, Colors.transparent],
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            top: 40,
            left: -100,
            child: IgnorePointer(
              child: Container(
                width: 240,
                height: 240,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      GlassTokens.cyan.withValues(alpha: palette.heroIsDark ? 0.12 : 0.08),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
            ),
          ),
          child,
        ],
      ),
    );
  }
}

class MoneykuElevatedSheet extends StatelessWidget {
  final MoneykuPalette palette;
  final Widget child;
  final EdgeInsetsGeometry padding;

  const MoneykuElevatedSheet({
    super.key,
    required this.palette,
    required this.child,
    this.padding = const EdgeInsets.fromLTRB(18, 12, 18, 120),
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.16),
            blurRadius: 24,
            offset: const Offset(0, -6),
          ),
        ],
      ),
      child: Material(
        color: palette.sheetBg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
        clipBehavior: Clip.antiAlias,
        child: Padding(
          padding: padding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 38,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 14),
                  decoration: BoxDecoration(
                    color: palette.sheetMute.withValues(alpha: 0.35),
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              child,
            ],
          ),
        ),
      ),
    );
  }
}

class MoneykuHeroChip extends StatelessWidget {
  final String label;
  final IconData? icon;
  final bool selected;
  final MoneykuPalette palette;
  final VoidCallback onTap;

  const MoneykuHeroChip({
    super.key,
    required this.label,
    this.icon,
    this.selected = false,
    required this.palette,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? palette.accent : palette.heroSurface,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: selected ? palette.accent : palette.heroBorder),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 15, color: selected ? palette.accentOnColor : palette.accent),
              const SizedBox(width: 6),
            ],
            Text(
              label,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: selected ? palette.accentOnColor : palette.heroFg,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class MoneykuCircleBtn extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final Color? bg;
  final Color? fg;
  final double size;
  final bool hasDot;
  final Color? dotColor;
  final String? semanticLabel;

  const MoneykuCircleBtn({
    super.key,
    required this.icon,
    required this.onTap,
    this.bg,
    this.fg,
    this.size = 42,
    this.hasDot = false,
    this.dotColor,
    this.semanticLabel,
  });

  static String _defaultLabelFor(IconData icon) {
    if (icon == Icons.arrow_back_rounded) return 'Kembali';
    if (icon == Icons.close_rounded) return 'Tutup';
    if (icon == Icons.add_rounded) return 'Tambah';
    if (icon == Icons.tune_rounded) return 'Filter';
    if (icon == Icons.search_rounded) return 'Cari';
    if (icon == Icons.notifications_none_rounded) return 'Notifikasi';
    if (icon == Icons.auto_awesome_rounded) return 'Moku AI';
    if (icon == Icons.chevron_left_rounded) return 'Sebelumnya';
    if (icon == Icons.chevron_right_rounded) return 'Berikutnya';
    if (icon == Icons.visibility_outlined || icon == Icons.visibility_off_outlined) {
      return 'Tampilkan atau sembunyikan saldo';
    }
    if (icon == Icons.help_outline_rounded) return 'Bantuan';
    if (icon == Icons.camera_alt_outlined || icon == Icons.qr_code_scanner_rounded) return 'Pindai struk';
    if (icon == Icons.receipt_long_rounded) return 'Struk';
    if (icon == Icons.delete_outline_rounded) return 'Hapus';
    return 'Tombol aksi';
  }

  @override
  Widget build(BuildContext context) {
    final label = semanticLabel ?? _defaultLabelFor(icon);
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: Tooltip(
        message: label,
        excludeFromSemantics: true,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Material(
              color: bg ?? Colors.white.withValues(alpha: 0.11),
              shape: const CircleBorder(),
              child: InkWell(
                onTap: onTap,
                customBorder: const CircleBorder(),
                child: SizedBox(
                  width: size,
                  height: size,
                  child: Icon(icon, size: size * 0.48, color: fg ?? Colors.white),
                ),
              ),
            ),
            if (hasDot)
              Positioned(
                right: 1,
                top: 1,
                child: Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    color: dotColor ?? GlassTokens.emerald,
                    shape: BoxShape.circle,
                    border: Border.all(color: GlassTokens.bgDark, width: 1.5),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class MoneykuSegmentedPill extends StatelessWidget {
  final List<(String, String)> items;
  final String value;
  final ValueChanged<String> onChanged;
  final bool darkSurface;
  final Color? activeColor;
  final Color? activeTextColor;

  const MoneykuSegmentedPill({
    super.key,
    required this.items,
    required this.value,
    required this.onChanged,
    this.darkSurface = false,
    this.activeColor,
    this.activeTextColor,
  });

  @override
  Widget build(BuildContext context) {
    final trackColor = darkSurface
        ? Colors.white.withValues(alpha: 0.10)
        : const Color(0xFFF1F4F3);
    final selBg = activeColor ?? (darkSurface ? Colors.white : const Color(0xFF111827));
    final selFg = activeTextColor ?? (darkSurface ? const Color(0xFF111827) : Colors.white);
    final idleFg = darkSurface ? const Color(0xFF9BB0AB) : const Color(0xFF6B7280);

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: trackColor,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        children: items.map((item) {
          final active = item.$1 == value;
          return Expanded(
            child: GestureDetector(
              onTap: () => onChanged(item.$1),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 8),
                decoration: BoxDecoration(
                  color: active ? selBg : Colors.transparent,
                  borderRadius: BorderRadius.circular(999),
                ),
                alignment: Alignment.center,
                child: Text(
                  item.$2,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: active ? selFg : idleFg,
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

Future<T?> showMoneykuSheet<T>({
  required BuildContext context,
  required MoneykuPalette palette,
  required String title,
  String? trailingBadge,
  required Widget Function(BuildContext ctx) builder,
}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => Material(
      color: palette.sheetBg,
      borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
      clipBehavior: Clip.antiAlias,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.of(ctx).size.height * 0.90),
        child: Padding(
          padding: EdgeInsets.fromLTRB(20, 12, 20, MediaQuery.of(ctx).viewInsets.bottom + 24),
          child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 38,
                height: 4,
                margin: const EdgeInsets.only(bottom: 14),
                decoration: BoxDecoration(
                  color: palette.sheetMute.withValues(alpha: 0.35),
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
            Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: palette.sheetFg,
                    ),
                  ),
                ),
                if (trailingBadge != null) ...[
                  Text(
                    trailingBadge,
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: palette.sheetMute),
                  ),
                  const SizedBox(width: 10),
                ],
                MoneykuCircleBtn(
                  icon: Icons.close_rounded,
                  bg: palette.sheetCard,
                  fg: palette.sheetFg,
                  size: 36,
                  onTap: () => Navigator.pop(ctx),
                ),
              ],
            ),
            const SizedBox(height: 16),
            builder(ctx),
          ],
        ),
      ),
      ),
      ),
    ),
  );
}

class AuroraBackdrop extends StatelessWidget {
  final bool isDark;
  final Widget child;
  const AuroraBackdrop({super.key, required this.isDark, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: isDark ? GlassTokens.bgDark : GlassTokens.bgLight,
      child: Stack(
        children: [
          Positioned(
            top: -120,
            left: -100,
            child: _AuroraOrb(
              size: 420,
              color: GlassTokens.emerald.withValues(alpha: isDark ? 0.24 : 0.14),
            ),
          ),
          Positioned(
            top: 90,
            right: -130,
            child: _AuroraOrb(
              size: 440,
              color: GlassTokens.cyan.withValues(alpha: isDark ? 0.20 : 0.12),
            ),
          ),
          child,
        ],
      ),
    );
  }
}

class _AuroraOrb extends StatelessWidget {
  final double size;
  final Color color;
  const _AuroraOrb({required this.size, required this.color});

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(colors: [color, Colors.transparent]),
        ),
      ),
    );
  }
}

class GlassCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final bool hero;
  final VoidCallback? onTap;
  final Color? borderColor;
  final List<Color>? gradientColors;

  const GlassCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
    this.hero = false,
    this.onTap,
    this.borderColor,
    this.gradientColors,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final fill = hero
        ? [
            GlassTokens.emerald.withValues(alpha: isDark ? 0.18 : 0.14),
            (isDark ? const Color(0xFF0B1C19) : Colors.white).withValues(alpha: isDark ? 0.85 : 0.92),
          ]
        : (gradientColors ?? [GlassTokens.glassStrong(isDark), GlassTokens.glassFill(isDark)]);

    final box = ClipRRect(
      borderRadius: BorderRadius.circular(22),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: fill,
            ),
            border: Border.all(
              color: borderColor ??
                  (hero
                      ? GlassTokens.emerald.withValues(alpha: 0.38)
                      : GlassTokens.glassBorder(isDark)),
            ),
          ),
          child: child,
        ),
      ),
    );

    if (onTap == null) return box;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(22),
        child: box,
      ),
    );
  }
}

class GlassPillButton extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  final bool solid;
  final IconData? icon;
  final Color? textColor;

  const GlassPillButton({
    super.key,
    required this.label,
    required this.onTap,
    this.solid = false,
    this.icon,
    this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(999),
          color: solid ? GlassTokens.emerald : GlassTokens.glassFill(isDark),
          border: Border.all(
            color: solid ? GlassTokens.emerald : GlassTokens.glassBorder(isDark),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 16, color: textColor ?? (solid ? const Color(0xFF052018) : GlassTokens.fg(isDark))),
              const SizedBox(width: 6),
            ],
            Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: textColor ?? (solid ? const Color(0xFF052018) : GlassTokens.fg(isDark)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class GlassProgressBar extends StatelessWidget {
  final double progress;
  final bool over;
  final Color? color;
  const GlassProgressBar({super.key, required this.progress, this.over = false, this.color});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final clamped = progress.clamp(0.0, 1.0);
    return Container(
      height: 8,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(999),
        color: isDark ? Colors.white.withValues(alpha: 0.10) : Colors.black.withValues(alpha: 0.08),
      ),
      child: Align(
        alignment: Alignment.centerLeft,
        child: FractionallySizedBox(
          widthFactor: clamped,
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(999),
              color: over ? GlassTokens.neg : (color ?? GlassTokens.emerald),
            ),
          ),
        ),
      ),
    );
  }
}
