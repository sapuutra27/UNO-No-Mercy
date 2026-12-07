import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import '../engine.dart' show targetScore;
import '../models.dart';
import '../session.dart';
import '../settings.dart';
import '../widgets/fly_card.dart';
import '../widgets/seat_layout.dart';
import '../widgets/uno_card.dart';

class TableScreen extends StatefulWidget {
  final GameSession client;
  final AppSettings settings;

  const TableScreen({super.key, required this.client, required this.settings});

  @override
  State<TableScreen> createState() => _TableScreenState();
}

class _TableScreenState extends State<TableScreen> {
  static const String _order = 'RYGBW';
  StreamSubscription<String>? _sub;

  @override
  void initState() {
    super.initState();
    _sub = widget.client.toasts.listen((text) {
      if (!mounted) return;
      final messenger = ScaffoldMessenger.of(context);
      messenger.hideCurrentSnackBar();
      messenger.showSnackBar(
        SnackBar(content: Text(text), duration: const Duration(seconds: 2)),
      );
    });
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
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
        title: const Text('Pilih warna'),
        content: Wrap(
          spacing: 12,
          runSpacing: 12,
          children: ['R', 'Y', 'G', 'B'].map((k) {
            return GestureDetector(
              onTap: () => Navigator.of(ctx).pop(k),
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
        title: const Text('Tukar kartu dengan siapa?'),
        children: others.map((s) {
          return SimpleDialogOption(
            onPressed: () => Navigator.of(ctx).pop(s.pid),
            child: Text('${c.nameOf(s.pid)} (${s.count} kartu)'),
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

  Widget _chip(Seat s, bool active) {
    final c = widget.client;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: s.out ? const Color(0xFF2A2B30) : const Color(0xFF1D1F26),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: active ? Colors.amber : Colors.white12,
          width: active ? 2 : 1,
        ),
        boxShadow: active
            ? const [BoxShadow(color: Color(0x73FFC107), blurRadius: 12)]
            : null,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            c.nameOf(s.pid),
            style: TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 13,
              color: s.out ? Colors.white38 : Colors.white,
            ),
          ),
          Text(
            s.out ? 'GUGUR' : '${s.count} kartu',
            style: TextStyle(
              fontSize: 11,
              color: (!s.out && s.count >= 20)
                  ? Colors.redAccent
                  : Colors.white70,
            ),
          ),
        ],
      ),
    );
  }

  Widget _centerBlock(
      GameView g, bool myTurn, double csc, double cy, double w) {
    final canDraw = myTurn && !g.drewThisTurn && g.winner == null;
    return Positioned(
      left: 0,
      right: 0,
      top: cy - 170,
      height: 340,
      child: Center(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (g.pending > 0)
                Container(
                  margin: const EdgeInsets.only(bottom: 14),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(
                    color: const Color(0xFFB71C1C),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    'Tumpukan +${g.pending}',
                    style: const TextStyle(
                      fontWeight: FontWeight.w900,
                      fontSize: 18,
                    ),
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
                        UnoCardView(faceDown: true, width: 78 * csc),
                        const SizedBox(height: 6),
                        Text(
                          '${g.drawCount}',
                          style: const TextStyle(color: Colors.white60),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(width: 24 * csc),
                  Container(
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
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 320),
                      transitionBuilder: (child, anim) => FadeTransition(
                        opacity: anim,
                        child: ScaleTransition(
                          scale: Tween<double>(begin: 1.25, end: 1).animate(
                            CurvedAnimation(
                                parent: anim, curve: Curves.easeOutCubic),
                          ),
                          child: child,
                        ),
                      ),
                      child: UnoCardView(
                        key: ValueKey('top_${g.top.id}'),
                        card: g.top,
                        width: 96 * csc,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(g.dir == 1 ? Icons.rotate_right : Icons.rotate_left,
                      size: 20),
                  const SizedBox(width: 6),
                  Text('Warna: ${colorName(g.color)}'),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _scene(GameView g, bool myTurn, double w, double h) {
    final sc = widget.settings.cardScale;
    final base = 72 * sc;
    const statusH = 52.0;
    const raise = 12.0;
    final reserve = base * 1.5 * 1.42 + raise + 6;
    final tableH = max(240.0, h - reserve - statusH);
    final csc = min(sc, (w - 160) / 198).clamp(0.55, 1.3).toDouble();
    final cy = tableH * 0.58;
    final tw = 198 * csc;
    final pile = Offset(w / 2 - tw / 2 + 39 * csc, cy - 10);
    final block = Rect.fromCenter(
      center: Offset(w / 2, cy),
      width: tw + 16,
      height: 144 * csc + 44,
    );
    final others = _others(g);
    final slots = SeatLayout.compute(w, tableH, others.length, block);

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

    final out = <Widget>[_centerBlock(g, myTurn, csc, cy, w)];

    for (var i = 0; i < others.length && i < slots.length; i++) {
      final s = others[i];
      final slot = slots[i];
      final cnt = s.out ? 0 : s.count;
      final order = [for (var k = 0; k < cnt; k++) k];
      if (slot.topFirst) order.sort((a, b) => b.compareTo(a));
      for (final k in order) {
        out.add(FlyCard(
          key: ValueKey('o_${s.pid}_$k'),
          from: pile,
          to: slot.cardCenter(k, cnt),
          width: slot.cardWidth,
          angle: slot.angle,
          child: UnoCardView(faceDown: true, width: slot.cardWidth),
        ));
      }
    }

    for (var i = 0; i < others.length && i < slots.length; i++) {
      final s = others[i];
      final active = g.turn == s.pid && g.winner == null;
      out.add(Positioned(
        left: slots[i].chip.dx,
        top: slots[i].chip.dy,
        child: FractionalTranslation(
          translation: const Offset(-0.5, -0.5),
          child: _chip(s, active),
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
      out.add(FlyCard(
        key: ValueKey('h_${card.id}'),
        from: pile,
        to: Offset(x, y),
        width: cw,
        angle: 0,
        child: GestureDetector(
          onTap: () => _tapCard(card),
          child: Opacity(
            opacity: (myTurn && !ok) ? 0.45 : 1,
            child: UnoCardView(card: card, width: cw, showIndex: true),
          ),
        ),
      ));
    }

    final mine = g.seats.where((s) => s.pid == widget.client.pid).toList();
    out.add(Positioned(
      left: 12,
      top: 6,
      child: Text(
        mine.isEmpty
            ? 'Ronde ${g.round}'
            : 'Ronde ${g.round}  ·  Skor ${mine.first.score}/$targetScore',
        style: const TextStyle(fontSize: 11, color: Colors.white54),
      ),
    ));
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
    final over = g.winner != null;
    final canDraw = myTurn && !g.drewThisTurn && !over;
    final mustPlay = myTurn && g.drewThisTurn && !over;
    final mine = g.seats.where((s) => s.pid == c.pid).toList();
    final amOut = mine.isNotEmpty && mine.first.out;
    final unoMine = !over && g.unoPid != null && g.unoPid == c.pid;
    final canCatch = !over && !amOut && g.unoPid != null && g.unoPid != c.pid;
    String text;
    if (over) {
      text = 'Permainan selesai';
    } else if (mustPlay) {
      text = 'Mainkan kartu yang baru ditarik';
    } else if (myTurn) {
      text = 'Giliranmu!';
    } else {
      text = 'Giliran ${c.nameOf(g.turn)}';
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      child: Row(
        children: [
          if (c.isLocal)
            IconButton(
              tooltip: 'Keluar',
              onPressed: () => Navigator.of(context).maybePop(),
              icon: const Icon(Icons.logout, size: 20),
            ),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 15,
                color: myTurn && !over ? Colors.amber : Colors.white70,
              ),
            ),
          ),
          if (unoMine) ...[
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFFE53935),
              ),
              onPressed: c.callUno,
              child: const Text('UNO!'),
            ),
            const SizedBox(width: 8),
          ],
          if (canCatch) ...[
            OutlinedButton(
              onPressed: c.catchUno,
              child: const Text('Tangkap UNO'),
            ),
            const SizedBox(width: 8),
          ],
          if (canDraw)
            FilledButton(
              onPressed: c.draw,
              child: Text(g.pending > 0 ? 'Tarik ${g.pending}' : 'Tarik'),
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
                  style: const TextStyle(
                    color: Colors.amber,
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
          ? 'Kamu memenangkan pertandingan!'
          : '${c.nameOf(id)} memenangkan pertandingan!';
    } else {
      title = me
          ? 'Kamu menang ronde ${g.round}!'
          : '${c.nameOf(id)} menang ronde ${g.round}!';
    }
    final label = c.isLocal
        ? (over ? 'Pertandingan baru' : 'Ronde berikutnya')
        : 'Kembali ke lobi';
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
                    '+${g.gain} poin untuk ${c.nameOf(id)}',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.amber),
                  ),
                  const SizedBox(height: 20),
                  for (final s in rows) _scoreRow(s, s.pid == id ? g.gain : 0),
                  Text(
                    'Target $targetScore poin',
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
                    child: Text(c.isLocal ? 'Menu utama' : 'Keluar'),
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
            return Stack(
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
