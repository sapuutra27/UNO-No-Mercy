import 'dart:math';
import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';

import '../models.dart';
import 'uno_card.dart';

class FlipFace extends StatelessWidget {
  final double progress;
  final Widget front;
  final Widget back;

  const FlipFace({
    super.key,
    required this.progress,
    required this.front,
    required this.back,
  });

  @override
  Widget build(BuildContext context) {
    final a = (1 - progress.clamp(0.0, 1.0)) * pi;
    final showBack = a > pi / 2;
    final m = Matrix4.identity()
      ..setEntry(3, 2, 0.0015)
      ..rotateY(showBack ? a - pi : a);
    return Transform(
      alignment: Alignment.center,
      transform: m,
      child: showBack ? back : front,
    );
  }
}

class FlyCard extends StatefulWidget {
  final Offset from;
  final Offset to;
  final double width;
  final double angle;
  final Widget child;
  final Widget? back;
  final Duration duration;
  final Duration delay;
  final bool instant;

  const FlyCard({
    super.key,
    required this.from,
    required this.to,
    required this.width,
    required this.angle,
    required this.child,
    this.back,
    this.delay = Duration.zero,
    this.instant = false,
    this.duration = const Duration(milliseconds: 460),
  });

  @override
  State<FlyCard> createState() => _FlyCardState();
}

class _FlyCardState extends State<FlyCard> {
  bool _arrived = false;

  @override
  void initState() {
    super.initState();
    if (widget.instant) {
      _arrived = true;
    } else if (widget.delay == Duration.zero) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) setState(() => _arrived = true);
      });
    } else {
      Future.delayed(widget.delay, () {
        if (mounted) setState(() => _arrived = true);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = _arrived ? widget.to : widget.from;
    final w = widget.width;
    final h = w * cardAspect;
    final back = widget.back;
    final Widget body = back == null
        ? widget.child
        : TweenAnimationBuilder<double>(
            tween: Tween<double>(end: _arrived ? 1.0 : 0.0),
            duration: widget.duration,
            curve: Curves.easeOutCubic,
            builder: (context, v, child) =>
                FlipFace(progress: v, front: child!, back: back),
            child: widget.child,
          );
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
        child: IgnorePointer(
          ignoring: !_arrived,
          child: Opacity(
            opacity: _arrived ? 1 : 0,
            child: TweenAnimationBuilder<double>(
              tween: Tween<double>(end: _arrived ? 1.0 : 0.0),
              duration: widget.duration,
              curve: Curves.easeOutCubic,
              builder: (context, v, child) => Transform.scale(
                scaleX: 1,
                scaleY: 0.66 + 0.34 * v,
                child: Transform.rotate(
                  angle: -58 * pi / 180 * (1 - v),
                  child: child,
                ),
              ),
              child: body,
            ),
          ),
        ),
      ),
    );
  }
}

class PlayFlight extends StatelessWidget {
  final UnoCard card;
  final Offset from;
  final Offset to;
  final double fromWidth;
  final double toWidth;
  final double fromAngle;
  final double toAngle;
  final bool flip;
  final double toFlat;
  final VoidCallback onDone;
  final Duration duration;

  const PlayFlight({
    super.key,
    required this.card,
    required this.from,
    required this.to,
    required this.fromWidth,
    required this.toWidth,
    required this.fromAngle,
    required this.toAngle,
    required this.flip,
    required this.onDone,
    this.toFlat = 1,
    this.duration = const Duration(milliseconds: 460),
  });

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: 1),
      duration: duration,
      curve: Curves.easeOutCubic,
      onEnd: onDone,
      builder: (context, t, _) {
        final c = Offset.lerp(from, to, t)!;
        final w = lerpDouble(fromWidth, toWidth, t)!;
        final a = lerpDouble(fromAngle, toAngle, t)!;
        final h = w * cardAspect;
        final face = UnoCardView(card: card, width: w, showIndex: !flip && t < 0.5);
        final Widget body = flip
            ? FlipFace(
                progress: t,
                front: face,
                back: UnoCardView(faceDown: true, width: w),
              )
            : face;
        return Positioned(
          left: c.dx - w / 2,
          top: c.dy - h / 2,
          width: w,
          height: h,
          child: IgnorePointer(
            child: Transform.scale(
              scaleX: 1,
              scaleY: lerpDouble(1, toFlat, t)!,
              child: Transform.rotate(angle: a, child: body),
            ),
          ),
        );
      },
    );
  }
}

class RevealFlight extends StatelessWidget {
  final UnoCard card;
  final Offset from;
  final Offset to;
  final double fromWidth;
  final double toWidth;
  final double fromAngle;
  final double toAngle;
  final bool fromBack;
  final bool toBack;
  final VoidCallback onDone;
  final Duration duration;

  const RevealFlight({
    super.key,
    required this.card,
    required this.from,
    required this.to,
    required this.fromWidth,
    required this.toWidth,
    required this.fromAngle,
    required this.toAngle,
    required this.fromBack,
    required this.toBack,
    required this.onDone,
    this.duration = const Duration(milliseconds: 430),
  });

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: 1),
      duration: duration,
      curve: Curves.easeInOutCubic,
      onEnd: onDone,
      builder: (context, t, _) {
        final c = Offset.lerp(from, to, t)!;
        final w = lerpDouble(fromWidth, toWidth, t)!;
        final a = lerpDouble(fromAngle, toAngle, t)!;
        final h = w * cardAspect;
        final up0 = fromBack ? 0.0 : 1.0;
        final up1 = toBack ? 0.0 : 1.0;
        final up = lerpDouble(up0, up1, t)!;
        final face = UnoCardView(card: card, width: w, showIndex: up > 0.5);
        final Widget body = up0 == up1
            ? (up0 == 1.0 ? face : UnoCardView(faceDown: true, width: w))
            : FlipFace(
                progress: up,
                front: face,
                back: UnoCardView(faceDown: true, width: w),
              );
        return Positioned(
          left: c.dx - w / 2,
          top: c.dy - h / 2,
          width: w,
          height: h,
          child: IgnorePointer(
            child: Transform.rotate(angle: a, child: body),
          ),
        );
      },
    );
  }
}
