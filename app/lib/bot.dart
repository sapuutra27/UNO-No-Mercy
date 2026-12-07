import 'dart:math';

import 'engine.dart';
import 'models.dart';

class BotAction {
  final String kind;
  final UnoCard? card;
  final String? color;
  final String? target;

  const BotAction(this.kind, {this.card, this.color, this.target});
}

class BotBrain {
  final Random rng;

  BotBrain(this.rng);

  BotAction decide(GameView v, String me) {
    final playable = v.hand.where((c) => v.playable.contains(c.id)).toList();
    if (playable.isEmpty) {
      return BotAction(v.drewThisTurn ? 'pass' : 'draw');
    }
    final others = v.seats.where((s) => s.pid != me && !s.out).toList();
    var minOpp = 99;
    String? weakest;
    for (final s in others) {
      if (s.count < minOpp) {
        minOpp = s.count;
        weakest = s.pid;
      }
    }

    UnoCard best = playable.first;
    var bestScore = -1e9;
    for (final c in playable) {
      final sc = _score(c, v, minOpp) + rng.nextDouble() * 0.8;
      if (sc > bestScore) {
        bestScore = sc;
        best = c;
      }
    }

    String? color;
    if (best.isWild) color = _pickColor(v.hand, best);
    String? target;
    if (best.isSeven) target = weakest;
    return BotAction('play', card: best, color: color, target: target);
  }

  int _colorCount(List<UnoCard> hand, String color) {
    var n = 0;
    for (final c in hand) {
      if (c.color == color) n++;
    }
    return n;
  }

  double _score(UnoCard c, GameView v, int minOpp) {
    final mine = v.hand.length;
    final threat = minOpp <= 2;
    final bonus = threat ? 4.0 : 0.0;

    if (v.pending > 0) {
      return 20.0 - (drawValue[c.type] ?? 0) * 0.5;
    }

    var s = 0.0;
    switch (c.type) {
      case 'num':
        if (c.value == 7) {
          s = 1.0 + ((mine - 1) - minOpp) * 1.2;
        } else if (c.value == 0) {
          s = 1.0;
        } else {
          s = 1.0 + c.value * 0.1;
        }
        break;
      case 'skip':
        s = 4.0 + bonus;
        break;
      case 'skipall':
        s = 5.0 + bonus;
        break;
      case 'reverse':
        s = 3.0;
        break;
      case 'draw2':
        s = 5.0 + bonus;
        break;
      case 'draw4':
        s = 6.0 + bonus;
        break;
      case 'discardall':
        s = 3.0 + _colorCount(v.hand, c.color) * 1.5;
        break;
      case 'roulette':
        s = 6.0 + bonus;
        break;
      case 'wrev4':
        s = 7.0 + bonus;
        break;
      case 'wdraw6':
        s = 8.0 + bonus;
        break;
      case 'wdraw10':
        s = 9.0 + bonus;
        break;
    }
    if (!c.isWild) {
      s += _colorCount(v.hand, c.color) * 0.2;
    } else if (!threat && mine > 3) {
      s -= 5.0;
    }
    if (mine >= 18 && c.type == 'discardall') s += 6.0;
    return s;
  }

  String _pickColor(List<UnoCard> hand, UnoCard played) {
    final counts = <String, int>{for (final k in unoColors) k: 0};
    for (final c in hand) {
      if (c.id == played.id || c.isWild) continue;
      counts[c.color] = (counts[c.color] ?? 0) + 1;
    }
    var bestN = 0;
    for (final n in counts.values) {
      if (n > bestN) bestN = n;
    }
    if (bestN == 0) return unoColors[rng.nextInt(unoColors.length)];
    final top = unoColors.where((k) => counts[k] == bestN).toList();
    return top[rng.nextInt(top.length)];
  }
}
