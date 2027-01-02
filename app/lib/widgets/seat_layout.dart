import 'dart:math';
import 'dart:ui';

import 'uno_card.dart';

class SeatSlot {
  final Offset center;
  final Offset chip;
  final double axis;
  final double length;
  final double cardWidth;

  const SeatSlot({
    required this.center,
    required this.chip,
    required this.axis,
    required this.length,
    required this.cardWidth,
  });

  static const double lean = 25 / 31;

  double get cardHeight => cardWidth * cardAspect;

  double get bow => cardWidth * 0.26;

  Offset get along => Offset(cos(axis), sin(axis));

  Offset get outward {
    final n = Offset(sin(axis), -cos(axis));
    return axis > 0 ? -n : n;
  }

  bool get frontFirst => axis < 0;

  double stride(int count) =>
      count <= 1 ? 0 : min(cardWidth * 0.5, length / (count - 1));

  double _span(int count) => stride(count) * max(0, count - 1);

  double _u(int index, int count) {
    final span = _span(count);
    if (span <= 0) return 0;
    return ((index * stride(count) - span / 2) / (span / 2))
        .clamp(-1.0, 1.0)
        .toDouble();
  }

  double _ratio(int count) => length <= 0 ? 0 : min(1.0, _span(count) / length);

  Offset cardCenter(int index, int count) {
    if (count <= 0) return center;
    final i = index.clamp(0, count - 1).toInt();
    final u = _u(i, count);
    final t = i * stride(count) - _span(count) / 2;
    return center +
        along * t +
        outward * (bow * (u * u - 0.5) * _ratio(count));
  }

  double cardAngle(int index, int count) {
    if (count <= 1) return axis * lean;
    final span = _span(count);
    if (span <= 0) return axis * lean;
    final u = _u(index.clamp(0, count - 1).toInt(), count);
    final slope = 2 * bow * u * _ratio(count) / (span / 2);
    final down = Offset(-sin(axis), cos(axis));
    final side = outward.dx * down.dx + outward.dy * down.dy;
    return axis * lean + atan(slope * side);
  }
}

class SeatLayout {
  static const double pad = 4;
  static const double maxFan = 230;
  static const double chipHalfW = 34;
  static const double chipHalfH = 28;
  static const double sideAxis = 31 * pi / 180;

  static double topZone(double cardW) => pad + cardW * cardAspect + cardW * 0.26 + 8;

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
    final ch = cardW * cardAspect;

    List<SeatSlot> side(int count, bool isLeft) {
      final res = <SeatSlot>[];
      if (count <= 0) return res;
      final zoneH = (h - pad * 2) / count;
      final len = min(
        cardW * 3,
        max(cardW * 1.2, (zoneH - ch) / sin(sideAxis)),
      );
      final halfX = (len * cos(sideAxis) + cardW) / 2;
      final halfY = (len * sin(sideAxis) + ch) / 2;
      final stacked = zoneH >= chipHalfH * 2 + halfY * 2;
      for (var j = 0; j < count; j++) {
        final zoneTop = pad + j * zoneH;
        final top = zoneTop + (zoneH - chipHalfH * 2 - halfY * 2) / 2;
        final chipX = pad + chipHalfW;
        final chipY = stacked ? top + chipHalfH : zoneTop + zoneH / 2;
        final fanX = stacked ? pad + 4 + halfX : pad + chipHalfW * 2 + halfX;
        final fanY =
            stacked ? top + chipHalfH * 2 + halfY : zoneTop + zoneH / 2;
        res.add(SeatSlot(
          center: Offset(isLeft ? fanX : w - fanX, fanY),
          chip: Offset(isLeft ? chipX : w - chipX, chipY),
          axis: isLeft ? -sideAxis : sideAxis,
          length: len,
          cardWidth: cardW,
        ));
      }
      return res;
    }

    final out = <SeatSlot>[];
    out.addAll(side(left, true).reversed);
    if (hasTop) {
      final len = min(maxFan, min(cardW * 4, max(cardW, w * 0.3)));
      final cy = pad + ch / 2 + cardW * 0.13;
      out.add(SeatSlot(
        center: Offset(w / 2, cy),
        chip: Offset(w / 2 + len / 2 + cardW / 2 + chipHalfW + 6, pad + chipHalfH),
        axis: 0,
        length: len,
        cardWidth: cardW,
      ));
    }
    out.addAll(side(right, false));
    return out;
  }
}
