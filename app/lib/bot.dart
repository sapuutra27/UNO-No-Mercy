import 'dart:math';

import 'engine.dart';
import 'models.dart';

enum BotLevel { easy, normal, hard, veryHard, noMercy }

class BotProfile {
  final String label;
  final String info;
  final double mistake;
  final double noise;
  final double stackFail;
  final double catchUno;
  final double callUno;
  final int threatLimit;
  final double swapWeight;
  final double wildHold;
  final double knockout;
  final double attack;
  final bool randomColor;
  final bool randomTarget;

  const BotProfile({
    required this.label,
    required this.info,
    required this.mistake,
    required this.noise,
    required this.stackFail,
    required this.catchUno,
    required this.callUno,
    required this.threatLimit,
    required this.swapWeight,
    required this.wildHold,
    required this.knockout,
    required this.attack,
    this.randomColor = false,
    this.randomTarget = false,
  });
}

const Map<BotLevel, BotProfile> botProfiles = {
  BotLevel.easy: BotProfile(
    label: 'Easy',
    info: 'Bot sering salah pilih kartu, kadang lupa menumpuk +, dan jarang menangkap UNO.',
    mistake: 0.45,
    noise: 2.5,
    stackFail: 0.25,
    catchUno: 0.25,
    callUno: 0.55,
    threatLimit: 1,
    swapWeight: 0.4,
    wildHold: 0.0,
    knockout: 0.0,
    attack: 0.0,
    randomColor: true,
    randomTarget: true,
  ),
  BotLevel.normal: BotProfile(
    label: 'Normal',
    info: 'Bot bermain seimbang dengan strategi dasar.',
    mistake: 0.0,
    noise: 0.8,
    stackFail: 0.0,
    catchUno: 0.7,
    callUno: 0.85,
    threatLimit: 2,
    swapWeight: 1.2,
    wildHold: -5.0,
    knockout: 0.0,
    attack: 0.0,
  ),
  BotLevel.hard: BotProfile(
    label: 'Hard',
    info: 'Bot hampir tidak pernah salah, pintar menyimpan kartu wild, dan sigap menangkap UNO.',
    mistake: 0.04,
    noise: 0.5,
    stackFail: 0.0,
    catchUno: 0.85,
    callUno: 0.95,
    threatLimit: 3,
    swapWeight: 1.8,
    wildHold: -6.0,
    knockout: 6.0,
    attack: 0.1,
  ),
  BotLevel.veryHard: BotProfile(
    label: 'Very Hard',
    info: 'Bot membaca jumlah kartu lawan dan mengincar pemain yang hampir gugur.',
    mistake: 0.0,
    noise: 0.2,
    stackFail: 0.0,
    catchUno: 0.95,
    callUno: 1.0,
    threatLimit: 3,
    swapWeight: 2.2,
    wildHold: -7.0,
    knockout: 10.0,
    attack: 0.2,
  ),
  BotLevel.noMercy: BotProfile(
    label: 'No Mercy',
    info: 'Tanpa ampun. Bot menyerang pemain berikutnya sekuat mungkin, selalu menangkap UNO, dan tidak pernah salah langkah.',
    mistake: 0.0,
    noise: 0.0,
    stackFail: 0.0,
    catchUno: 1.0,
    callUno: 1.0,
    threatLimit: 4,
    swapWeight: 2.6,
    wildHold: -7.0,
    knockout: 16.0,
    attack: 0.35,
  ),
};

class BotAction {
  final String kind;
  final UnoCard? card;
  final String? color;
  final String? target;

  const BotAction(this.kind, {this.card, this.color, this.target});
}

class BotBrain {
  final Random rng;
  final BotLevel level;

  BotBrain(this.rng, [this.level = BotLevel.normal]);

  BotProfile get p => botProfiles[level]!;

  BotAction decide(GameView v, String me) {
    if (v.roulette) {
      return BotAction('roulette', color: _pickColor(v.hand, v.top));
    }
    final playable = v.hand.where((c) => v.playable.contains(c.id)).toList();
    if (playable.isEmpty) {
      return BotAction(v.drewThisTurn ? 'pass' : 'draw');
    }
    if (v.pending > 0 && !v.drewThisTurn && rng.nextDouble() < p.stackFail) {
      return const BotAction('draw');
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
    if (rng.nextDouble() < p.mistake) {
      best = playable[rng.nextInt(playable.length)];
    } else {
      var bestScore = -1e9;
      for (final c in playable) {
        final sc = _score(c, v, me, minOpp) + rng.nextDouble() * p.noise;
        if (sc > bestScore) {
          bestScore = sc;
          best = c;
        }
      }
    }

    String? color;
    if (best.isWild) color = _pickColor(v.hand, best);
    String? target;
    if (best.isSeven) {
      target = (p.randomTarget && others.isNotEmpty)
          ? others[rng.nextInt(others.length)].pid
          : weakest;
    }
    return BotAction('play', card: best, color: color, target: target);
  }

  int _colorCount(List<UnoCard> hand, String color) {
    var n = 0;
    for (final c in hand) {
      if (c.color == color) n++;
    }
    return n;
  }

  int _nextCount(GameView v, String me, UnoCard c) {
    final n = v.seats.length;
    final start = v.seats.indexWhere((s) => s.pid == me);
    if (start < 0 || n < 2) return 0;
    var dir = v.dir;
    if (c.type == 'reverse' || c.type == 'wrev4') dir = -dir;
    for (var step = 1; step < n; step++) {
      final s = v.seats[(start + dir * step) % n];
      if (!s.out) return s.count;
    }
    return 0;
  }

  double _attackBonus(UnoCard c, GameView v, String me) {
    final value = drawValue[c.type] ?? 0;
    if (value <= 0 || (p.knockout <= 0 && p.attack <= 0)) return 0.0;
    final nextCnt = _nextCount(v, me, c);
    var b = nextCnt * p.attack;
    if (nextCnt + v.pending + value >= mercyLimit) b += p.knockout;
    return b;
  }

  double _score(UnoCard c, GameView v, String me, int minOpp) {
    final mine = v.hand.length;
    final threat = minOpp <= p.threatLimit;
    final bonus = threat ? 4.0 : 0.0;

    if (v.pending > 0) {
      return 20.0 - (drawValue[c.type] ?? 0) * 0.5 + _attackBonus(c, v, me);
    }

    var s = 0.0;
    switch (c.type) {
      case 'num':
        if (c.value == 7) {
          s = 1.0 + ((mine - 1) - minOpp) * p.swapWeight;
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
    s += _attackBonus(c, v, me);
    if (!c.isWild) {
      s += _colorCount(v.hand, c.color) * 0.2;
    } else if (!threat && mine > 3) {
      s += p.wildHold;
    }
    if (mine >= 18 && c.type == 'discardall') s += 6.0;
    return s;
  }

  String _pickColor(List<UnoCard> hand, UnoCard played) {
    if (p.randomColor) return unoColors[rng.nextInt(unoColors.length)];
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
