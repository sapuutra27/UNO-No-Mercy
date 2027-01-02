import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import 'uno_card.dart';

class Stage {
  static const double width = 1672;
  static const double height = 941;

  final double k;
  final Offset origin;

  const Stage(this.k, this.origin);

  factory Stage.fit(double w, double h) {
    final k = max(0.01, min(w / width, h / height));
    return Stage(k, Offset((w - width * k) / 2, (h - height * k) / 2));
  }

  double get edge => max(0.0, origin.dx);

  Offset at(double x, double y) => origin + Offset(x * k, y * k);
}

const Color _ink = Color(0xFF0C0404);

void _text(
  Canvas canvas,
  String value,
  Offset at,
  double size,
  Color color, {
  double stroke = 0,
  bool left = false,
  String font = 'Nove',
}) {
  TextPainter build(Paint? paint) => TextPainter(
        textDirection: TextDirection.ltr,
        maxLines: 1,
        ellipsis: '…',
        text: TextSpan(
          text: value,
          style: TextStyle(
            fontFamily: font,
            fontSize: size,
            color: paint == null ? color : null,
            foreground: paint,
          ),
        ),
      )..layout(maxWidth: 200);

  void draw(TextPainter p) {
    p.paint(canvas, at - Offset(left ? 0 : p.width / 2, p.height / 2));
    p.dispose();
  }

  if (stroke > 0) {
    draw(build(Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeJoin = StrokeJoin.round
      ..color = _ink));
  }
  draw(build(null));
}

void _poly(Canvas canvas, List<Offset> points, Paint fill, double line) {
  final path = Path()..addPolygon(points, true);
  if (line > 0) {
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = line
        ..strokeJoin = StrokeJoin.round
        ..color = _ink,
    );
  }
  canvas.drawPath(path, fill);
}

class StageBackground extends CustomPainter {
  final EdgeInsets padding;

  const StageBackground(this.padding);

  @override
  void paint(Canvas canvas, Size size) {
    final stage = Stage.fit(
      size.width - padding.horizontal,
      size.height - padding.vertical,
    );
    final c = stage.at(836, 450) + Offset(padding.left, padding.top);
    final k = stage.k;
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = ui.Gradient.radial(
          c,
          950 * k,
          const [Color(0xFFDE0A14), Color(0xFF5A0004)],
          const [0.05, 1],
        ),
    );
    final ray = Paint()..color = const Color(0x802D0000);
    for (var i = 0; i < 60; i++) {
      final a = i * 2 * pi / 60;
      final r = (360 + (i * 137 % 260)) * k;
      _poly(
        canvas,
        [
          c + Offset(r * cos(a), r * 0.8 * sin(a)),
          c + Offset(cos(a - 0.012), sin(a - 0.012)) * (2000 * k),
          c + Offset(cos(a + 0.012), sin(a + 0.012)) * (2000 * k),
        ],
        ray,
        0,
      );
    }
  }

  @override
  bool shouldRepaint(covariant StageBackground old) => old.padding != padding;
}

class StageArrows extends StatefulWidget {
  final Stage stage;
  final bool clockwise;

  const StageArrows({super.key, required this.stage, required this.clockwise});

  @override
  State<StageArrows> createState() => _StageArrowsState();
}

class _StageArrowsState extends State<StageArrows>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 4200),
  )..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: RepaintBoundary(
        child: CustomPaint(
          painter: _ArrowPainter(widget.stage, widget.clockwise, _c),
        ),
      ),
    );
  }
}

class _ArrowPainter extends CustomPainter {
  final Stage stage;
  final bool clockwise;
  final Animation<double> turn;

  _ArrowPainter(this.stage, this.clockwise, this.turn) : super(repaint: turn);

  @override
  void paint(Canvas canvas, Size size) {
    const rx = 290.0;
    const ry = 185.0;
    final c = stage.at(846, 440);
    canvas.save();
    canvas.translate(c.dx, c.dy);
    canvas.scale(clockwise ? stage.k : -stage.k, stage.k);
    final phase = turn.value * 360;
    for (final arc in const [(-120.0, 0.0), (60.0, 198.0)]) {
      final a0 = arc.$1 + phase;
      final a1 = arc.$2 + phase;
      Offset p(double a, double f) => Offset(
            (rx + f) * cos(a * pi / 180),
            (ry + f) * sin(a * pi / 180),
          );
      final outer = <Offset>[];
      final inner = <Offset>[];
      for (var j = 0; j <= 40; j++) {
        final u = j / 40;
        final a = a0 + (a1 - a0) * u;
        outer.add(p(a, 1 + 8 * u));
        inner.add(p(a, -1 - 8 * u));
      }
      final shape = [
        ...outer,
        p(a1, 32),
        p(a1 + 14, 0),
        p(a1, -32),
        ...inner.reversed,
      ];
      canvas.save();
      canvas.translate(6, 40);
      _poly(canvas, shape, Paint()..color = const Color(0x99200404), 0);
      canvas.restore();
      _poly(
        canvas,
        shape,
        Paint()
          ..shader = ui.Gradient.linear(
            const Offset(0, -ry),
            const Offset(0, ry),
            const [Color(0xFFFFD480), Color(0xFFF38250)],
          ),
        7,
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _ArrowPainter old) =>
      old.clockwise != clockwise ||
      old.stage.k != stage.k ||
      old.stage.origin != stage.origin;
}

class StageProfile extends StatelessWidget {
  final String name;
  final Widget face;
  final int? count;
  final bool active;
  final bool heavy;
  final double unit;

  const StageProfile({
    super.key,
    required this.name,
    required this.face,
    required this.count,
    required this.active,
    required this.unit,
    this.heavy = false,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 240 * unit,
      height: 210 * unit,
      child: Stack(
        children: [
          Positioned.fill(
            child: CustomPaint(painter: _ProfileBack(name, active, unit)),
          ),
          Positioned(
            left: 38 * unit,
            top: 74 * unit,
            width: 114 * unit,
            height: 108 * unit,
            child: face,
          ),
          Positioned.fill(
            child: CustomPaint(painter: _ProfileFront(count, heavy, unit)),
          ),
        ],
      ),
    );
  }
}

class _ProfileBack extends CustomPainter {
  final String name;
  final bool active;
  final double unit;

  const _ProfileBack(this.name, this.active, this.unit);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(unit);
    final bar = RRect.fromRectAndRadius(
      const Rect.fromLTWH(5, 0, 228, 40),
      const Radius.circular(9),
    );
    const from = Offset(5, 0);
    const to = Offset(233, 0);
    canvas.drawRRect(
      bar,
      Paint()
        ..shader = ui.Gradient.linear(
          from,
          to,
          active
              ? const [Color(0xFFFFAA46), Color(0xFFFF8C28), Color(0x00FF821E)]
              : const [Color(0xFF24AACD), Color(0xFF11789C), Color(0x000A6491)],
          const [0, 0.55, 1],
        ),
    );
    canvas.drawRRect(
      bar,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..shader = ui.Gradient.linear(
          from,
          to,
          [
            active ? const Color(0xFFFFDEA0) : const Color(0xFF96EBF5),
            const Color(0x00FFFFFF),
          ],
        ),
    );
    _text(canvas, name, const Offset(17, 21), 25, Colors.white,
        left: true, font: 'Roboto');
    const frame = Rect.fromLTWH(22, 62, 146, 132);
    if (active) {
      canvas.drawRect(
        frame,
        Paint()
          ..color = const Color(0xFFFFBE28)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 16),
      );
    }
    canvas.drawRect(frame, Paint()..color = const Color(0xFFECECEC));
    canvas.drawRect(
      frame,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..color = _ink,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _ProfileBack old) =>
      old.name != name || old.active != active || old.unit != unit;
}

class _ProfileFront extends CustomPainter {
  final int? count;
  final bool heavy;
  final double unit;

  const _ProfileFront(this.count, this.heavy, this.unit);

  static Offset _map(double x, double y) =>
      Offset(22 + (x - 122) * 0.507, 62 + (y - 163) * 0.507);

  static List<Offset> _maps(List<List<double>> points) =>
      [for (final p in points) _map(p[0], p[1])];

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(unit);
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..color = _ink;
    canvas.drawRect(const Rect.fromLTWH(38, 74, 114, 108), line);
    final yellow = Paint()..color = const Color(0xFFFFCC32);
    final red = Paint()..color = const Color(0xFFD62828);
    final blue = Paint()..color = const Color(0xFF2468B0);
    _poly(
      canvas,
      _maps(const [
        [64, 283], [122, 242], [178, 300], [152, 310],
        [198, 380], [112, 346], [136, 322],
      ]),
      yellow,
      5,
    );
    _poly(
      canvas,
      _maps(const [
        [388, 214], [438, 183], [468, 214], [432, 232],
        [452, 245], [374, 286], [400, 248], [382, 238],
      ]),
      yellow,
      5,
    );
    for (final z in const [
      [
        [299.0, 116.0], [315.0, 117.0], [304.0, 186.0],
      ],
      [
        [333.0, 118.0], [350.0, 124.0], [317.0, 188.0],
      ],
      [
        [356.0, 147.0], [368.0, 159.0], [329.0, 194.0],
      ],
    ]) {
      _poly(canvas, _maps(z), red, 4);
    }
    const bubble = Rect.fromLTWH(1, 45, 64, 36);
    canvas.drawOval(
      bubble,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5
        ..color = _ink,
    );
    canvas.drawOval(bubble, blue);
    _poly(canvas, _maps(const [[160, 205], [202, 232], [190, 196]]), blue, 0);
    canvas.save();
    canvas.translate(26, 56);
    canvas.rotate(-13 * pi / 180);
    _text(canvas, 'BAM!', Offset.zero, 35, const Color(0xFFFFB624), stroke: 5);
    canvas.restore();
    final star = <Offset>[
      for (var i = 0; i < 22; i++)
        Offset(125, 192) +
            Offset(cos(i * pi / 11), sin(i * pi / 11)) * (i.isOdd ? 27.0 : 36.0),
    ];
    _poly(canvas, star, Paint()..color = const Color(0xFF1E8C32), 5);
    _text(canvas, '!', const Offset(125, 192), 46, Colors.white, stroke: 5);
    if (count != null) {
      for (final q in const [6.0, 0.0]) {
        final card = RRect.fromRectAndRadius(
          Rect.fromLTWH(180 - q, 146 - q, 40, 56),
          const Radius.circular(7),
        );
        canvas.drawRRect(
          card,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 5
            ..color = _ink,
        );
        canvas.drawRRect(card, Paint()..color = Colors.white);
      }
      _text(canvas, '$count', const Offset(200, 176), 38,
          heavy ? const Color(0xFFD62828) : const Color(0xFF100606));
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _ProfileFront old) =>
      old.count != count || old.heavy != heavy || old.unit != unit;
}

class StageDeck extends StatelessWidget {
  final double k;

  const StageDeck({super.key, required this.k});

  @override
  Widget build(BuildContext context) {
    final w = 84 * k;
    return SizedBox(
      width: w,
      height: w * cardAspect,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(child: CustomPaint(painter: _DeckPainter(k))),
          Positioned.fill(
            child: Transform.translate(
              offset: Offset(0, -16 * k),
              child: Transform.scale(
                scaleX: 1,
                scaleY: 0.66,
                child: Transform.rotate(
                  angle: -58 * pi / 180,
                  child: UnoCardView(faceDown: true, width: w),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DeckPainter extends CustomPainter {
  final double k;

  const _DeckPainter(this.k);

  @override
  void paint(Canvas canvas, Size size) {
    const rect = Rect.fromLTWH(-42, -64, 84, 128);
    for (var i = 0; i < 8; i++) {
      canvas.save();
      canvas.translate(size.width / 2, size.height / 2 + (16 - i * 4) * k);
      canvas.scale(k, k * 0.66);
      canvas.rotate(-58 * pi / 180);
      canvas.drawRect(rect, Paint()..color = const Color(0xFFEEEEEE));
      canvas.drawRect(
        rect,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = const Color(0xFF777777),
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _DeckPainter old) => old.k != k;
}
