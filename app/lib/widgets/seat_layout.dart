import 'dart:math';
import 'dart:ui';

class SeatSlot {
  final Offset edge;
  final double angle;
  final double length;
  final double cardWidth;

  const SeatSlot({
    required this.edge,
    required this.angle,
    required this.length,
    required this.cardWidth,
  });

  double get cardHeight => cardWidth * 1.5;

  double get rowOffset => cardHeight * 0.42;

  Offset get inward => Offset(-sin(angle), cos(angle));

  Offset get border => edge - inward * SeatLayout.pad;

  Offset get center => border;

  double get cardAngle => angle > 0 ? angle - pi : angle + pi;

  bool get topFirst => sin(angle) > 0.5;

  int rows(int count) => count > 7 ? 2 : 1;

  int perRow(int count) => max(1, (count / rows(count)).ceil());

  double stride(int count) {
    final per = perRow(count);
    if (per <= 1) return 0;
    return max(0.0, min(cardWidth * 0.34, (length - cardWidth) / (per - 1)));
  }

  double depth(int count) => cardHeight / 2 + (rows(count) - 1) * rowOffset;

  Offset cardCenter(int index, int count) {
    if (count <= 0) return center;
    final per = perRow(count);
    final i = index.clamp(0, count - 1).toInt();
    final row = i ~/ per;
    final k = i % per;
    final rc = min(per, count - row * per);
    final o = (k - (rc - 1) / 2) * stride(count);
    final dir = Offset(cos(angle), sin(angle));
    return center + dir * o + inward * (row * rowOffset);
  }

  Offset chipAt(int count) =>
      border +
      inward *
          max(angle == 0 ? SeatLayout.chipTop : SeatLayout.chipSide,
              depth(max(1, count)) * 0.75);
}

class SeatLayout {
  static const double pad = 4;
  static const double maxFan = 230;

  static const double chipSide = 34;
  static const double chipTop = 30;

  static double sideDepth(double cardW) {
    final ch = cardW * 1.5;
    return max(chipSide * 2, ch * 0.5 + ch * 0.42);
  }

  static double topZone(double cardW) => sideDepth(cardW) + 8;

  static List<SeatSlot> compute(
    double w,
    double h,
    int n,
    double cardW,
  ) {
    if (n <= 0) return const [];
    final hasTop = n.isOdd;
    final sides = n - (hasTop ? 1 : 0);
    final left = sides ~/ 2;
    final right = sides - left;

    final topLen =
        min(maxFan, max(cardW * 2, w - 2 * (sideDepth(cardW) + 16)));
    final out = <SeatSlot>[];

    List<SeatSlot> side(int count, bool isLeft) {
      final res = <SeatSlot>[];
      if (count <= 0) return res;
      final top = pad;
      final bottom = h - pad;
      final zoneH = (bottom - top) / count;
      for (var j = 0; j < count; j++) {
        final len = min(maxFan, max(cardW * 1.6, zoneH - 8));
        final fanY = top + j * zoneH + zoneH / 2;
        res.add(SeatSlot(
          edge: Offset(isLeft ? pad : w - pad, fanY),
          angle: isLeft ? -pi / 2 : pi / 2,
          length: len,
          cardWidth: cardW,
        ));
      }
      return res;
    }

    final leftSlots = side(left, true);
    final rightSlots = side(right, false);
    out.addAll(leftSlots.reversed);
    if (hasTop) {
      out.add(SeatSlot(
        edge: Offset(w / 2, pad),
        angle: 0,
        length: topLen,
        cardWidth: cardW,
      ));
    }
    out.addAll(rightSlots);
    return out;
  }
}
