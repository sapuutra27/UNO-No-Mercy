import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import '../audio.dart';
import '../engine.dart'
    show targetScore, revealFlyMs, revealGapMs, revealLeadMs, revealShowMs;
import '../models.dart';
import '../session.dart';
import '../settings.dart';
import '../stats.dart';
import '../emotes.dart';
import '../haptics.dart';
import '../widgets/bot_face.dart';
import '../widgets/fly_card.dart';
import '../widgets/nm_ui.dart' show nmAccent, NmSection, kNmInk;
import '../widgets/seat_layout.dart';
import '../widgets/uno_card.dart';
import '../lang.dart';

class TableScreen extends StatefulWidget {
  final GameSession client;
  final AppSettings settings;

  const TableScreen({super.key, required this.client, required this.settings});

  @override
  State<TableScreen> createState() => _TableScreenState();
}

class _HandPos {
  final Offset center;
  final double width;
  const _HandPos(this.center, this.width);
}

class _SeatPos {
  final SeatSlot slot;
  final int count;
  const _SeatPos(this.slot, this.count);
}

class _Flight {
  final int id;
  final UnoCard card;
  final Offset from;
  final Offset to;
  final double fromWidth;
  final double toWidth;
  final double fromAngle;
  final double toAngle;
  final bool flip;

  const _Flight({
    required this.id,
    required this.card,
    required this.from,
    required this.to,
    required this.fromWidth,
    required this.toWidth,
    required this.fromAngle,
    required this.toAngle,
    required this.flip,
  });
}

class _Rv {
  final int id;
  final UnoCard card;
  final int phase;
  final Offset from;
  final Offset to;
  final double fromW;
  final double toW;
  final double fromA;
  final double toA;
  final bool fromBack;
  final bool toBack;

  const _Rv({
    required this.id,
    required this.card,
    required this.phase,
    required this.from,
    required this.to,
    required this.fromW,
    required this.toW,
    this.fromA = 0,
    this.toA = 0,
    this.fromBack = false,
    this.toBack = false,
  });

  _Rv hold() => _Rv(
        id: id,
        card: card,
        phase: 1,
        from: to,
        to: to,
        fromW: toW,
        toW: toW,
      );
}

class _Em {
  final int id;
  final String emoji;

  const _Em(this.id, this.emoji);
}

class _Notice {
  final int id;
  final String text;
  const _Notice(this.id, this.text);
}

class _TurnBar extends StatefulWidget {
  final int leftMs;
  final int totalMs;
  final bool mine;
  final double height;

  const _TurnBar({
    super.key,
    required this.leftMs,
    required this.totalMs,
    required this.mine,
    this.height = 6,
  });

  @override
  State<_TurnBar> createState() => _TurnBarState();
}

class _TurnBarState extends State<_TurnBar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c;

  @override
  void initState() {
    super.initState();
    final left = widget.leftMs.clamp(0, max(1, widget.totalMs)).toInt();
    _c = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: max(1, left)),
    )..forward();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final total = max(1, widget.totalMs);
    final start = widget.leftMs.clamp(0, total) / total;
    return AnimatedBuilder(
      animation: _c,
      builder: (context, _) {
        final frac = (start * (1 - _c.value)).clamp(0.0, 1.0).toDouble();
        final low = widget.mine && frac < 0.3;
        return ClipRRect(
          borderRadius: BorderRadius.circular(3),
          child: LinearProgressIndicator(
            value: frac,
            minHeight: widget.height,
            backgroundColor: Colors.white12,
            valueColor: AlwaysStoppedAnimation<Color>(
              low
                  ? Colors.redAccent
                  : (widget.mine ? nmAccent(context).color : Colors.white54),
            ),
          ),
        );
      },
    );
  }
}

class _DirectionRing extends StatefulWidget {
  final bool clockwise;
  final Color color;

  const _DirectionRing({required this.clockwise, required this.color});

  @override
  State<_DirectionRing> createState() => _DirectionRingState();
}

class _DirectionRingState extends State<_DirectionRing>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 4200),
  )..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: RepaintBoundary(
        child: CustomPaint(
          painter: _RingPainter(_c, widget.clockwise, widget.color),
          child: const SizedBox.expand(),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  static const double _sweep = pi * 0.74;
  static const int _steps = 28;

  final Animation<double> turn;
  final bool clockwise;
  final Color color;

  _RingPainter(this.turn, this.clockwise, this.color) : super(repaint: turn);

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = (size.height * 0.07).clamp(7.0, 14.0).toDouble();
    final head = stroke * 1.7;
    final cx = size.width / 2;
    final cy = size.height / 2;
    final rx = cx - head;
    final ry = cy - head;
    if (rx <= 0 || ry <= 0) return;
    final dir = clockwise ? 1.0 : -1.0;
    final line = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;
    final fill = Paint()
      ..color = color
      ..style = PaintingStyle.fill;
    for (var a = 0; a < 2; a++) {
      final start = dir * turn.value * 2 * pi + a * pi;
      final path = Path();
      for (var k = 0; k <= _steps; k++) {
        final t = start + dir * _sweep * k / _steps;
        final x = cx + rx * cos(t);
        final y = cy + ry * sin(t);
        if (k == 0) {
          path.moveTo(x, y);
        } else {
          path.lineTo(x, y);
        }
      }
      canvas.drawPath(path, line);
      final end = start + dir * _sweep;
      final tip = Offset(cx + rx * cos(end), cy + ry * sin(end));
      var tx = -rx * sin(end) * dir;
      var ty = ry * cos(end) * dir;
      final len = sqrt(tx * tx + ty * ty);
      tx /= len;
      ty /= len;
      final arrow = Path()
        ..moveTo(tip.dx + tx * head, tip.dy + ty * head)
        ..lineTo(tip.dx - ty * head * 0.8, tip.dy + tx * head * 0.8)
        ..lineTo(tip.dx + ty * head * 0.8, tip.dy - tx * head * 0.8)
        ..close();
      canvas.drawPath(arrow, fill);
    }
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.clockwise != clockwise || old.color != color;
}

class _Measure {
  final Offset center;
  final double width;
  const _Measure(this.center, this.width);
}

class _TableScreenState extends State<TableScreen> {
  static const String _order = 'RYGBW';
  static const int _trailMax = 3;
  StreamSubscription<String>? _sub;

  final GlobalKey _stackKey = GlobalKey();
  final GlobalKey _discKey = GlobalKey();
  final GlobalKey _pileKey = GlobalKey();

  final Map<int, _HandPos> _handPos = {};
  final Map<String, _SeatPos> _seatPos = {};
  final List<_Flight> _flights = [];
  final List<UnoCard> _trail = [];
  Set<String> _seen = {};
  GameView? _prev;
  UnoCard? _shown;
  Offset? _pileC;
  Offset _discApprox = Offset.zero;
  double _discApproxW = 0;
  final List<_Notice> _notices = [];
  int _scheduled = 0;
  int _seq = 0;
  int _noticeSeq = 0;
  Timer? _lowTimer;
  Timer? _lowEnd;
  int _lowSeq = -1;
  final Map<String, int> _holdBot = {};
  final Set<int> _holdHand = {};
  final Set<String> _instant = {};
  _Rv? _rv;
  bool _revealing = false;
  Timer? _pauseTimer;
  int _revRun = 0;
  int _rvSeq = 0;
  double _boxW = 0;
  double _boxH = 0;
  StreamSubscription<EmoteEvent>? _emSub;
  final Map<String, _Em> _emotes = {};
  final Map<String, Timer> _emTimers = {};
  final Map<String, Offset> _chipPos = {};
  int _emSeq = 0;
  int _emLast = 0;

  @override
  void initState() {
    super.initState();
    _prev = widget.client.state;
    widget.client.addListener(_onState);
    _sub = widget.client.toasts.listen(_pushNotice);
    _emSub = widget.client.emotes.listen(_onEmote);
    Sfx.instance.setInGame(true);
    final first = _prev;
    if (first != null) _dealSound(first);
    _armPause(first);
    _armLow(first);
  }

  int _freshCount(GameView g) {
    var n = 0;
    for (final s in _others(g)) {
      final cnt = _shownCount(s);
      for (var k = 0; k < cnt; k++) {
        final key = 'o_${s.pid}_$k';
        if (!_seen.contains(key) && !_instant.contains(key)) n++;
      }
    }
    for (final c in g.hand) {
      final key = 'h_${c.id}';
      if (_holdHand.contains(c.id) || _instant.contains(key)) continue;
      if (!_seen.contains(key)) n++;
    }
    return n;
  }

  int _shownCount(Seat s) {
    if (s.out) return 0;
    final c = s.count - (_holdBot[s.pid] ?? 0);
    return c < 0 ? 0 : c;
  }

  void _dealSound(GameView g) {
    Sfx.instance.dealTicks(_freshCount(g));
  }

  bool get _frozen => _revealing || (_pauseTimer?.isActive ?? false);

  void _armPause(GameView? g) {
    _pauseTimer?.cancel();
    _pauseTimer = null;
    if (g == null || g.winner != null || g.pauseLeft <= 0) return;
    _pauseTimer = Timer(Duration(milliseconds: g.pauseLeft), () {
      if (mounted) setState(() {});
    });
  }

  void _armLow(GameView? g) {
    final me = widget.client.pid;
    if (g == null || g.winner != null || g.turn != me || g.turnMs <= 0) {
      _lowTimer?.cancel();
      _lowTimer = null;
      _lowEnd?.cancel();
      _lowEnd = null;
      _lowSeq = -1;
      Sfx.instance.stopLow();
      return;
    }
    if (_lowSeq == g.turnSeq) return;
    _lowTimer?.cancel();
    _lowEnd?.cancel();
    Sfx.instance.stopLow();
    _lowSeq = g.turnSeq;
    final wait = g.pauseLeft + g.turnLeft - (g.turnMs * 0.3).round();
    final seq = g.turnSeq;
    _lowTimer = Timer(Duration(milliseconds: wait < 0 ? 0 : wait), () {
      if (!mounted) return;
      final cur = widget.client.state;
      if (cur == null || cur.winner != null || cur.turnSeq != seq) return;
      Haptics.medium();
      Sfx.instance.startLow();
    });
    final end = g.pauseLeft + g.turnLeft;
    _lowEnd = Timer(Duration(milliseconds: end < 0 ? 0 : end), () {
      Sfx.instance.stopLow();
    });
  }

  void _haptic(GameView p, GameView g) {
    final me = widget.client.pid;
    if (g.round != p.round) return;
    if (g.winner != null && p.winner == null) {
      if (g.winner == me) {
        Haptics.success();
      } else {
        Haptics.heavy();
      }
      return;
    }
    final d = g.hand.length - p.hand.length;
    if (d >= 4) {
      Haptics.heavy();
    } else if (d >= 2) {
      Haptics.medium();
    } else if (d == 1) {
      Haptics.light();
    } else if (g.winner == null && g.turn == me && p.turn != me) {
      Haptics.medium();
    }
    if (g.unoPid == me && p.unoPid != me) Haptics.medium();
  }

  void _recordStats(GameView g) {
    final me = widget.client.pid;
    final i = g.seats.indexWhere((s) => s.pid == me);
    if (i < 0) return;
    final mode = widget.client.isLocal ? StatMode.solo : StatMode.online;
    final st = GameStats.instance;
    st.recordRound(mode, won: g.winner == me, myScore: g.seats[i].score);
    final mw = g.matchWinner;
    if (mw != null) st.recordMatch(mode, won: mw == me);
  }

  void _sound(GameView p, GameView g) {
    final a = Sfx.instance;
    final me = widget.client.pid;
    if (g.round != p.round) {
      _dealSound(g);
      return;
    }
    if (g.winner != null && p.winner == null) {
      _recordStats(g);
      if (g.top.id != p.top.id) a.playLanding();
      final mw = g.matchWinner;
      if (mw != null) {
        a.playLater(mw == me ? 'win_match' : 'lose_match', Sfx.resultLeadMs);
      } else if (g.winner == me) {
        a.playLater('win_round', Sfx.resultLeadMs);
      }
      return;
    }
    if (g.top.id != p.top.id) {
      a.playLanding();
      final cs = Sfx.cardSound(g.top.type, g.top.value);
      if (cs != null) a.playCardSound(cs);
    } else if (!(p.roulette && !g.roulette && g.pauseLeft > 0)) {
      var n = g.hand.length - p.hand.length;
      if (n < 0) n = 0;
      for (final s in g.seats) {
        if (s.pid == me) continue;
        final i = p.seats.indexWhere((x) => x.pid == s.pid);
        if (i >= 0 && s.count > p.seats[i].count) n += s.count - p.seats[i].count;
      }
      if (n > 0) a.play('card_draw');
      if (n > 1) a.dealTicks(n);
    }
    if (g.unoPid != null && g.unoPid != p.unoPid) {
      a.playLater('uno', Sfx.unoLeadMs + Sfx.playLandMs);
    }
  }

  void _onEmote(EmoteEvent e) {
    if (!mounted) return;
    if (e.pid != widget.client.pid) Haptics.tap();
    final id = ++_emSeq;
    _emTimers[e.pid]?.cancel();
    setState(() => _emotes[e.pid] = _Em(id, e.emoji));
    _emTimers[e.pid] = Timer(const Duration(milliseconds: 2600), () {
      if (!mounted) return;
      if (_emotes[e.pid]?.id == id) setState(() => _emotes.remove(e.pid));
    });
  }

  void _openEmotes() {
    Sfx.instance.play('click');
    Haptics.tap();
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: kNmInk,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      builder: (ctx) {
        Widget cell(String e, double size) => InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () {
                final now = DateTime.now().millisecondsSinceEpoch;
                Navigator.of(ctx).pop();
                if (now - _emLast < 1200) return;
                _emLast = now;
                Haptics.light();
                widget.client.sendEmote(e);
              },
              child: SizedBox(
                width: size + 16,
                height: size + 16,
                child: Center(
                  child: Text(e, style: TextStyle(fontSize: size)),
                ),
              ),
            );
        return SafeArea(
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.of(ctx).size.height * 0.6,
            ),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  NmSection(tr('Quick emotes', 'Emote cepat')),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      for (final e in kEmotes.take(kFavEmotes)) cell(e, 34),
                    ],
                  ),
                  const SizedBox(height: 14),
                  NmSection(tr('All emotes', 'Semua emote')),
                  Wrap(
                    spacing: 2,
                    runSpacing: 2,
                    children: [for (final e in kEmotes) cell(e, 28)],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _emoteBubble(_Em em) {
    return TweenAnimationBuilder<double>(
      key: ValueKey('em_${em.id}'),
      tween: Tween<double>(begin: 0, end: 1),
      duration: const Duration(milliseconds: 2500),
      builder: (context, t, _) {
        final pop = t < 0.14 ? Curves.easeOutBack.transform(t / 0.14) : 1.0;
        final fade = t > 0.75 ? 1 - (t - 0.75) / 0.25 : 1.0;
        return Opacity(
          opacity: fade.clamp(0.0, 1.0).toDouble(),
          child: Transform.translate(
            offset: Offset(0, -18 * t),
            child: Transform.scale(
              scale: 0.3 + 0.7 * pop,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  boxShadow: const [
                    BoxShadow(color: Colors.black54, blurRadius: 6),
                  ],
                ),
                child: Text(em.emoji, style: const TextStyle(fontSize: 30)),
              ),
            ),
          ),
        );
      },
    );
  }

  void _pushNotice(String text) {
    if (!mounted) return;
    final n = _Notice(_noticeSeq++, text);
    setState(() {
      _notices.add(n);
      while (_notices.length > 4) {
        _notices.removeAt(0);
      }
    });
    Future.delayed(const Duration(milliseconds: 2600), () {
      if (!mounted) return;
      setState(() => _notices.removeWhere((x) => x.id == n.id));
    });
  }

  Widget _noticeView(double w) {
    final items =
        _notices.length > 3 ? _notices.sublist(_notices.length - 3) : _notices;
    if (items.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: SizedBox(
        width: w - 32,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final n in items)
              TweenAnimationBuilder<double>(
                key: ValueKey('n_${n.id}'),
                tween: Tween<double>(begin: 0, end: 1),
                duration: const Duration(milliseconds: 220),
                builder: (context, v, child) =>
                    Opacity(opacity: v, child: child),
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 2),
                  child: Text(
                    n.text,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: Colors.white70,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    widget.client.removeListener(_onState);
    _sub?.cancel();
    _lowTimer?.cancel();
    _lowEnd?.cancel();
    _pauseTimer?.cancel();
    _emSub?.cancel();
    for (final t in _emTimers.values) {
      t.cancel();
    }
    _revRun++;
    Sfx.instance.stopLow();
    Sfx.instance.cancelPending();
    Sfx.instance.setInGame(false);
    super.dispose();
  }

  double _angleOf(int id) => (((id * 7919) % 21) - 10) * pi / 180;

  _Measure? _measure(GlobalKey key) {
    final ro = key.currentContext?.findRenderObject();
    final so = _stackKey.currentContext?.findRenderObject();
    if (ro is! RenderBox || so is! RenderBox) return null;
    if (!ro.attached || !so.attached || !ro.hasSize || !so.hasSize) return null;
    final c = so.globalToLocal(ro.localToGlobal(ro.size.center(Offset.zero)));
    return _Measure(c, ro.size.width);
  }

  void _flushReveal() {
    _revRun++;
    _holdBot.clear();
    _holdHand.clear();
    _instant.clear();
    _rv = null;
    _revealing = false;
  }

  void _resetFx() {
    _flushReveal();
    _flights.clear();
    _trail.clear();
    _shown = null;
    _scheduled = 0;
  }

  void _onState() {
    if (!mounted) return;
    final g = widget.client.state;
    final p = _prev;
    _prev = g;
    _armPause(g);
    _armLow(g);
    if (g == null || p == null) return;
    _sound(p, g);
    _haptic(p, g);
    if (g.round != p.round || (p.winner != null && g.winner == null)) {
      setState(_resetFx);
      return;
    }
    if (p.roulette &&
        !g.roulette &&
        g.reveal.isNotEmpty &&
        g.revealTo != null) {
      _beginReveal(g);
    }
    if (p.top.id == g.top.id) return;

    final me = widget.client.pid;
    final topId = g.top.id;
    final wasMine = p.hand.any((c) => c.id == topId) &&
        !g.hand.any((c) => c.id == topId);

    Offset? from;
    double fromW = 0;
    double fromA = 0;
    bool flip = false;
    if (wasMine) {
      final hp = _handPos[topId];
      if (hp != null) {
        from = hp.center;
        fromW = hp.width;
      }
    } else if (p.turn != me) {
      final sp = _seatPos[p.turn];
      if (sp != null && sp.count > 0) {
        final idx = topId % sp.count;
        from = sp.slot.cardCenter(idx, sp.count);
        fromW = sp.slot.cardWidth;
        fromA = sp.slot.cardAngle;
        flip = true;
      }
    }

    final Offset? start = from;
    final prevTop = p.top;
    setState(() {
      if (start != null && _flights.isEmpty && _scheduled == 0) {
        _shown = prevTop;
      }
      _trail.removeWhere((c) => c.id == prevTop.id);
      _trail.add(prevTop);
      while (_trail.length > _trailMax) {
        _trail.removeAt(0);
      }
      if (start != null) _scheduled++;
    });
    if (start == null) return;

    final origin = start;
    final card = g.top;
    final round = g.round;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final cur = widget.client.state;
      if (cur == null || cur.round != round || _scheduled <= 0) {
        setState(() {
          if (_scheduled > 0) _scheduled--;
          if (_flights.isEmpty && _scheduled == 0) _shown = null;
        });
        return;
      }
      final m = _measure(_discKey);
      final to = m?.center ?? _discApprox;
      final toW = m?.width ?? _discApproxW;
      setState(() {
        _scheduled--;
        if (toW <= 0) {
          if (_flights.isEmpty && _scheduled == 0) _shown = null;
          return;
        }
        _flights.add(_Flight(
          id: _seq++,
          card: card,
          from: origin,
          to: to,
          fromWidth: fromW,
          toWidth: toW,
          fromAngle: fromA,
          toAngle: _angleOf(card.id),
          flip: flip,
        ));
      });
    });
  }

  void _beginReveal(GameView g) {
    _flushReveal();
    final victim = g.revealTo;
    if (victim == null) return;
    final me = widget.client.pid;
    final cards = <UnoCard>[];
    if (victim == me) {
      for (final c in g.reveal) {
        if (g.hand.any((h) => h.id == c.id)) cards.add(c);
      }
      if (cards.isEmpty) return;
      for (final c in cards) {
        _holdHand.add(c.id);
      }
    } else {
      final i = g.seats.indexWhere((s) => s.pid == victim);
      if (i < 0 || g.seats[i].out) return;
      final n = min(g.reveal.length, g.seats[i].count);
      if (n <= 0) return;
      cards.addAll(g.reveal.take(n));
      _holdBot[victim] = n;
    }
    _revealing = true;
    final run = _revRun;
    unawaited(_runReveal(run, victim, cards));
  }

  bool _live(int run) => mounted && _revRun == run;

  Future<void> _wait(int ms) =>
      Future<void>.delayed(Duration(milliseconds: ms));

  _HandPos? _handTarget(GameView g, int id) {
    if (_boxW <= 0 || _boxH <= 0) return null;
    final base = 72 * widget.settings.cardScale;
    final hand = g.hand.where((c) => !_holdHand.contains(c.id) || c.id == id).toList();
    if (widget.settings.autoSort) hand.sort(_cmp);
    final n = hand.length;
    final i = hand.indexWhere((c) => c.id == id);
    if (i < 0) return null;
    final rows = n > 7 ? 2 : 1;
    final per = max(1, (n / rows).ceil());
    final wa = _boxW - 24;
    final cw = min(base, wa / (1 + (per - 1) * 0.45));
    final ch = cw * 1.5;
    final ry = ch * 0.42;
    final hs = per > 1 ? min(cw * 0.6, (wa - cw) / (per - 1)) : 0.0;
    final row = i ~/ per;
    final k = i % per;
    final rc = min(per, n - row * per);
    final rowW = (rc - 1) * hs + cw;
    final x = 12 + (wa - rowW) / 2 + k * hs + cw / 2;
    final y = _boxH - 6 - ch / 2 - (rows - 1 - row) * ry;
    return _HandPos(Offset(x, y), cw);
  }

  Future<void> _runReveal(int run, String victim, List<UnoCard> cards) async {
    final n = cards.length;
    final show = revealShowMs(n);
    await _wait(revealLeadMs);
    for (var i = 0; i < n; i++) {
      if (!_live(run)) return;
      final card = cards[i];
      final pile = _measure(_pileKey);
      final disc = _measure(_discKey);
      final pc = pile?.center ?? _pileC ?? _discApprox;
      final dc = disc?.center ?? _discApprox;
      final pw = pile?.width ?? _discApproxW * 0.8;
      final dw = disc?.width ?? _discApproxW;
      final spot = Offset((pc.dx + dc.dx) / 2, (pc.dy + dc.dy) / 2);
      final id = _rvSeq++;
      Sfx.instance.play('card_draw');
      setState(() {
        _rv = _Rv(
          id: id,
          card: card,
          phase: 0,
          from: pc,
          to: spot,
          fromW: pw,
          toW: dw * 1.12,
          fromBack: true,
        );
      });
      await _wait(revealFlyMs + 30);
      if (!_live(run)) return;
      setState(() {
        final r0 = _rv;
        if (r0 != null) _rv = r0.hold();
      });
      await _wait(show);
      if (!_live(run)) return;

      final me = widget.client.pid;
      final g = widget.client.state;
      final cur = _rv;
      if (g == null || cur == null) break;
      Offset to = cur.to;
      double toW = cur.toW;
      double toA = 0;
      bool toBack = false;
      if (victim == me) {
        final hp = _handTarget(g, card.id);
        if (hp != null) {
          to = hp.center;
          toW = hp.width;
        }
      } else {
        final sp = _seatPos[victim];
        if (sp != null) {
          to = sp.slot.cardCenter(sp.count, sp.count + 1);
          toW = sp.slot.cardWidth;
          toA = sp.slot.cardAngle;
          toBack = true;
        }
      }
      setState(() {
        _rv = _Rv(
          id: id,
          card: card,
          phase: 2,
          from: cur.to,
          to: to,
          fromW: cur.toW,
          toW: toW,
          toA: toA,
          toBack: toBack,
        );
      });
      await _wait(revealFlyMs + 30);
      if (!_live(run)) return;

      Sfx.instance.play('card_play');
      Haptics.tap();
      setState(() {
        if (victim == me) {
          _holdHand.remove(card.id);
          _instant.add('h_${card.id}');
        } else {
          final idx = _seatPos[victim]?.count ?? 0;
          final left = (_holdBot[victim] ?? 0) - 1;
          if (left <= 0) {
            _holdBot.remove(victim);
          } else {
            _holdBot[victim] = left;
          }
          _instant.add('o_${victim}_$idx');
        }
        _rv = null;
      });
      await _wait(revealGapMs);
    }
    if (!_live(run)) return;
    setState(() {
      _holdBot.remove(victim);
      _holdHand.clear();
      _instant.clear();
      _rv = null;
      _revealing = false;
    });
  }

  Widget _revealView(_Rv r) {
    if (r.phase == 1) {
      final w = r.toW;
      final h = w * 1.5;
      return Positioned(
        key: ValueKey('rv_${r.id}_1'),
        left: r.to.dx - w / 2,
        top: r.to.dy - h / 2,
        width: w,
        height: h,
        child: IgnorePointer(
          child: TweenAnimationBuilder<double>(
            tween: Tween<double>(begin: 0.93, end: 1.0),
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutBack,
            builder: (context, v, child) =>
                Transform.scale(scale: v, child: child),
            child: UnoCardView(card: r.card, width: w, showIndex: true),
          ),
        ),
      );
    }
    return RevealFlight(
      key: ValueKey('rv_${r.id}_${r.phase}'),
      card: r.card,
      from: r.from,
      to: r.to,
      fromWidth: r.fromW,
      toWidth: r.toW,
      fromAngle: r.fromA,
      toAngle: r.toA,
      fromBack: r.fromBack,
      toBack: r.toBack,
      onDone: () {},
    );
  }

  void _landed(_Flight f) {
    if (!mounted) return;
    setState(() {
      _flights.removeWhere((x) => x.id == f.id);
      if (_flights.isEmpty && _scheduled == 0) {
        _shown = null;
      } else {
        _shown = f.card;
      }
    });
  }

  int _cmp(UnoCard a, UnoCard b) {
    final ca = _order.indexOf(a.color);
    final cb = _order.indexOf(b.color);
    if (ca != cb) return ca - cb;
    if (a.type != b.type) {
      if (a.type == 'num') return -1;
      if (b.type == 'num') return 1;
      return a.type.compareTo(b.type);
    }
    return a.value - b.value;
  }

  Future<String?> _pickColor() {
    return showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(tr('Choose a color', 'Pilih warna')),
        content: Wrap(
          spacing: 12,
          runSpacing: 12,
          children: ['R', 'Y', 'G', 'B'].map((k) {
            return GestureDetector(
              onTap: () {
                Navigator.of(ctx).pop(k);
              },
              child: Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: colorOf(k),
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 2),
                ),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }

  Future<String?> _pickTarget(GameView g) {
    final c = widget.client;
    final others = g.seats.where((s) => s.pid != c.pid && !s.out).toList();
    return showDialog<String>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: Text(tr('Swap hands with whom?', 'Tukar kartu dengan siapa?')),
        children: others.map((s) {
          return SimpleDialogOption(
            onPressed: () => Navigator.of(ctx).pop(s.pid),
            child: Text(tr('${c.nameOf(s.pid)} (${s.count} cards)', '${c.nameOf(s.pid)} (${s.count} kartu)')),
          );
        }).toList(),
      ),
    );
  }

  Future<void> _tapCard(UnoCard card) async {
    final c = widget.client;
    final g = c.state;
    if (g == null || g.winner != null) return;
    if (g.turn != c.pid || _frozen) return;
    if (!g.playable.contains(card.id)) {
      Haptics.warn();
      return;
    }
    Haptics.light();
    String? color;
    String? target;
    if (card.isWild && card.type != 'roulette') {
      color = await _pickColor();
      if (color == null) return;
    }
    if (card.isSeven) {
      if (!mounted) return;
      target = await _pickTarget(g);
      if (target == null) return;
    }
    c.play(card, color: color, target: target);
  }

  List<Seat> _others(GameView g) {
    final me = widget.client.pid;
    final i = g.seats.indexWhere((s) => s.pid == me);
    if (i < 0) return g.seats.where((s) => s.pid != me).toList();
    return [...g.seats.skip(i + 1), ...g.seats.take(i)];
  }

  Widget _initialText(String initial) {
    return Text(
      initial,
      style: const TextStyle(
        fontWeight: FontWeight.w700,
        fontSize: 13,
        color: Colors.white,
      ),
    );
  }

  Widget _avatar(String? url, String initial, String name) {
    if (url == null) return _initialText(initial);
    return ClipOval(
      child: Image.asset(
        url,
        width: 30,
        height: 30,
        fit: BoxFit.cover,
        cacheWidth: 90,
        gaplessPlayback: true,
        errorBuilder: (_, __, ___) => BotFace(name: name, size: 30),
      ),
    );
  }

  Widget _chip(Seat s, bool active, GameView g) {
    final c = widget.client;
    final name = c.nameOf(s.pid);
    final initial = name.isEmpty
        ? '?'
        : String.fromCharCodes(name.runes.take(1)).toUpperCase();
    final avatar = c.avatarOf(s.pid);
    final heavy = !s.out && s.count >= 20;
    final showBar = active && g.turnMs > 0 && !s.out && !_frozen;
    final em = _emotes[s.pid];
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          width: 30,
          height: 30,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: s.out ? const Color(0xFF2A2B30) : const Color(0xFF1D1F26),
            border: Border.all(
              color: active
                  ? nmAccent(context).color
                  : (heavy ? Colors.redAccent : Colors.white24),
              width: active ? 2 : 1,
            ),
            boxShadow: active
                ? [
                    BoxShadow(
                      color: nmAccent(context).color.withAlpha(0x73),
                      blurRadius: 10,
                    ),
                  ]
                : null,
          ),
          child: em != null
              ? _chipEmote(em)
              : s.out
                  ? const Icon(Icons.close, size: 15, color: Colors.white38)
                  : _avatar(avatar, initial, name),
        ),
        const SizedBox(height: 2),
        SizedBox(
          width: 64,
          child: Text(
            name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: s.out
                  ? Colors.white38
                  : (active ? nmAccent(context).color : Colors.white),
              shadows: const [Shadow(color: Colors.black, blurRadius: 4)],
            ),
          ),
        ),
        SizedBox(
          width: 44,
          height: 7,
          child: showBar
              ? Padding(
                  padding: const EdgeInsets.only(top: 3),
                  child: _TurnBar(
                    key: ValueKey('bot_turn_${g.turnSeq}_${s.pid}'),
                    leftMs: g.turnLeft,
                    totalMs: g.turnMs,
                    mine: true,
                    height: 4,
                  ),
                )
              : null,
        ),
        if (!s.out && s.count == 1)
          SizedBox(
            width: 44,
            height: 0,
            child: OverflowBox(
              minHeight: 0,
              maxHeight: 22,
              maxWidth: 64,
              alignment: Alignment.topCenter,
              child: Padding(
                padding: const EdgeInsets.only(top: 1),
                child: _unoTag(),
              ),
            ),
          ),
      ],
    );
  }

  Widget _chipEmote(_Em em) {
    return TweenAnimationBuilder<double>(
      key: ValueKey('chip_em_${em.id}'),
      tween: Tween<double>(begin: 0, end: 1),
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeOutBack,
      builder: (context, t, child) =>
          Transform.scale(scale: 0.3 + 0.7 * t, child: child),
      child: FittedBox(
        child: Text(em.emoji, style: const TextStyle(fontSize: 30)),
      ),
    );
  }

  Widget _unoButton(String label, double size, VoidCallback action) {
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: 1),
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOutBack,
      builder: (context, t, child) =>
          Transform.scale(scale: 0.5 + 0.5 * t, child: child),
      child: FilledButton(
        style: FilledButton.styleFrom(
          backgroundColor: const Color(0xFFE53935),
          foregroundColor: Colors.white,
          side: const BorderSide(color: Colors.white, width: 3),
          shape: const StadiumBorder(),
          padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 18),
          elevation: 10,
        ),
        onPressed: () {
          Sfx.instance.play('click');
          Haptics.heavy();
          action();
        },
        child: Text(
          label,
          style: TextStyle(fontSize: size, fontWeight: FontWeight.w900),
        ),
      ),
    );
  }

  Widget _unoTag() {
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0.6, end: 1.0),
      duration: const Duration(milliseconds: 260),
      curve: Curves.easeOutBack,
      builder: (context, v, child) => Transform.scale(scale: v, child: child),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 1),
        decoration: BoxDecoration(
          color: const Color(0xFFE53935),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: Colors.white, width: 1),
        ),
        child: const Text(
          'UNO!',
          style: TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w900,
            color: Colors.white,
          ),
        ),
      ),
    );
  }

  Widget _discardStack(GameView g, double csc) {
    final w = 96 * csc;
    final shown = _shown ?? g.top;
    final under = _trail.where((c) => c.id != shown.id).toList();
    return Container(
      key: _discKey,
      width: w,
      height: w * 1.5,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        boxShadow: widget.settings.glow
            ? [
                BoxShadow(
                  color: colorOf(g.color),
                  blurRadius: 26,
                  spreadRadius: 4,
                ),
              ]
            : null,
      ),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          for (final c in under)
            Positioned.fill(
              child: Transform.rotate(
                angle: _angleOf(c.id),
                child: UnoCardView(
                  key: ValueKey('trail_${c.id}'),
                  card: c,
                  width: w,
                ),
              ),
            ),
          Positioned.fill(
            child: Transform.rotate(
              angle: _angleOf(shown.id),
              child: UnoCardView(
                key: ValueKey('top_${shown.id}'),
                card: shown,
                width: w,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _centerBlock(
      GameView g, bool myTurn, double csc, double top, double rowH, double w) {
    final canDraw = myTurn &&
        !g.drewThisTurn &&
        !g.roulette &&
        !_frozen &&
        g.winner == null;
    return Positioned(
      left: 0,
      right: 0,
      top: top,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            height: rowH,
            child: Stack(
              clipBehavior: Clip.none,
              alignment: Alignment.center,
              children: [
                Positioned(
                  left: max(6.0, (w - 290 * csc) / 2),
                  right: max(6.0, (w - 290 * csc) / 2),
                  top: -18,
                  bottom: -18,
                  child: _DirectionRing(
                    clockwise: g.dir == 1,
                    color: colorOf(g.color).withAlpha(0x8C),
                  ),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    GestureDetector(
                      onTap: canDraw ? widget.client.draw : null,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          UnoCardView(
                              key: _pileKey, faceDown: true, width: 78 * csc),
                          const SizedBox(height: 6),
                          Text(
                            '${g.drawCount}',
                            style: const TextStyle(color: Colors.white60),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(width: 24 * csc),
                    _discardStack(g, csc),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 26),
          Text(tr('Color: ${colorName(g.color)}', 'Warna: ${colorName(g.color)}')),
          if (g.pending > 0)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                decoration: BoxDecoration(
                  color: const Color(0xFFB71C1C),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  tr('Stack +${g.pending}', 'Tumpukan +${g.pending}'),
                  style: const TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 16,
                  ),
                ),
              ),
            ),
          _noticeView(w),
        ],
      ),
    );
  }

  List<Widget> _scene(GameView g, bool myTurn, double w, double h) {
    final sc = widget.settings.cardScale;
    final base = 72 * sc;
    const statusH = 66.0;
    const raise = 12.0;
    final reserve = base * 1.5 * 1.42 + raise + 6;
    final tableH = max(240.0, h - reserve - statusH);
    final csc = min(sc, (w - 160) / 198).clamp(0.55, 1.3).toDouble();
    final tw = 198 * csc;
    final rowH = max(144 * csc, 117 * csc + 24);

    final hand = g.hand.where((c) => !_holdHand.contains(c.id)).toList();
    if (widget.settings.autoSort) hand.sort(_cmp);
    final n = hand.length;
    final rows = n > 7 ? 2 : 1;
    final per = max(1, (n / rows).ceil());
    final wa = w - 24;
    final cw = min(base, wa / (1 + (per - 1) * 0.45));
    final ch = cw * 1.5;
    final ry = ch * 0.42;
    final hs = per > 1 ? min(cw * 0.6, (wa - cw) / (per - 1)) : 0.0;
    final handH = ch + (rows - 1) * ry + raise + 6;

    final bw = (cw * 0.55).clamp(26.0, 40.0).toDouble();
    final hasTop = _others(g).length.isOdd;
    final areaTop = hasTop ? SeatLayout.topZone(bw) : SeatLayout.pad;
    final coreH = rowH + 26 + 20;
    final blockTop = max(areaTop, areaTop + (tableH - areaTop - coreH) / 2);
    final rowC = blockTop + rowH / 2;
    final pile = _pileC ?? Offset(w / 2 - tw / 2 + 39 * csc, rowC - 11);
    _discApprox = Offset(w / 2 - tw / 2 + 150 * csc, rowC);
    _discApproxW = 96 * csc;
    final others = _others(g);
    final slots = SeatLayout.compute(w, tableH, others.length, bw);

    final out = <Widget>[_centerBlock(g, myTurn, csc, blockTop, rowH, w)];
    final seenNow = <String>{};
    final dealStep = Sfx.dealStepMs(_freshCount(g));
    var fresh = 0;
    Duration delayFor(String key) {
      seenNow.add(key);
      if (_seen.contains(key)) return Duration.zero;
      final d = Duration(milliseconds: fresh * dealStep);
      fresh++;
      return d;
    }

    _handPos.clear();
    _seatPos.clear();

    for (var i = 0; i < others.length && i < slots.length; i++) {
      final s = others[i];
      final slot = slots[i];
      final cnt = _shownCount(s);
      _seatPos[s.pid] = _SeatPos(slot, cnt);
      final order = [for (var k = 0; k < cnt; k++) k];
      final sper = slot.perRow(cnt);
      order.sort((a, b) {
        final ra = a ~/ sper;
        final rb = b ~/ sper;
        if (ra != rb) return rb - ra;
        return slot.topFirst ? b.compareTo(a) : a.compareTo(b);
      });
      for (final k in order) {
        final fk = 'o_${s.pid}_$k';
        final inst = _instant.contains(fk);
        if (inst) seenNow.add(fk);
        out.add(FlyCard(
          key: ValueKey(fk),
          instant: inst,
          delay: inst ? Duration.zero : delayFor(fk),
          from: pile,
          to: slot.cardCenter(k, cnt),
          width: slot.cardWidth,
          angle: slot.cardAngle,
          child: UnoCardView(faceDown: true, width: slot.cardWidth),
        ));
      }
    }

    for (var i = 0; i < others.length && i < slots.length; i++) {
      final s = others[i];
      final active = g.turn == s.pid && g.winner == null;
      final cp = slots[i].chipAt(_shownCount(s));
      _chipPos[s.pid] = cp;
      out.add(Positioned(
        left: cp.dx,
        top: cp.dy,
        child: FractionalTranslation(
          translation: const Offset(-0.5, -0.5),
          child: _chip(s, active, g),
        ),
      ));
    }

    for (var i = 0; i < n; i++) {
      final card = hand[i];
      final row = i ~/ per;
      final k = i % per;
      final rc = min(per, n - row * per);
      final rowW = (rc - 1) * hs + cw;
      final x = 12 + (wa - rowW) / 2 + k * hs + cw / 2;
      final ok = myTurn && !_frozen && g.playable.contains(card.id);
      final y = h - 6 - ch / 2 - (rows - 1 - row) * ry - (ok ? raise : 0);
      _handPos[card.id] = _HandPos(Offset(x, y), cw);
      final hk = 'h_${card.id}';
      final hinst = _instant.contains(hk);
      if (hinst) seenNow.add(hk);
      out.add(FlyCard(
        key: ValueKey(hk),
        instant: hinst,
        delay: hinst ? Duration.zero : delayFor(hk),
        from: pile,
        to: Offset(x, y),
        width: cw,
        angle: 0,
        back: UnoCardView(faceDown: true, width: cw),
        child: GestureDetector(
          onTap: () => _tapCard(card),
          child: UnoCardView(
            card: card,
            width: cw,
            showIndex: true,
            dimmed: myTurn && !ok,
          ),
        ),
      ));
    }

    _seen = seenNow;

    for (final f in _flights) {
      out.add(PlayFlight(
        key: ValueKey('f_${f.id}'),
        card: f.card,
        from: f.from,
        to: f.to,
        fromWidth: f.fromWidth,
        toWidth: f.toWidth,
        fromAngle: f.fromAngle,
        toAngle: f.toAngle,
        flip: f.flip,
        onDone: () => _landed(f),
      ));
    }

    final rv = _rv;
    if (rv != null) out.add(_revealView(rv));

    final myEm = _emotes[widget.client.pid];
    if (myEm != null) {
      out.add(Positioned(
        left: 24,
        bottom: handH + statusH + 2,
        child: IgnorePointer(child: _emoteBubble(myEm)),
      ));
    }

    out.add(Positioned(
      left: 0,
      right: 0,
      bottom: handH,
      height: statusH,
      child: Center(child: _status(g, myTurn)),
    ));

    final meOut = g.seats.any((s) => s.pid == widget.client.pid && s.out);
    if (widget.client.isLocal && meOut && g.winner == null) {
      out.add(Positioned(
        left: 0,
        right: 0,
        bottom: 0,
        child: Center(child: _speedPicker()),
      ));
    }

    final unoMine = g.unoPid == widget.client.pid;
    final showUno = g.winner == null && g.unoPid != null && (unoMine || !meOut);
    final showPick = myTurn && g.roulette && !_frozen;
    if (showUno || showPick) {
      out.add(Positioned(
        key: const ValueKey('hand_dim'),
        left: 0,
        right: 0,
        bottom: 0,
        height: handH,
        child: const IgnorePointer(
          child: ColoredBox(color: Color(0x80000000)),
        ),
      ));
      out.add(Positioned(
        key: const ValueKey('hand_actions'),
        left: 0,
        right: 0,
        bottom: 0,
        height: handH,
        child: Center(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (showUno)
                  KeyedSubtree(
                    key: ValueKey(unoMine ? 'uno_call' : 'uno_catch'),
                    child: unoMine
                        ? _unoButton('UNO!', 32, widget.client.callUno)
                        : _unoButton(tr('Catch UNO', 'Tangkap UNO'), 24,
                            widget.client.catchUno),
                  ),
                if (showUno && showPick) const SizedBox(height: 8),
                if (showPick) _roulettePicker(),
              ],
            ),
          ),
        ),
      ));
    }
    return out;
  }

  Widget _roulettePicker() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          tr('Choose the roulette color', 'Pilih warna roulette'),
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w900,
            color: Colors.white,
            shadows: [Shadow(color: Colors.black, blurRadius: 4)],
          ),
        ),
        const SizedBox(height: 10),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final k in const ['R', 'Y', 'G', 'B'])
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: GestureDetector(
                  onTap: () {
                    Sfx.instance.play('click');
                    Haptics.medium();
                    widget.client.chooseRoulette(k);
                  },
                  child: Container(
                    width: 54,
                    height: 54,
                    decoration: BoxDecoration(
                      color: colorOf(k),
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 3),
                      boxShadow: const [
                        BoxShadow(color: Colors.black54, blurRadius: 6),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }

  Widget _status(GameView g, bool myTurn) {
    return _statusRow(g, myTurn);
  }

  Widget _speedPicker() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
      child: AnimatedBuilder(
        animation: widget.settings,
        builder: (_, __) => Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              tr('Bot speed', 'Kecepatan bot'),
              style: TextStyle(fontSize: 12, color: Colors.white54),
            ),
            const SizedBox(height: 6),
            SegmentedButton<int>(
              showSelectedIcon: false,
              segments: [
                for (var i = 0; i < AppSettings.speedNames.length; i++)
                  ButtonSegment<int>(
                    value: i,
                    label: Text(AppSettings.speedNames[i]),
                  ),
              ],
              selected: {widget.settings.botSpeed},
              onSelectionChanged: (v) {
                Sfx.instance.play('click');
                widget.settings.setBotSpeed(v.first);
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _statusRow(GameView g, bool myTurn) {
    final c = widget.client;
    final over = g.winner != null;
    final canDraw =
        myTurn && !g.drewThisTurn && !g.roulette && !_frozen && !over;
    final mustPlay = myTurn && g.drewThisTurn && !over;
    final mine = g.seats.where((s) => s.pid == c.pid).toList();
    final score = mine.isEmpty ? 0 : mine.first.score;
    final roundText = tr('Round ${g.round}  ·  $score/$targetScore', 'Ronde ${g.round}  ·  $score/$targetScore');
    String text;
    if (over) {
      text = tr('Game over', 'Permainan selesai');
    } else if (_frozen) {
      text = tr('Drawing roulette cards...', 'Menarik kartu roulette...');
    } else if (g.roulette) {
      text = myTurn
          ? tr('Choose a color!', 'Pilih warna!')
          : tr('${c.nameOf(g.turn)} is choosing a color',
              '${c.nameOf(g.turn)} memilih warna');
    } else if (mustPlay) {
      text = tr('Play the card you just drew', 'Mainkan kartu yang baru ditarik');
    } else if (myTurn) {
      text = tr('Your turn!', 'Giliranmu!');
    } else {
      text = tr("${c.nameOf(g.turn)}'s turn", 'Giliran ${c.nameOf(g.turn)}');
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      child: Row(
        children: [
          if (!c.isLocal)
            IconButton(
              tooltip: tr('Emotes', 'Emote'),
              onPressed: _openEmotes,
              visualDensity: VisualDensity.compact,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
              icon: const Icon(Icons.emoji_emotions_outlined, size: 24),
            ),
          if (c.isLocal)
            IconButton(
              tooltip: tr('Quit', 'Keluar'),
              onPressed: () => Navigator.of(context).maybePop(),
              icon: const Icon(Icons.logout, size: 20),
            ),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  roundText,
                  style: const TextStyle(fontSize: 11, color: Colors.white54),
                ),
                Text(
                  text,
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                    color: myTurn && !over ? nmAccent(context).color : Colors.white70,
                  ),
                ),
                if (!over && g.turnMs > 0 && myTurn && !_frozen) ...[
                  const SizedBox(height: 4),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 190),
                    child: Row(
                      children: [
                        Icon(
                          Icons.schedule,
                          size: 14,
                          color: myTurn ? nmAccent(context).color : Colors.white54,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: _TurnBar(
                            key: ValueKey('turn_${g.turnSeq}'),
                            leftMs: g.turnLeft,
                            totalMs: g.turnMs,
                            mine: myTurn,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (canDraw)
            OutlinedButton(
              onPressed: c.draw,
              style: OutlinedButton.styleFrom(
                foregroundColor: nmAccent(context).color,
                side: BorderSide(color: nmAccent(context).color),
                shape: const StadiumBorder(),
                minimumSize: const Size(0, 32),
                padding: const EdgeInsets.symmetric(horizontal: 14),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                visualDensity: VisualDensity.compact,
                textStyle: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
              child: Text(g.pending > 0 ? tr('Draw ${g.pending}', 'Tarik ${g.pending}') : tr('Draw', 'Tarik')),
            ),
        ],
      ),
    );
  }

  Widget _scoreRow(Seat s, int gain) {
    final c = widget.client;
    final ratio = (s.score / targetScore).clamp(0.0, 1.0).toDouble();
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  c.nameOf(s.pid),
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
              if (gain > 0)
                Text(
                  '+$gain  ',
                  style: TextStyle(
                    color: nmAccent(context).color,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              Text(
                '${s.score}',
                style: const TextStyle(fontWeight: FontWeight.w900),
              ),
            ],
          ),
          const SizedBox(height: 4),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: ratio,
              minHeight: 6,
              backgroundColor: Colors.white12,
            ),
          ),
        ],
      ),
    );
  }

  Widget _winner(GameView g) {
    final c = widget.client;
    final id = g.winner!;
    final me = id == c.pid;
    final over = g.matchWinner != null;
    final rows = [...g.seats]..sort((a, b) => b.score.compareTo(a.score));
    final String title;
    if (over) {
      title = me
          ? tr('You won the match!', 'Kamu memenangkan pertandingan!')
          : tr('${c.nameOf(id)} won the match!', '${c.nameOf(id)} memenangkan pertandingan!');
    } else {
      title = me
          ? tr('You won round ${g.round}!', 'Kamu menang ronde ${g.round}!')
          : tr('${c.nameOf(id)} won round ${g.round}!', '${c.nameOf(id)} menang ronde ${g.round}!');
    }
    final label = c.isLocal
        ? (over ? tr('New match', 'Pertandingan baru') : tr('Next round', 'Ronde berikutnya'))
        : tr('Back to lobby', 'Kembali ke lobi');
    return Positioned.fill(
      child: Container(
        color: Colors.black87,
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 360),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    title,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    tr('+${g.gain} points for ${c.nameOf(id)}', '+${g.gain} poin untuk ${c.nameOf(id)}'),
                    textAlign: TextAlign.center,
                    style: TextStyle(color: nmAccent(context).color),
                  ),
                  const SizedBox(height: 20),
                  for (final s in rows) _scoreRow(s, s.pid == id ? g.gain : 0),
                  Text(
                    tr('Target $targetScore points', 'Target $targetScore poin'),
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 12, color: Colors.white54),
                  ),
                  const SizedBox(height: 20),
                  FilledButton(
                    onPressed: c.playAgain,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      child: Text(label),
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: c.leave,
                    child: Text(c.isLocal ? tr('Main menu', 'Menu utama') : tr('Quit', 'Keluar')),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.client;
    final g = c.state!;
    final myTurn = g.turn == c.pid && g.winner == null;
    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, box) {
            _boxW = box.maxWidth;
            _boxH = box.maxHeight;
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (!mounted) return;
              final m = _measure(_pileKey);
              if (m != null) _pileC = m.center;
            });
            return Stack(
              key: _stackKey,
              children: [
                ..._scene(g, myTurn, box.maxWidth, box.maxHeight),
                if (g.winner != null) _winner(g),
              ],
            );
          },
        ),
      ),
    );
  }
}
