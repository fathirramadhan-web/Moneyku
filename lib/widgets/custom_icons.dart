import 'package:material_ui/material_ui.dart';

/// Custom vector icon rendered via [CustomPainter] without relying on system Unicode emojis.
class MoneykuCustomIcon extends StatelessWidget {
  final String iconKey;
  final double size;
  final Color color;

  const MoneykuCustomIcon({
    super.key,
    required this.iconKey,
    this.size = 24,
    this.color = const Color(0xFF10B981),
  });

  static String normalizeKey(String raw) {
    final k = raw.trim().toLowerCase();
    switch (k) {
      case 'holiday':
      case 'vacation':
        return 'holiday';
      case 'emergency':
      case 'shield':
        return 'emergency';
      case 'home':
      case 'house':
        return 'home';
      case 'gadget':
      case 'laptop':
      case 'freelance':
        return 'gadget';
      case 'vehicle':
      case 'car':
      case 'transport':
        return 'vehicle';
      case 'wedding':
      case 'ring':
        return 'wedding';
      case 'bank':
        return 'bank';
      case 'ewallet':
      case 'phone':
        return 'ewallet';
      case 'cash':
        return 'cash';
      case 'credit_card':
      case 'card':
        return 'credit_card';
      case 'food':
        return 'food';
      case 'coffee':
        return 'coffee';
      case 'bills':
      case 'bolt':
        return 'bills';
      case 'shopping':
      case 'bag':
        return 'shopping';
      case 'entertainment':
      case 'movie':
        return 'entertainment';
      case 'savings':
      case 'piggy':
        return 'savings';
      case 'salary':
      case 'briefcase':
        return 'salary';
      case 'tag':
        return 'tag';
      case 'person':
      case 'user':
      case 'avatar':
        return 'person';
      case 'target':
      default:
        return k.isEmpty ? 'target' : k;
    }
  }

  @override
  Widget build(BuildContext context) {
    final key = normalizeKey(iconKey);
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _MoneykuIconPainter(iconKey: key, color: color),
      ),
    );
  }
}

class _MoneykuIconPainter extends CustomPainter {
  final String iconKey;
  final Color color;

  const _MoneykuIconPainter({required this.iconKey, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 24.0;
    canvas.save();
    canvas.scale(s, size.height / 24.0);

    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final fillSoft = Paint()
      ..color = color.withValues(alpha: 0.18)
      ..style = PaintingStyle.fill;

    final fillSolid = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    switch (iconKey) {
      case 'holiday':
        // Palm umbrella canopy + sun + wave arc
        canvas.drawCircle(const Offset(18, 6), 2.5, fillSoft);
        canvas.drawCircle(const Offset(18, 6), 2.5, stroke);
        final trunk = Path()
          ..moveTo(9.5, 19)
          ..quadraticBezierTo(11, 13, 10, 8.5);
        canvas.drawPath(trunk, stroke);
        final leaf = Path()
          ..moveTo(4, 10)
          ..quadraticBezierTo(10, 5, 15.5, 9.5)
          ..moveTo(6, 7.5)
          ..quadraticBezierTo(10, 7, 13.5, 12);
        canvas.drawPath(leaf, stroke);
        final wave = Path()
          ..moveTo(4, 20)
          ..quadraticBezierTo(8, 18.2, 12, 20)
          ..quadraticBezierTo(16, 21.8, 20, 20);
        canvas.drawPath(wave, stroke);
        break;

      case 'emergency':
        // Lifebuoy double ring with cardinal stripes
        canvas.drawCircle(const Offset(12, 12), 9, fillSoft);
        canvas.drawCircle(const Offset(12, 12), 9, stroke);
        canvas.drawCircle(const Offset(12, 12), 4.2, stroke);
        canvas.drawLine(const Offset(12, 3), const Offset(12, 7.8), stroke);
        canvas.drawLine(const Offset(12, 16.2), const Offset(12, 21), stroke);
        canvas.drawLine(const Offset(3, 12), const Offset(7.8, 12), stroke);
        canvas.drawLine(const Offset(16.2, 12), const Offset(21, 12), stroke);
        break;

      case 'home':
        final roof = Path()
          ..moveTo(3.5, 11)
          ..lineTo(12, 4)
          ..lineTo(20.5, 11);
        final body = RRect.fromRectAndRadius(const Rect.fromLTWH(5.5, 10.5, 13, 9.5), const Radius.circular(2));
        canvas.drawRRect(body, fillSoft);
        canvas.drawRRect(body, stroke);
        canvas.drawPath(roof, stroke);
        canvas.drawRRect(
          RRect.fromRectAndRadius(const Rect.fromLTWH(10, 14, 4, 6), const Radius.circular(1.2)),
          stroke,
        );
        break;

      case 'gadget':
        final screen = RRect.fromRectAndRadius(const Rect.fromLTWH(4, 5, 16, 11), const Radius.circular(2));
        canvas.drawRRect(screen, fillSoft);
        canvas.drawRRect(screen, stroke);
        canvas.drawLine(const Offset(2.5, 18.5), const Offset(21.5, 18.5), stroke);
        canvas.drawLine(const Offset(9, 16), const Offset(15, 16), stroke);
        break;

      case 'vehicle':
        final car = Path()
          ..moveTo(4, 14)
          ..lineTo(6.2, 8.5)
          ..quadraticBezierTo(6.8, 7.5, 8.2, 7.5)
          ..lineTo(15.8, 7.5)
          ..quadraticBezierTo(17.2, 7.5, 17.8, 8.5)
          ..lineTo(20, 14)
          ..lineTo(20, 17.5)
          ..lineTo(4, 17.5)
          ..close();
        canvas.drawPath(car, fillSoft);
        canvas.drawPath(car, stroke);
        canvas.drawCircle(const Offset(7.5, 17.5), 2, fillSolid);
        canvas.drawCircle(const Offset(16.5, 17.5), 2, fillSolid);
        break;

      case 'wedding':
        canvas.drawCircle(const Offset(12, 14.5), 6, fillSoft);
        canvas.drawCircle(const Offset(12, 14.5), 6, stroke);
        final gem = Path()
          ..moveTo(9, 7.5)
          ..lineTo(12, 4)
          ..lineTo(15, 7.5)
          ..lineTo(12, 9.2)
          ..close();
        canvas.drawPath(gem, fillSolid);
        break;

      case 'bank':
        final ped = Path()
          ..moveTo(3, 8.5)
          ..lineTo(12, 3.8)
          ..lineTo(21, 8.5)
          ..close();
        canvas.drawPath(ped, fillSoft);
        canvas.drawPath(ped, stroke);
        canvas.drawLine(const Offset(6.5, 9), const Offset(6.5, 18), stroke);
        canvas.drawLine(const Offset(12, 9), const Offset(12, 18), stroke);
        canvas.drawLine(const Offset(17.5, 9), const Offset(17.5, 18), stroke);
        canvas.drawLine(const Offset(3.5, 19.5), const Offset(20.5, 19.5), stroke);
        break;

      case 'ewallet':
        final phone = RRect.fromRectAndRadius(const Rect.fromLTWH(6.5, 3, 11, 18), const Radius.circular(2.6));
        canvas.drawRRect(phone, fillSoft);
        canvas.drawRRect(phone, stroke);
        canvas.drawLine(const Offset(10.5, 6), const Offset(13.5, 6), stroke);
        canvas.drawCircle(const Offset(12, 17.5), 1, fillSolid);
        break;

      case 'cash':
        final note = RRect.fromRectAndRadius(const Rect.fromLTWH(3, 6.5, 18, 11), const Radius.circular(2.2));
        canvas.drawRRect(note, fillSoft);
        canvas.drawRRect(note, stroke);
        canvas.drawCircle(const Offset(12, 12), 2.8, stroke);
        break;

      case 'credit_card':
        final card = RRect.fromRectAndRadius(const Rect.fromLTWH(3, 5.5, 18, 13), const Radius.circular(2.5));
        canvas.drawRRect(card, fillSoft);
        canvas.drawRRect(card, stroke);
        canvas.drawLine(const Offset(3.5, 10), const Offset(20.5, 10), stroke);
        canvas.drawLine(const Offset(6.5, 14.5), const Offset(11, 14.5), stroke);
        break;

      case 'food':
        final bowl = Path()
          ..moveTo(4, 12)
          ..lineTo(20, 12)
          ..quadraticBezierTo(19.5, 19.5, 12, 19.5)
          ..quadraticBezierTo(4.5, 19.5, 4, 12)
          ..close();
        canvas.drawPath(bowl, fillSoft);
        canvas.drawPath(bowl, stroke);
        canvas.drawLine(const Offset(9, 5.5), const Offset(9, 9), stroke);
        canvas.drawLine(const Offset(12, 4.5), const Offset(12, 9), stroke);
        canvas.drawLine(const Offset(15, 5.5), const Offset(15, 9), stroke);
        break;

      case 'coffee':
        final cup = RRect.fromRectAndRadius(const Rect.fromLTWH(4.5, 8, 11, 10), const Radius.circular(2.5));
        canvas.drawRRect(cup, fillSoft);
        canvas.drawRRect(cup, stroke);
        final handle = Path()
          ..moveTo(15.5, 10)
          ..quadraticBezierTo(19.5, 10, 19.5, 12.8)
          ..quadraticBezierTo(19.5, 15.5, 15.5, 15.5);
        canvas.drawPath(handle, stroke);
        canvas.drawLine(const Offset(4, 20), const Offset(16, 20), stroke);
        break;

      case 'bills':
        final bolt = Path()
          ..moveTo(13, 3)
          ..lineTo(6, 13)
          ..lineTo(11.5, 13)
          ..lineTo(10.5, 21)
          ..lineTo(18, 10.5)
          ..lineTo(12.5, 10.5)
          ..close();
        canvas.drawPath(bolt, fillSoft);
        canvas.drawPath(bolt, stroke);
        break;

      case 'shopping':
        final bag = RRect.fromRectAndRadius(const Rect.fromLTWH(5, 8, 14, 12), const Radius.circular(2.5));
        canvas.drawRRect(bag, fillSoft);
        canvas.drawRRect(bag, stroke);
        final handle = Path()
          ..moveTo(8.5, 8)
          ..quadraticBezierTo(12, 3, 15.5, 8);
        canvas.drawPath(handle, stroke);
        break;

      case 'entertainment':
        final rect = RRect.fromRectAndRadius(const Rect.fromLTWH(4, 6, 16, 12), const Radius.circular(2.5));
        canvas.drawRRect(rect, fillSoft);
        canvas.drawRRect(rect, stroke);
        final play = Path()
          ..moveTo(10, 9.2)
          ..lineTo(15.5, 12)
          ..lineTo(10, 14.8)
          ..close();
        canvas.drawPath(play, fillSolid);
        break;

      case 'savings':
        canvas.drawCircle(const Offset(12, 13.5), 7, fillSoft);
        canvas.drawCircle(const Offset(12, 13.5), 7, stroke);
        canvas.drawCircle(const Offset(12, 5.2), 2.2, stroke);
        canvas.drawLine(const Offset(10, 10.5), const Offset(14, 10.5), stroke);
        break;

      case 'salary':
        final caseBox = RRect.fromRectAndRadius(const Rect.fromLTWH(3.5, 7.5, 17, 12), const Radius.circular(2.4));
        canvas.drawRRect(caseBox, fillSoft);
        canvas.drawRRect(caseBox, stroke);
        final topHandle = Path()
          ..moveTo(9, 7.5)
          ..lineTo(9, 5)
          ..lineTo(15, 5)
          ..lineTo(15, 7.5);
        canvas.drawPath(topHandle, stroke);
        canvas.drawLine(const Offset(3.5, 12.5), const Offset(20.5, 12.5), stroke);
        break;

      case 'tag':
        final tag = Path()
          ..moveTo(4, 11.5)
          ..lineTo(4, 4.5)
          ..lineTo(11, 4.5)
          ..lineTo(19.5, 13)
          ..lineTo(12.5, 20)
          ..close();
        canvas.drawPath(tag, fillSoft);
        canvas.drawPath(tag, stroke);
        canvas.drawCircle(const Offset(8, 8.5), 1.3, fillSolid);
        break;

      case 'person':
        canvas.drawCircle(const Offset(12, 8.5), 4, fillSoft);
        canvas.drawCircle(const Offset(12, 8.5), 4, stroke);
        final body = Path()
          ..moveTo(5, 19.5)
          ..quadraticBezierTo(5.5, 14.5, 12, 14.5)
          ..quadraticBezierTo(18.5, 14.5, 19, 19.5);
        canvas.drawPath(body, fillSoft);
        canvas.drawPath(body, stroke);
        break;

      case 'target':
      default:
        canvas.drawCircle(const Offset(12, 12), 8.5, fillSoft);
        canvas.drawCircle(const Offset(12, 12), 8.5, stroke);
        canvas.drawCircle(const Offset(12, 12), 4.6, stroke);
        canvas.drawCircle(const Offset(12, 12), 1.7, fillSolid);
        break;
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _MoneykuIconPainter old) =>
      old.iconKey != iconKey || old.color != color;
}
