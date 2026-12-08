import 'package:flutter/material.dart';

import '../models.dart';
import '../lang.dart';

Color colorOf(String c) {
  switch (c) {
    case 'R':
      return const Color(0xFFE53935);
    case 'Y':
      return const Color(0xFFFDD835);
    case 'G':
      return const Color(0xFF43A047);
    case 'B':
      return const Color(0xFF1E88E5);
    default:
      return const Color(0xFF212121);
  }
}

String colorName(String c) {
  switch (c) {
    case 'R':
      return tr('Red', 'Merah');
    case 'Y':
      return tr('Yellow', 'Kuning');
    case 'G':
      return tr('Green', 'Hijau');
    case 'B':
      return tr('Blue', 'Biru');
    default:
      return '-';
  }
}

class UnoCardView extends StatelessWidget {
  final UnoCard? card;
  final double width;
  final bool faceDown;
  final bool showIndex;
  final bool dimmed;

  const UnoCardView({
    super.key,
    this.card,
    this.width = 64,
    this.faceDown = false,
    this.showIndex = false,
    this.dimmed = false,
  });

  @override
  Widget build(BuildContext context) {
    final body = _body();
    if (!dimmed) return body;
    return ColorFiltered(
      colorFilter: const ColorFilter.mode(Color(0x8C000000), BlendMode.srcATop),
      child: body,
    );
  }

  Widget _body() {
    final height = width * 1.5;
    final radius = BorderRadius.circular(width * 0.16);
    if (faceDown || card == null) {
      return Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          color: const Color(0xFF16171B),
          borderRadius: radius,
          border: Border.all(color: Colors.white, width: 3),
        ),
        alignment: Alignment.center,
        child: Text(
          'NO\nMERCY',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: const Color(0xFFE53935),
            fontWeight: FontWeight.w900,
            fontSize: width * 0.22,
            height: 1.1,
          ),
        ),
      );
    }
    final c = card!;
    final wild = c.isWild;
    final bg = colorOf(c.color);
    final fg = (!wild && c.color == 'Y') ? Colors.black : Colors.white;
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: wild ? null : bg,
        gradient: wild
            ? const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color(0xFFE53935),
                  Color(0xFFE53935),
                  Color(0xFFFDD835),
                  Color(0xFFFDD835),
                  Color(0xFF43A047),
                  Color(0xFF43A047),
                  Color(0xFF1E88E5),
                  Color(0xFF1E88E5),
                ],
                stops: [0, 0.25, 0.25, 0.5, 0.5, 0.75, 0.75, 1],
              )
            : null,
        borderRadius: radius,
        border: Border.all(color: Colors.white, width: 3),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          Center(
            child: wild
                ? Container(
                    padding: EdgeInsets.all(width * 0.1),
                    decoration: const BoxDecoration(
                      color: Color(0xE6000000),
                      shape: BoxShape.circle,
                    ),
                    child: _face(c, width, Colors.white),
                  )
                : _face(c, width, fg),
          ),
          if (showIndex)
            Positioned(
              left: width * 0.08,
              top: width * 0.04,
              child: _corner(c, width, wild ? Colors.white : fg),
            ),
        ],
      ),
    );
  }

  Widget _corner(UnoCard c, double w, Color fg) {
    final s = w * 0.2;
    final shadows = c.isWild
        ? const [Shadow(color: Colors.black, blurRadius: 3)]
        : null;
    final t = TextStyle(
      color: fg,
      fontSize: s,
      fontWeight: FontWeight.w900,
      height: 1,
      shadows: shadows,
    );
    switch (c.type) {
      case 'num':
        return Text('${c.value}', style: t);
      case 'draw2':
        return Text('+2', style: t);
      case 'draw4':
        return Text('+4', style: t);
      case 'wdraw6':
        return Text('+6', style: t);
      case 'wdraw10':
        return Text('+10', style: t);
      case 'skip':
      case 'skipall':
        return Icon(Icons.block, color: fg, size: s, shadows: shadows);
      case 'reverse':
      case 'wrev4':
        return Icon(Icons.swap_horiz, color: fg, size: s, shadows: shadows);
      case 'discardall':
        return Icon(Icons.delete_sweep, color: fg, size: s, shadows: shadows);
      case 'roulette':
        return Icon(Icons.casino, color: fg, size: s, shadows: shadows);
      default:
        return Text('?', style: t);
    }
  }

  Widget _face(UnoCard c, double w, Color fg) {
    final big = TextStyle(
      color: fg,
      fontSize: w * 0.42,
      fontWeight: FontWeight.w900,
    );
    final mid = TextStyle(
      color: fg,
      fontSize: w * 0.3,
      fontWeight: FontWeight.w900,
    );
    switch (c.type) {
      case 'num':
        return Text('${c.value}', style: big);
      case 'draw2':
        return Text('+2', style: big);
      case 'draw4':
        return Text('+4', style: big);
      case 'wdraw6':
        return Text('+6', style: mid);
      case 'wdraw10':
        return Text('+10', style: mid);
      case 'skip':
        return Icon(Icons.block, color: fg, size: w * 0.55);
      case 'skipall':
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.block, color: fg, size: w * 0.36),
            Text('ALL', style: TextStyle(color: fg, fontSize: w * 0.18, fontWeight: FontWeight.w900)),
          ],
        );
      case 'reverse':
        return Icon(Icons.swap_horiz, color: fg, size: w * 0.58);
      case 'wrev4':
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.swap_horiz, color: fg, size: w * 0.3),
            Text('+4', style: TextStyle(color: fg, fontSize: w * 0.22, fontWeight: FontWeight.w900)),
          ],
        );
      case 'discardall':
        return Icon(Icons.delete_sweep, color: fg, size: w * 0.5);
      case 'roulette':
        return Icon(Icons.casino, color: fg, size: w * 0.45);
      default:
        return Text('?', style: big);
    }
  }
}
