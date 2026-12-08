import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import '../audio.dart';
import '../engine.dart' show targetScore;
import '../models.dart';
import '../session.dart';
import '../settings.dart';
import '../widgets/bot_face.dart';
import '../widgets/fly_card.dart';
import '../widgets/nm_ui.dart' show nmAccent;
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

class _SpinIcon extends StatefulWidget {
  final bool clockwise;

  const _SpinIcon({required this.clockwise});

  @override
  State<_SpinIcon> createState() => _SpinIconState();
}

class _SpinIconState extends State<_SpinIcon>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1800),
  )..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final turns = widget.clockwise
        ? _c
        : Tween<double>(begin: 1, end: 0).animate(_c);
    return RotationTransition(
      turns: turns,
      child: Icon(
        widget.clockwise ? Icons.rotate_right : Icons.rotate_left,
        size: 20,
      ),
    );
  }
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
  int _lowSeq = -1;

  @override
  void initState() {
    super.initState();
    _prev = widget.client.state;
    widget.client.addListener(_onState);
    _sub = widget.client.toasts.listen(_pushNotice);
    Sfx.instance.setInGame(true);
    final first = _prev;
    if (first != null) _dealSound(first);
    _armLow(first);
  }

  int _freshCount(GameView g) {
    var n = 0;
    for (final s in _others(g)) {
      final cnt = s.out ? 0 : s.count;
      for (var k = 0; k < cnt; k++) {
        if (!_seen.contains('o_${s.pid}_$k')) n++;
      }
    }
    for (final c in g.hand) {
      if (!_seen.contains('h_${c.id}')) n++;
    }
    return n;
  }

  void _dealSound(GameView g) {
    Sfx.instance.dealTicks(_freshCount(g));
  }

  void _armLow(GameView? g) {
    final me = widget.client.pid;
    if (g == null || g.winner != null || g.turn != me || g.turnMs <= 0) {
      _lowTimer?.cancel();
      _lowTimer = null;
      _lowSeq = -1;
      return;
    }
    if (_lowSeq == g.turnSeq) return;
    _lowTimer?.cancel();
    _lowSeq = g.turnSeq;
    final wait = g.turnLeft - (g.turnMs * 0.3).round();
    final seq = g.turnSeq;
    _lowTimer = Timer(Duration(milliseconds: wait < 0 ? 0 : wait), () {
      if (!mounted) return;
      final cur = widget.client.state;
      if (cur == null || cur.winner != null || cur.turnSeq != seq) return;
      Sfx.instance.play('timer_low');
    });
  }

  void _sound(GameView p, GameView g) {
    final a = Sfx.instance;
    final me = widget.client.pid;
    if (g.round != p.round) {
      _dealSound(g);
      return;
    }
    if (g.winner != null && p.winner == null) {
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
    } else {
      var drew = g.hand.length > p.hand.length;
      if (!drew) {
        for (final s in g.seats) {
          if (s.pid == me) continue;
          final i = p.seats.indexWhere((x) => x.pid == s.pid);
          if (i >= 0 && s.count > p.seats[i].count) {
            drew = true;
            break;
          }
        }
      }
      if (drew) a.play('card_draw');
    }
    if (g.unoPid != null && g.unoPid != p.unoPid) a.play('uno');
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

  void _resetFx() {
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
    _armLow(g);
    if (g == null || p == null) return;
    _sound(p, g);
    if (g.round != p.round || (p.winner != null && g.winner == null)) {
      setState(_resetFx);
      return;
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
    if (g.turn != c.pid || !g.playable.contains(card.id)) return;
    String? color;
    String? target;
    if (card.isWild) {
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
    final showBar = active && g.turnMs > 0 && !s.out;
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
          child: s.out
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
      ],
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
    final canDraw = myTurn && !g.drewThisTurn && g.winner == null;
    return Positioned(
      left: 0,
      right: 0,
      top: top,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            height: rowH,
            child: Row(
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
          ),
          const SizedBox(height: 26),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _SpinIcon(clockwise: g.dir == 1),
              const SizedBox(width: 6),
              Text(tr('Color: ${colorName(g.color)}', 'Warna: ${colorName(g.color)}')),
            ],
          ),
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

    final hand = [...g.hand];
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
      final cnt = s.out ? 0 : s.count;
      _seatPos[s.pid] = _SeatPos(slot, cnt);
      final order = [for (var k = 0; k < cnt; k++) k];
      final sper = slot.perRow(cnt);
      order.sort((a, b) {
        final ra = a ~/ sper;
        final rb = b ~/ sper;
        if (ra != rb) return ra - rb;
        return slot.topFirst ? b.compareTo(a) : a.compareTo(b);
      });
      for (final k in order) {
        final fk = 'o_${s.pid}_$k';
        out.add(FlyCard(
          key: ValueKey(fk),
          delay: delayFor(fk),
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
      final cp = slots[i].chipAt(s.out ? 0 : s.count);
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
      final ok = myTurn && g.playable.contains(card.id);
      final y = h - 6 - ch / 2 - (rows - 1 - row) * ry - (ok ? raise : 0);
      _handPos[card.id] = _HandPos(Offset(x, y), cw);
      final hk = 'h_${card.id}';
      out.add(FlyCard(
        key: ValueKey(hk),
        delay: delayFor(hk),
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

    out.add(Positioned(
      left: 0,
      right: 0,
      bottom: handH,
      height: statusH,
      child: Center(child: _status(g, myTurn)),
    ));
    return out;
  }

  Widget _status(GameView g, bool myTurn) {
    final c = widget.client;
    final out = g.seats.any((s) => s.pid == c.pid && s.out);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _statusRow(g, myTurn),
        if (c.isLocal && out && g.winner == null) _speedPicker(),
      ],
    );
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
    final canDraw = myTurn && !g.drewThisTurn && !over;
    final mustPlay = myTurn && g.drewThisTurn && !over;
    final mine = g.seats.where((s) => s.pid == c.pid).toList();
    final amOut = mine.isNotEmpty && mine.first.out;
    final unoMine = !over && g.unoPid != null && g.unoPid == c.pid;
    final canCatch = !over && !amOut && g.unoPid != null && g.unoPid != c.pid;
    final score = mine.isEmpty ? 0 : mine.first.score;
    final roundText = tr('Round ${g.round}  ·  $score/$targetScore', 'Ronde ${g.round}  ·  $score/$targetScore');
    String text;
    if (over) {
      text = tr('Game over', 'Permainan selesai');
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
                if (!over && g.turnMs > 0 && myTurn) ...[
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
          if (unoMine) ...[
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFFE53935),
              ),
              onPressed: () {
                Sfx.instance.play('click');
                c.callUno();
              },
              child: const Text('UNO!'),
            ),
            const SizedBox(width: 8),
          ],
          if (canCatch) ...[
            OutlinedButton(
              onPressed: () {
                Sfx.instance.play('click');
                c.catchUno();
              },
              child: Text(tr('Catch UNO', 'Tangkap UNO')),
            ),
            const SizedBox(width: 8),
          ],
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
