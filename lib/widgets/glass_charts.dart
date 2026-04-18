import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import '../theme/glass_theme.dart';

class SparklineChart extends StatelessWidget {
  final List<double> points;
  final Color color;
  final double height;
  const SparklineChart({
    super.key,
    required this.points,
    this.color = GlassTokens.emerald,
    this.height = 56,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      width: double.infinity,
      child: CustomPaint(painter: _SparklinePainter(points, color)),
    );
  }
}

class _SparklinePainter extends CustomPainter {
  final List<double> points;
  final Color color;
  _SparklinePainter(this.points, this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final pts = points.isEmpty ? [10.0, 14.0, 12.0, 18.0, 22.0] : points;
    final minV = pts.reduce(math.min);
    final maxV = pts.reduce(math.max);
    final span = (maxV - minV) == 0 ? 1.0 : (maxV - minV);
    final path = Path();
    for (int i = 0; i < pts.length; i++) {
      final x = (i / math.max(1, pts.length - 1)) * size.width;
      final y = size.height - 6 - ((pts[i] - minV) / span) * (size.height - 12);
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.8
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _SparklinePainter old) => old.points != points || old.color != color;
}

class CashflowSeriesPoint {
  final String label;
  final int income;
  final int expense;
  final bool isCurrent;
  CashflowSeriesPoint(this.label, this.income, this.expense, {this.isCurrent = false});
}

class CashflowBarChart extends StatelessWidget {
  final List<CashflowSeriesPoint> series;
  final Color incomeColor;
  final Color expenseColor;
  final Color labelColor;

  const CashflowBarChart({
    super.key,
    required this.series,
    this.incomeColor = Colors.white,
    this.expenseColor = GlassTokens.emerald,
    this.labelColor = const Color(0xFF9BB0AB),
  });

  @override
  Widget build(BuildContext context) {
    final maxVal = math.max(
      1,
      series.fold<int>(1, (m, p) => math.max(m, math.max(p.income, p.expense))),
    );
    return SizedBox(
      height: 120,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: series.map((s) {
          final hi = s.income == 0 ? 5.0 : math.max(8.0, (s.income / maxVal) * 86);
          final he = s.expense == 0 ? 5.0 : math.max(8.0, (s.expense / maxVal) * 86);
          return Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Container(
                      width: 11,
                      height: hi,
                      decoration: BoxDecoration(
                        color: s.income == 0 ? incomeColor.withValues(alpha: 0.25) : incomeColor,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                    const SizedBox(width: 4),
                    Container(
                      width: 11,
                      height: he,
                      decoration: BoxDecoration(
                        color: s.expense == 0
                            ? (s.isCurrent ? expenseColor : expenseColor.withValues(alpha: 0.28))
                            : expenseColor,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  s.label,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: s.isCurrent ? FontWeight.w800 : FontWeight.w500,
                    color: s.isCurrent ? incomeColor : labelColor,
                  ),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }
}

class DonutSlice {
  final String label;
  final int value;
  final Color color;
  DonutSlice(this.label, this.value, this.color);
}

class HeroDonutRing extends StatelessWidget {
  final List<DonutSlice> slices;
  final String topLabel;
  final String centerAmount;
  final String bottomLabel;
  final Color trackColor;
  final Color fgColor;
  final Color muteColor;

  const HeroDonutRing({
    super.key,
    required this.slices,
    required this.topLabel,
    required this.centerAmount,
    required this.bottomLabel,
    required this.trackColor,
    required this.fgColor,
    required this.muteColor,
  });

  @override
  Widget build(BuildContext context) {
    final total = slices.fold<int>(0, (a, s) => a + s.value);
    return Center(
      child: SizedBox(
        width: 184,
        height: 184,
        child: Stack(
          alignment: Alignment.center,
          children: [
            CustomPaint(
              size: const Size(184, 184),
              painter: _HeroDonutPainter(slices, total, trackColor),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(topLabel, style: TextStyle(fontSize: 11, color: muteColor)),
                  const SizedBox(height: 2),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      centerAmount,
                      style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: fgColor),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(bottomLabel, style: TextStyle(fontSize: 11, color: muteColor)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HeroDonutPainter extends CustomPainter {
  final List<DonutSlice> slices;
  final int total;
  final Color trackColor;
  _HeroDonutPainter(this.slices, this.total, this.trackColor);

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final bgPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 22
      ..color = trackColor;
    canvas.drawArc(rect.deflate(12), 0, math.pi * 2, false, bgPaint);

    if (total <= 0) return;
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 22
      ..strokeCap = StrokeCap.butt;
    double start = -math.pi / 2;
    for (final s in slices) {
      final sweep = (s.value / total) * math.pi * 2;
      stroke.color = s.color;
      canvas.drawArc(rect.deflate(12), start, sweep, false, stroke);
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(covariant _HeroDonutPainter old) =>
      old.slices != slices || old.total != total || old.trackColor != trackColor;
}

class CategoryDonutChart extends StatelessWidget {
  final List<DonutSlice> slices;
  final String centerLabel;
  final String centerSub;
  const CategoryDonutChart({
    super.key,
    required this.slices,
    required this.centerLabel,
    required this.centerSub,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final total = slices.fold<int>(0, (a, s) => a + s.value);
    if (total == 0) {
      return Padding(
        padding: const EdgeInsets.all(24),
        child: Center(
          child: Text('Belum ada data', style: TextStyle(color: GlassTokens.mute(isDark))),
        ),
      );
    }
    return Row(
      children: [
        SizedBox(
          width: 124,
          height: 124,
          child: Stack(
            alignment: Alignment.center,
            children: [
              CustomPaint(
                size: const Size(124, 124),
                painter: _DonutPainter(slices, total),
              ),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(centerLabel, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800)),
                  Text(centerSub, style: TextStyle(fontSize: 10, color: GlassTokens.mute(isDark))),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: slices.take(5).map((s) {
              final pct = ((s.value / total) * 100).round();
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 3),
                child: Row(
                  children: [
                    Container(width: 9, height: 9, decoration: BoxDecoration(shape: BoxShape.circle, color: s.color)),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(s.label, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12)),
                    ),
                    Text('$pct%', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                  ],
                ),
              );
            }).toList(),
          ),
        ),
      ],
    );
  }
}

class _DonutPainter extends CustomPainter {
  final List<DonutSlice> slices;
  final int total;
  _DonutPainter(this.slices, this.total);

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 18
      ..strokeCap = StrokeCap.butt;
    double start = -math.pi / 2;
    for (final s in slices) {
      final sweep = (s.value / total) * math.pi * 2;
      stroke.color = s.color;
      canvas.drawArc(rect.deflate(10), start, sweep, false, stroke);
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(covariant _DonutPainter old) => old.slices != slices || old.total != total;
}

class SavvyMascotBadge extends StatelessWidget {
  final int level;
  final double size;
  final bool aiMode;
  const SavvyMascotBadge({super.key, required this.level, this.size = 54, this.aiMode = false});

  @override
  Widget build(BuildContext context) {
    final color = level >= 5
        ? GlassTokens.warn
        : level >= 3
            ? GlassTokens.cyan
            : GlassTokens.emerald;
    return Container(
      width: size,
      height: size,
      padding: EdgeInsets.all(size * 0.08),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: const Color(0xFF0A1B18),
        border: Border.all(color: color, width: 2),
        boxShadow: [
          BoxShadow(color: color.withValues(alpha: 0.28), blurRadius: 12),
        ],
      ),
      child: ClipOval(
        child: MokuMascotImage(level: level, aiMode: aiMode, size: size * 0.84),
      ),
    );
  }
}
