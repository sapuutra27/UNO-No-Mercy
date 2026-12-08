import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../bot_names.dart';

const List<Color> _skins = [
  Color(0xFFF5D0B0),
  Color(0xFFE8B98A),
  Color(0xFFC98E5F),
  Color(0xFF9B643C),
  Color(0xFF6E4327),
];

const List<Color> _hairs = [
  Color(0xFF1B1B1B),
  Color(0xFF3B2416),
  Color(0xFF6B4226),
  Color(0xFFB5651D),
  Color(0xFFD9B44A),
  Color(0xFF8A8A90),
  Color(0xFFA33A2A),
];

const List<Color> _backs = [
  Color(0xFF2E5E8C),
  Color(0xFF3C7A5A),
  Color(0xFF8C4A5E),
  Color(0xFF7A5BA8),
  Color(0xFFB07A2E),
  Color(0xFF3F7F86),
];

const List<Color> _shirts = [
  Color(0xFFE53935),
  Color(0xFFFDD835),
  Color(0xFF43A047),
  Color(0xFF1E88E5),
  Color(0xFFECEFF1),
  Color(0xFF263238),
];

int _hash(String s) {
  var h = 2166136261;
  for (final u in s.codeUnits) {
    h ^= u;
    h = (h * 16777619) & 0xFFFFFFFF;
  }
  return h;
}

class BotFace extends StatelessWidget {
  final String name;
  final double size;

  const BotFace({super.key, required this.name, this.size = 30});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: _FacePainter(name)),
    );
  }
}

class _FacePainter extends CustomPainter {
  final String name;

  const _FacePainter(this.name);

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide;
    if (s <= 0) return;
    final h = _hash(name);
    final girl = isGirlName(name);
    final skin = _skins[h % _skins.length];
    final hair = _hairs[(h >> 3) % _hairs.length];
    final back = _backs[(h >> 6) % _backs.length];
    final shirt = _shirts[(h >> 9) % _shirts.length];
    final style = (h >> 12) % 3;
    final glasses = (h >> 15) % 4 == 0;
    final shade = Color.lerp(skin, Colors.black, 0.14)!;
    final ink = const Color(0xFF1A1A1A);

    canvas.clipPath(Path()..addOval(Rect.fromLTWH(0, 0, s, s)));
    canvas.drawRect(Rect.fromLTWH(0, 0, s, s), Paint()..color = back);

    final fill = Paint()..style = PaintingStyle.fill;

    if (girl && style != 2) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTRB(0.24 * s, 0.18 * s, 0.76 * s, 0.84 * s),
          Radius.circular(0.2 * s),
        ),
        fill..color = hair,
      );
    }

    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(0.5 * s, 1.03 * s),
        width: 0.9 * s,
        height: 0.56 * s,
      ),
      fill..color = shirt,
    );

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTRB(0.43 * s, 0.58 * s, 0.57 * s, 0.78 * s),
        Radius.circular(0.04 * s),
      ),
      fill..color = shade,
    );

    canvas.drawCircle(Offset(0.29 * s, 0.46 * s), 0.045 * s, fill..color = skin);
    canvas.drawCircle(Offset(0.71 * s, 0.46 * s), 0.045 * s, fill..color = skin);

    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(0.5 * s, 0.43 * s),
        width: 0.42 * s,
        height: 0.5 * s,
      ),
      fill..color = skin,
    );

    fill.color = hair;
    if (!girl && style == 1) {
      for (var i = 0; i < 7; i++) {
        final a = math.pi + i * (math.pi / 6);
        final cx = 0.5 * s + 0.2 * s * math.cos(a);
        final cy = 0.36 * s + 0.2 * s * math.sin(a);
        canvas.drawCircle(Offset(cx, cy), 0.085 * s, fill);
      }
      canvas.drawCircle(Offset(0.5 * s, 0.2 * s), 0.1 * s, fill);
    } else {
      final cap = Path()
        ..moveTo(0.29 * s, 0.43 * s)
        ..cubicTo(0.26 * s, 0.1 * s, 0.74 * s, 0.1 * s, 0.71 * s, 0.43 * s)
        ..quadraticBezierTo(0.64 * s, 0.3 * s, 0.5 * s, 0.29 * s)
        ..quadraticBezierTo(0.36 * s, 0.3 * s, 0.29 * s, 0.43 * s)
        ..close();
      canvas.drawPath(cap, fill);
      if (girl && style == 2) {
        canvas.drawCircle(Offset(0.5 * s, 0.1 * s), 0.08 * s, fill);
      }
    }

    final eye = Paint()..color = ink;
    canvas.drawCircle(Offset(0.41 * s, 0.47 * s), 0.032 * s, eye);
    canvas.drawCircle(Offset(0.59 * s, 0.47 * s), 0.032 * s, eye);

    final brow = Paint()
      ..color = hair
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.022 * s
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
        Offset(0.36 * s, 0.41 * s), Offset(0.46 * s, 0.4 * s), brow);
    canvas.drawLine(
        Offset(0.54 * s, 0.4 * s), Offset(0.64 * s, 0.41 * s), brow);

    final cheek = Paint()..color = const Color(0x33E57373);
    canvas.drawCircle(Offset(0.36 * s, 0.55 * s), 0.04 * s, cheek);
    canvas.drawCircle(Offset(0.64 * s, 0.55 * s), 0.04 * s, cheek);

    final mouth = Paint()
      ..color = const Color(0xFF7B2D26)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.024 * s
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(
      Rect.fromCenter(
        center: Offset(0.5 * s, 0.56 * s),
        width: 0.16 * s,
        height: 0.1 * s,
      ),
      0.35,
      math.pi - 0.7,
      false,
      mouth,
    );

    if (glasses) {
      final g = Paint()
        ..color = ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.02 * s;
      canvas.drawCircle(Offset(0.41 * s, 0.47 * s), 0.06 * s, g);
      canvas.drawCircle(Offset(0.59 * s, 0.47 * s), 0.06 * s, g);
      canvas.drawLine(
          Offset(0.47 * s, 0.47 * s), Offset(0.53 * s, 0.47 * s), g);
    }
  }

  @override
  bool shouldRepaint(covariant _FacePainter old) => old.name != name;
}
