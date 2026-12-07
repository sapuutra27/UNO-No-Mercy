import 'dart:async';

import 'package:flutter/material.dart';

import '../models.dart';
import '../session.dart';
import '../settings.dart';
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

  Widget _opponents(GameView g) {
    final c = widget.client;
    final others = g.seats.where((s) => s.pid != c.pid).toList();
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        alignment: WrapAlignment.center,
        children: others.map((s) {
          final active = g.turn == s.pid && g.winner == null;
          return Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: s.out ? const Color(0xFF2A2B30) : const Color(0xFF1D1F26),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: active ? Colors.amber : Colors.white12,
                width: active ? 2 : 1,
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  c.nameOf(s.pid),
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: s.out ? Colors.white38 : Colors.white,
                  ),
                ),
                Text(
                  s.out ? 'GUGUR' : '${s.count} kartu',
                  style: TextStyle(
                    fontSize: 12,
                    color: (!s.out && s.count >= 20)
                        ? Colors.redAccent
                        : Colors.white70,
                  ),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _center(GameView g, bool myTurn) {
    final canDraw = myTurn && !g.drewThisTurn && g.winner == null;
    final sc = widget.settings.cardScale;
    return Center(
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (g.pending > 0)
              Container(
                margin: const EdgeInsets.only(bottom: 14),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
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
                      UnoCardView(faceDown: true, width: 78 * sc),
                      const SizedBox(height: 6),
                      Text(
                        '${g.drawCount}',
                        style: const TextStyle(color: Colors.white60),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 28),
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
                  child: UnoCardView(card: g.top, width: 96 * sc),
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
    );
  }

  Widget _status(GameView g, bool myTurn) {
    final c = widget.client;
    final over = g.winner != null;
    final canDraw = myTurn && !g.drewThisTurn && !over;
    final canPass = myTurn && g.drewThisTurn && !over;
    String text;
    if (over) {
      text = 'Permainan selesai';
    } else if (canPass) {
      text = 'Mainkan kartu yang ditarik, atau lewati';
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
          if (canDraw)
            FilledButton(
              onPressed: c.draw,
              child: Text(g.pending > 0 ? 'Tarik ${g.pending}' : 'Tarik'),
            ),
          if (canPass)
            OutlinedButton(onPressed: c.pass, child: const Text('Lewati')),
        ],
      ),
    );
  }

  Widget _hand(GameView g, bool myTurn) {
    final hand = [...g.hand];
    if (widget.settings.autoSort) hand.sort(_cmp);
    final w = 72 * widget.settings.cardScale;
    return SizedBox(
      height: w * 1.5 + 26,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        itemCount: hand.length,
        itemBuilder: (context, i) {
          final card = hand[i];
          final ok = myTurn && g.playable.contains(card.id);
          return Padding(
            padding: EdgeInsets.only(right: 6, top: ok ? 0 : 14),
            child: GestureDetector(
              onTap: () => _tapCard(card),
              child: Opacity(
                opacity: (myTurn && !ok) ? 0.45 : 1,
                child: UnoCardView(card: card, width: w),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _winner(GameView g) {
    final c = widget.client;
    final me = g.winner == c.pid;
    return Positioned.fill(
      child: Container(
        color: Colors.black87,
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                me ? 'Kamu menang!' : '${c.nameOf(g.winner!)} menang!',
                style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 24),
              FilledButton(
                onPressed: c.playAgain,
                child: Text(c.isLocal ? 'Main lagi' : 'Kembali ke lobi'),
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
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.client;
    final g = c.state!;
    final myTurn = g.turn == c.pid && g.winner == null;
    return Scaffold(
      body: SafeArea(
        child: Stack(
          children: [
            Column(
              children: [
                _opponents(g),
                Expanded(child: _center(g, myTurn)),
                _status(g, myTurn),
                _hand(g, myTurn),
              ],
            ),
            if (g.winner != null) _winner(g),
          ],
        ),
      ),
    );
  }
}
