import 'dart:math';
import 'dart:ui';

class SeatSlot {
  final Offset center;
  final double angle;
  final double length;
  final double cardWidth;
  final Offset chip;
  final double chipWidth;

  const SeatSlot({
    required this.center,
    required this.angle,
    required this.length,
    required this.cardWidth,
    required this.chip,
    required this.chipWidth,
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
  static const double chipH = 44;
  static const double gap = 6;
  static const double pad = 8;
  static const double maxFan = 230;

  static double visible(double cardW) => cardW * 0.75;

  static double topZone(double cardW) => visible(cardW) + gap + chipH + 12;

  static List<SeatSlot> compute(
    double w,
    double h,
    int n,
    double cardW,
    double sideChipW,
  ) {
    if (n <= 0) return const [];
    final vis = visible(cardW);
    final hasTop = n.isOdd;
    final sides = n - (hasTop ? 1 : 0);
    final left = sides ~/ 2;
    final right = sides - left;

    final topLen = min(maxFan, max(cardW * 2, w - 2 * (sideChipW + 16)));
    final out = <SeatSlot>[];

    List<SeatSlot> side(int count, bool isLeft) {
      final res = <SeatSlot>[];
      if (count <= 0) return res;
      final top = pad;
      final bottom = h - pad;
      final zoneH = (bottom - top) / count;
      for (var j = 0; j < count; j++) {
        final len = min(maxFan, max(cardW * 1.6, zoneH - chipH - gap - pad));
        final groupH = chipH + gap + len;
        final zoneTop = top + j * zoneH;
        final gTop = zoneTop + (zoneH - groupH) / 2;
        final chipY = gTop + chipH / 2;
        final fanY = gTop + chipH + gap + len / 2;
        final x = isLeft ? 0.0 : w;
        final cx = isLeft ? sideChipW / 2 + 4 : w - sideChipW / 2 - 4;
        res.add(SeatSlot(
          center: Offset(x, fanY),
          angle: isLeft ? -pi / 2 : pi / 2,
          length: len,
          cardWidth: cardW,
          chip: Offset(cx, chipY),
          chipWidth: sideChipW,
        ));
      }
      return res;
    }

    final leftSlots = side(left, true);
    final rightSlots = side(right, false);
    out.addAll(leftSlots.reversed);
    if (hasTop) {
      out.add(SeatSlot(
        center: Offset(w / 2, 0),
        angle: 0,
        length: topLen,
        cardWidth: cardW,
        chip: Offset(w / 2, vis + gap + chipH / 2),
        chipWidth: 100,
      ));
    }
    out.addAll(rightSlots);
    return out;
  }
}
