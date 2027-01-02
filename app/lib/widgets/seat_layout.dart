import 'dart:math';
import 'dart:ui';

import 'stage.dart';
import 'uno_card.dart';

class SeatSlot {
  final Offset center;
  final Offset profile;
  final double profileUnit;
  final double axis;
  final double length;
  final double gap;
  final double cardWidth;
  final double arc;

  const SeatSlot({
    required this.center,
    required this.profile,
    required this.profileUnit,
    required this.axis,
    required this.length,
    required this.gap,
    required this.cardWidth,
    required this.arc,
  });

  static const double lean = 0.8;

  double get cardHeight => cardWidth * cardAspect;

  Offset get face => profile + Offset(95, 128) * profileUnit;

  Offset get along => Offset(cos(axis), sin(axis));

  Offset get outward {
    final n = Offset(sin(axis), -cos(axis));
    return axis > 0 ? -n : n;
  }

  bool get frontFirst => axis < 0;

  double stride(int count) =>
      count <= 1 ? 0 : min(gap, length / (count - 1));

  double _arc(int count) => count > 8 ? arc * 0.3 : arc;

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
        outward * (_arc(count) * (u * u - 0.5) * _ratio(count));
  }

  double cardAngle(int index, int count) {
    final span = _span(count);
    if (count <= 1 || span <= 0) return axis * lean;
    final u = _u(index.clamp(0, count - 1).toInt(), count);
    final slope = 2 * _arc(count) * u * _ratio(count) / (span / 2);
    final down = Offset(-sin(axis), cos(axis));
    final side = outward.dx * down.dx + outward.dy * down.dy;
    return axis * lean + atan(slope * side);
  }
}

class SeatLayout {
  static const double sideAxis = 28 * pi / 180;

  static List<SeatSlot> compute(Stage stage, int n) {
    if (n <= 0) return const [];
    final k = stage.k;
    final crowded = n >= 5;

    SeatSlot side(bool left) => SeatSlot(
          center: stage.at(left ? 300 : 1372, crowded ? 488 : 448) +
              Offset(left ? -stage.edge : stage.edge, 0),
          profile: stage.at(left ? 34 : 1424, crowded ? 196 : 150) +
              Offset(left ? -stage.edge : stage.edge, 0),
          profileUnit: k,
          axis: left ? -sideAxis : sideAxis,
          length: 235 * k,
          gap: 38 * k,
          cardWidth: 98 * k,
          arc: 10 * k,
        );

    SeatSlot upper(
      double x,
      double px,
      double py, {
      double y = 96,
      double length = 258,
      double gap = 44,
      double width = 84,
      double scale = 1,
    }) =>
        SeatSlot(
          center: stage.at(x, y),
          profile: stage.at(px, py),
          profileUnit: k * scale,
          axis: 0,
          length: length * k,
          gap: gap * k,
          cardWidth: width * k,
          arc: 6 * k,
        );

    SeatSlot pair(double x, double px) =>
        upper(x, px, 8, length: 200, gap: 34, width: 66, scale: 0.85);

    SeatSlot trio(double x, double px) => upper(x, px, 8,
        y: 92, length: 130, gap: 24, width: 58, scale: 0.75);

    switch (n) {
      case 1:
        return [upper(836, 1082, 10)];
      case 2:
        return [side(true), side(false)];
      case 3:
        return [side(true), upper(836, 1082, 10), side(false)];
      case 4:
        return [side(true), pair(628, 280), pair(1044, 1222), side(false)];
      default:
        return [
          side(true),
          trio(506, 236),
          trio(926, 656),
          trio(1346, 1076),
          side(false),
        ];
    }
  }
}
