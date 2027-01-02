import 'package:flutter/material.dart';

import '../audio.dart';
import '../haptics.dart';
import 'uno_card.dart';

const Color kNmInk = Color(0xFF101114);
const Color kNmBlack = Color(0xFF0B0B0C);
const Color kNmRed = Color(0xFFD3202A);
const Color kNmYellow = Color(0xFFF6C915);
const Color kNmGreen = Color(0xFF2A9D3F);
const Color kNmBlue = Color(0xFF1A6FC0);
const double _skew = 0.1228;

class NmAccent extends ThemeExtension<NmAccent> {
  final Color color;

  const NmAccent(this.color);

  Color get on =>
      color.computeLuminance() > 0.45 ? const Color(0xFF111111) : Colors.white;

  @override
  NmAccent copyWith({Color? color}) => NmAccent(color ?? this.color);

  @override
  NmAccent lerp(ThemeExtension<NmAccent>? other, double t) {
    if (other is! NmAccent) return this;
    return NmAccent(Color.lerp(color, other.color, t) ?? color);
  }
}

NmAccent nmAccent(BuildContext context) =>
    Theme.of(context).extension<NmAccent>() ?? const NmAccent(kNmYellow);

Color _slot(BuildContext context, Color c) =>
    c == kNmYellow ? nmAccent(context).color : c;

class _DotsPainter extends CustomPainter {
  const _DotsPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()..color = const Color(0x1AFFFFFF);
    for (double y = 3; y < size.height; y += 7) {
      for (double x = 3; x < size.width; x += 7) {
        canvas.drawCircle(Offset(x, y), 0.7, p);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

OutlineInputBorder _border(Color c) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(5),
      borderSide: BorderSide(color: c, width: 2),
    );

ThemeData _nmTheme(ThemeData base, NmAccent a) {
  return base.copyWith(
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: kNmBlack,
      border: _border(Colors.white),
      enabledBorder: _border(Colors.white),
      focusedBorder: _border(a.color),
      disabledBorder: _border(Colors.white24),
      labelStyle: const TextStyle(color: Colors.white70),
      floatingLabelStyle: TextStyle(color: a.color),
      helperStyle: const TextStyle(color: Colors.white54),
    ),
    sliderTheme: base.sliderTheme.copyWith(
      activeTrackColor: a.color,
      inactiveTrackColor: const Color(0x33FFFFFF),
      thumbColor: a.color,
      overlayColor: a.color.withAlpha(0x29),
      valueIndicatorColor: a.color,
      valueIndicatorTextStyle: TextStyle(
        color: a.on,
        fontWeight: FontWeight.w800,
      ),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected) ? a.color : Colors.white70,
      ),
      trackColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected)
            ? a.color.withAlpha(0x73)
            : const Color(0x33FFFFFF),
      ),
      trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: ButtonStyle(
        shape: WidgetStatePropertyAll(
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(5)),
        ),
        side: const WidgetStatePropertyAll(
          BorderSide(color: Colors.white, width: 1.5),
        ),
        backgroundColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? a.color : kNmBlack,
        ),
        foregroundColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? a.on : Colors.white,
        ),
      ),
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(color: a.color),
  );
}

class UnoLogo extends StatelessWidget {
  final double width;

  const UnoLogo({super.key, this.width = 260});

  @override
  Widget build(BuildContext context) {
    return Transform.rotate(
      angle: -0.035,
      child: Image.asset(
        'assets/images/logo.png',
        width: width,
        fit: BoxFit.contain,
        errorBuilder: (_, __, ___) => SizedBox(
          width: width,
          child: const Text(
            'UNO\nNO MERCY',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 34,
              fontWeight: FontWeight.w900,
              color: kNmYellow,
            ),
          ),
        ),
      ),
    );
  }
}

class NmBackdrop extends StatelessWidget {
  final bool dim;

  const NmBackdrop({super.key, this.dim = false});

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        const ColoredBox(color: kNmInk),
        Image.asset(
          'assets/images/background.jpg',
          fit: BoxFit.cover,
          alignment: Alignment.center,
          errorBuilder: (_, __, ___) => const SizedBox.shrink(),
        ),
        ColoredBox(color: dim ? const Color(0xBF101114) : const Color(0x1F000000)),
      ],
    );
  }
}

class _BackBtn extends StatelessWidget {
  final VoidCallback onTap;

  const _BackBtn({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0x8C000000),
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: () {
          Sfx.instance.play('click');
          Haptics.tap();
          onTap();
        },
        child: const SizedBox(
          width: 40,
          height: 40,
          child: Icon(Icons.arrow_back_ios_new, size: 18, color: Colors.white),
        ),
      ),
    );
  }
}

class NmLabel extends StatelessWidget {
  final String text;
  final Color shadow;

  const NmLabel(this.text, {super.key, this.shadow = kNmRed});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 4, bottom: 4),
      child: Transform(
        alignment: Alignment.center,
        transform: Matrix4.skewX(-_skew),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: kNmBlack,
            border: Border.all(color: Colors.white, width: 2),
            borderRadius: BorderRadius.circular(5),
            boxShadow: [
              BoxShadow(
                color: _slot(context, shadow),
                offset: const Offset(4, 4),
              ),
            ],
          ),
          child: CustomPaint(
            painter: const _DotsPainter(),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
              child: Transform(
                alignment: Alignment.center,
                transform: Matrix4.skewX(_skew),
                child: Text(
                  text.toUpperCase(),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 17,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class NmScaffold extends StatelessWidget {
  final Widget child;
  final VoidCallback? onBack;
  final String? title;
  final bool dim;
  final bool floatingBack;

  const NmScaffold({
    super.key,
    required this.child,
    this.onBack,
    this.title,
    this.dim = false,
    this.floatingBack = false,
  });

  @override
  Widget build(BuildContext context) {
    final back = floatingBack ? null : onBack;
    final float = floatingBack ? onBack : null;
    final t = title;
    return Theme(
      data: _nmTheme(Theme.of(context), nmAccent(context)),
      child: Scaffold(
        backgroundColor: kNmInk,
        resizeToAvoidBottomInset: false,
        body: Stack(
          fit: StackFit.expand,
          children: [
            NmBackdrop(dim: dim),
            SafeArea(
              child: Column(
                children: [
                  if (back != null || t != null)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(12, 10, 12, 0),
                      child: Row(
                        children: [
                          if (back != null) _BackBtn(onTap: back),
                          if (back != null && t != null)
                            const SizedBox(width: 14),
                          if (t != null) Flexible(child: NmLabel(t)),
                        ],
                      ),
                    ),
                  Expanded(child: child),
                ],
              ),
            ),
            if (float != null)
              Positioned(
                left: 12,
                top: 10,
                child: SafeArea(child: _BackBtn(onTap: float)),
              ),
          ],
        ),
      ),
    );
  }
}

class NmBreak extends StatelessWidget {
  const NmBreak({super.key});

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}

class NmScroll extends StatelessWidget {
  final double maxWidth;
  final List<Widget> children;

  const NmScroll({super.key, this.maxWidth = 360, required this.children});

  @override
  Widget build(BuildContext context) {
    final columns = <List<Widget>>[[]];
    for (final c in children) {
      if (c is NmBreak) {
        columns.add([]);
      } else if (columns.last.isNotEmpty || c is! SizedBox) {
        columns.last.add(c);
      }
    }
    final width = maxWidth.clamp(280.0, 320.0).toDouble();
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 10, 22, 12),
      child: Center(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var i = 0; i < columns.length; i++) ...[
                if (i > 0) const SizedBox(width: 22),
                SizedBox(
                  width: width,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: columns[i],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class NmShrink extends StatelessWidget {
  final Widget child;

  const NmShrink({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) => FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.topCenter,
        child: SizedBox(width: box.maxWidth, child: child),
      ),
    );
  }
}

class NmPanel extends StatelessWidget {
  final Widget child;
  final Color shadow;
  final EdgeInsets padding;

  const NmPanel({
    super.key,
    required this.child,
    this.shadow = kNmRed,
    this.padding = const EdgeInsets.all(16),
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 5, bottom: 5),
      child: Container(
        padding: padding,
        decoration: BoxDecoration(
          color: const Color(0xE00B0B0C),
          border: Border.all(color: Colors.white, width: 2),
          borderRadius: BorderRadius.circular(5),
          boxShadow: [
            BoxShadow(
              color: _slot(context, shadow),
              offset: const Offset(5, 5),
            ),
          ],
        ),
        child: child,
      ),
    );
  }
}

class NmSection extends StatelessWidget {
  final String text;

  const NmSection(this.text, {super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        text.toUpperCase(),
        style: TextStyle(
          fontSize: 12,
          letterSpacing: 2.4,
          fontWeight: FontWeight.w900,
          color: nmAccent(context).color,
        ),
      ),
    );
  }
}

class NmMiniCard extends StatelessWidget {
  final String color;
  final String type;
  final int value;
  final double width;

  const NmMiniCard({
    super.key,
    required this.color,
    required this.type,
    this.value = -1,
    this.width = 40,
  });

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(width * 0.12);
    return Container(
      width: width,
      height: width * 1.5,
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: [
          BoxShadow(
            color: const Color(0x8C000000),
            blurRadius: width * 0.2,
            offset: Offset(0, width * 0.08),
          ),
        ],
      ),
      child: Image.asset(
        cardAsset(color, type, value),
        fit: BoxFit.fill,
        cacheWidth: 384,
        filterQuality: FilterQuality.medium,
        gaplessPlayback: true,
        errorBuilder: (_, __, ___) => DecoratedBox(
          decoration: BoxDecoration(
            color: colorOf(color),
            borderRadius: radius,
          ),
        ),
      ),
    );
  }
}

class NmBoard extends StatefulWidget {
  final String label;
  final String? subtitle;
  final VoidCallback? onTap;
  final bool primary;
  final bool big;
  final bool center;
  final Color shadow;
  final List<NmMiniCard> cards;

  const NmBoard({
    super.key,
    required this.label,
    required this.onTap,
    this.subtitle,
    this.primary = false,
    this.big = false,
    this.center = false,
    this.shadow = kNmRed,
    this.cards = const [],
  });

  @override
  State<NmBoard> createState() => _NmBoardState();
}

class _NmBoardState extends State<NmBoard> {
  bool _down = false;

  void _set(bool v) {
    if (_down != v) setState(() => _down = v);
  }

  void _tap() {
    final f = widget.onTap;
    if (f == null) return;
    Sfx.instance.play('click');
          Haptics.tap();
    f();
  }

  @override
  Widget build(BuildContext context) {
    final w = widget;
    final a = nmAccent(context);
    final enabled = w.onTap != null;
    final h = w.big ? 72.0 : (w.primary ? 62.0 : 54.0);
    final fg = w.primary ? a.on : Colors.white;
    final subColor =
        w.primary ? a.on.withAlpha(0xB3) : const Color(0xFFC9C9CF);
    final padR = w.cards.isEmpty ? 18.0 : (w.big ? 62.0 : 74.0);
    final off = _down ? 2.0 : 5.0;
    final sub = w.subtitle;
    final shadows = w.primary
        ? [
            BoxShadow(color: Colors.black, offset: Offset(off, off)),
            BoxShadow(color: Colors.white, offset: Offset(off + 2, off + 2)),
          ]
        : [BoxShadow(color: _slot(context, w.shadow), offset: Offset(off, off))];
    final text = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment:
          w.center ? CrossAxisAlignment.center : CrossAxisAlignment.start,
      children: [
        Text(
          w.label.toUpperCase(),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: fg,
            fontSize: w.big ? 17 : 19,
            fontWeight: FontWeight.w900,
            letterSpacing: 1,
            height: 1.1,
          ),
        ),
        if (sub != null)
          Text(
            sub,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: subColor, fontSize: 10.5),
          ),
      ],
    );
    final inner = Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned.fill(
          child: Padding(
            padding: EdgeInsets.fromLTRB(18, 0, padR, 0),
            child: Align(
              alignment: w.center ? Alignment.center : Alignment.centerLeft,
              child: text,
            ),
          ),
        ),
        for (var i = 0; i < w.cards.length; i++)
          Positioned(
            right: 12.0 + i * 26.0,
            top: -14,
            child: Transform.rotate(
              angle: i.isEven ? 0.14 : -0.1,
              child: w.cards[i],
            ),
          ),
      ],
    );
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: enabled ? (_) => _set(true) : null,
      onTapUp: enabled ? (_) => _set(false) : null,
      onTapCancel: () => _set(false),
      onTap: _tap,
      child: Opacity(
        opacity: enabled ? 1 : 0.45,
        child: Padding(
          padding: const EdgeInsets.only(right: 7, bottom: 7),
          child: Transform.translate(
            offset: _down ? const Offset(3, 3) : Offset.zero,
            child: Transform(
              alignment: Alignment.center,
              transform: Matrix4.skewX(-_skew),
              child: Container(
                height: h,
                decoration: BoxDecoration(
                  color: w.primary ? a.color : kNmBlack,
                  border: Border.all(color: Colors.white, width: 2),
                  borderRadius: BorderRadius.circular(5),
                  boxShadow: shadows,
                ),
                child: CustomPaint(
                  painter: w.primary ? null : const _DotsPainter(),
                  child: Transform(
                    alignment: Alignment.center,
                    transform: Matrix4.skewX(_skew),
                    child: inner,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class NmChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const NmChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final a = nmAccent(context);
    return GestureDetector(
      onTap: () {
        Sfx.instance.play('click');
          Haptics.tap();
        onTap();
      },
      child: Padding(
        padding: const EdgeInsets.only(right: 4, bottom: 4),
        child: Transform(
          alignment: Alignment.center,
          transform: Matrix4.skewX(-_skew),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
            decoration: BoxDecoration(
              color: selected ? a.color : kNmBlack,
              border: Border.all(color: Colors.white, width: 2),
              borderRadius: BorderRadius.circular(5),
              boxShadow: [
                BoxShadow(
                  color: selected ? Colors.black : kNmRed,
                  offset: const Offset(3, 3),
                ),
              ],
            ),
            child: Transform(
              alignment: Alignment.center,
              transform: Matrix4.skewX(_skew),
              child: Text(
                label.toUpperCase(),
                style: TextStyle(
                  color: selected ? a.on : Colors.white,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0.8,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
