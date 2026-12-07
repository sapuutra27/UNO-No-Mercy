import 'dart:math';
import 'dart:ui';

class SeatSlot {
  final Offset center;
  final double angle;
  final double length;
  final double cardWidth;
  final Offset chip;

  const SeatSlot({
    required this.center,
    required this.angle,
    required this.length,
    required this.cardWidth,
    required this.chip,
  });

  bool get topFirst => sin(angle) > 0.5;

  double stride(int count) {
    if (count <= 1) return 0;
    return max(0.0, min(cardWidth * 0.4, (length - cardWidth) / (count - 1)));
  }

  Offset cardCenter(int index, int count) {
    final o = (index - (count - 1) / 2) * stride(count);
    return Offset(center.dx + cos(angle) * o, center.dy + sin(angle) * o);
  }
}

class SeatLayout {
  static const double chipW = 100;
  static const double chipH = 44;
  static const double cardMax = 36;
  static const double gap = 4;

  static List<double> _phis(int n) {
    if (n == 1) return const [0];
    if (n == 2) return const [-60, 60];
    return [for (var i = 0; i < n; i++) -90.0 + 180.0 * i / (n - 1)];
  }

  static Rect fanRect(SeatSlot s) {
    final ux = cos(s.angle).abs();
    final uy = sin(s.angle).abs();
    final ch = s.cardWidth * 1.5;
    final hw = ux * s.length / 2 + uy * ch / 2;
    final hh = uy * s.length / 2 + ux * ch / 2;
    return Rect.fromCenter(center: s.center, width: hw * 2, height: hh * 2);
  }

  static Rect chipRect(SeatSlot s) =>
      Rect.fromCenter(center: s.chip, width: chipW, height: chipH);

  static bool _clear(List<SeatSlot> slots, Rect block) {
    final fans = [for (final s in slots) fanRect(s).inflate(gap / 2)];
    final chips = [for (final s in slots) chipRect(s).inflate(gap / 2)];
    final obs = block.inflate(gap / 2);
    for (var i = 0; i < slots.length; i++) {
      if (fans[i].overlaps(obs) || chips[i].overlaps(obs)) return false;
      for (var j = i + 1; j < slots.length; j++) {
        if (fans[i].overlaps(fans[j]) ||
            fans[i].overlaps(chips[j]) ||
            chips[i].overlaps(fans[j]) ||
            chips[i].overlaps(chips[j])) {
          return false;
        }
      }
    }
    return true;
  }

  static List<SeatSlot> compute(double w, double h, int n, Rect block) {
    if (n <= 0) return const [];
    final phis = _phis(n);
    final cyE = h * 0.38;
    final ty = chipH + 14 + cardMax * 0.75;
    final ey = max(40.0, cyE - ty);
    final ex = max(40.0, w / 2 - 42);
    final pos = <Offset>[];
    final rot = <double>[];
    final base = <double>[];
    final ends = <bool>[];
    for (final p in phis) {
      final a = p * pi / 180;
      final x = w / 2 + sin(a) * ex;
      final y = cyE - cos(a) * ey;
      pos.add(Offset(x, y));
      rot.add(atan2(w / 2 - x, -(cyE - y)));
      final end = p.abs() > 80;
      ends.add(end);
      base.add(end
          ? h * 0.34
          : (p.abs() < 20 ? w * 0.46 : (n <= 2 ? w * 0.42 : w * 0.30)));
    }

    List<SeatSlot> build(double k) {
      final lens = [for (final b in base) b * k];
      final cw = (lens.reduce(min) * 0.45).clamp(22.0, cardMax).toDouble();
      final ch = cw * 1.5;
      final out = <SeatSlot>[];
      for (var i = 0; i < n; i++) {
        final len = max(lens[i], cw * 2);
        final r = rot[i];
        final p = pos[i];
        final ux = cos(r).abs();
        final uy = sin(r).abs();
        late final Offset chip;
        if (ends[i]) {
          final hh = uy * len / 2 + ux * ch / 2;
          chip = Offset(
            p.dx.clamp(chipW / 2 + 2, w - chipW / 2 - 2).toDouble(),
            max(chipH / 2 + 2, p.dy - hh - gap - chipH / 2),
          );
        } else {
          final ox = -sin(r);
          final oy = cos(r);
          final d =
              ch / 2 + ox.abs() * chipW / 2 + oy.abs() * chipH / 2 + gap;
          chip = Offset(
            (p.dx + ox * d).clamp(chipW / 2 + 2, w - chipW / 2 - 2).toDouble(),
            max(chipH / 2 + 2, p.dy + oy * d),
          );
        }
        out.add(SeatSlot(
          center: p,
          angle: r,
          length: len,
          cardWidth: cw,
          chip: chip,
        ));
      }
      return out;
    }

    var slots = build(1.0);
    for (var step = 1; step <= 16; step++) {
      if (_clear(slots, block)) break;
      slots = build(1.0 - step * 0.045);
    }
    return slots;
  }
}
