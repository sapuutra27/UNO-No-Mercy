import 'package:flutter/material.dart';

import '../widgets/nm_ui.dart';

class SplashScreen extends StatefulWidget {
  final VoidCallback onDone;

  const SplashScreen({super.key, required this.onDone});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  static const int _inMs = 800;
  static const int _holdMs = 2000;
  static const int _outMs = 700;
  static const int _totalMs = _inMs + _holdMs + _outMs;

  late final AnimationController _c;
  late final Animation<double> _opacity;
  late final Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: _totalMs),
    );
    _opacity = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween<double>(begin: 0, end: 1)
            .chain(CurveTween(curve: Curves.easeOut)),
        weight: _inMs.toDouble(),
      ),
      TweenSequenceItem(
        tween: ConstantTween<double>(1),
        weight: _holdMs.toDouble(),
      ),
      TweenSequenceItem(
        tween: Tween<double>(begin: 1, end: 0)
            .chain(CurveTween(curve: Curves.easeIn)),
        weight: _outMs.toDouble(),
      ),
    ]).animate(_c);
    _scale = Tween<double>(begin: 0.92, end: 1.0).animate(
      CurvedAnimation(
        parent: _c,
        curve: const Interval(0, (_inMs + _holdMs) / _totalMs,
            curve: Curves.easeOutCubic),
      ),
    );
    _c.addStatusListener((s) {
      if (s == AnimationStatus.completed) widget.onDone();
    });
    _c.forward();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF17181B),
      body: Stack(
        fit: StackFit.expand,
        children: [
          const NmBackdrop(),
          Center(
            child: AnimatedBuilder(
              animation: _c,
              builder: (context, child) => Opacity(
                opacity: _opacity.value.clamp(0.0, 1.0).toDouble(),
                child: Transform.scale(scale: _scale.value, child: child),
              ),
              child: Transform.rotate(
                angle: -0.035,
                child: Image.asset(
                  'assets/images/logo.png',
                  width: 270,
                  fit: BoxFit.contain,
                  errorBuilder: (_, __, ___) => const Text(
                    'UNO\nNO MERCY',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 34,
                      fontWeight: FontWeight.w900,
                      color: Color(0xFFF6C915),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
