import 'dart:math';

import 'package:flutter/material.dart';

class FlyCard extends StatefulWidget {
  final Offset from;
  final Offset to;
  final double width;
  final double angle;
  final Widget child;
  final Duration duration;

  const FlyCard({
    super.key,
    required this.from,
    required this.to,
    required this.width,
    required this.angle,
    required this.child,
    this.duration = const Duration(milliseconds: 420),
  });

  @override
  State<FlyCard> createState() => _FlyCardState();
}

class _FlyCardState extends State<FlyCard> {
  bool _arrived = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() => _arrived = true);
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = _arrived ? widget.to : widget.from;
    final w = widget.width;
    final h = w * 1.5;
    return AnimatedPositioned(
      duration: widget.duration,
      curve: Curves.easeOutCubic,
      left: p.dx - w / 2,
      top: p.dy - h / 2,
      width: w,
      height: h,
      child: AnimatedRotation(
        turns: _arrived ? widget.angle / (2 * pi) : 0,
        duration: widget.duration,
        curve: Curves.easeOutCubic,
        child: widget.child,
      ),
    );
  }
}
