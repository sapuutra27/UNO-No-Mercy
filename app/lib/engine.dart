import 'dart:math';

import 'models.dart';

const List<String> unoColors = ['R', 'Y', 'G', 'B'];
const int mercyLimit = 25;
const int handSize = 7;
const int numberCopies = 2;
const int targetScore = 1000;
const int mercyBonus = 250;
const int turnLimitMs = 20000;
const int revealFlyMs = 430;
const int revealGapMs = 160;
const int revealLeadMs = 700;

int revealShowMs(int n) => n <= 4 ? 640 : (n <= 8 ? 440 : 260);

const int revealSlackMs = 250;

int revealTotalMs(int n) =>
    revealLeadMs +
    n * (2 * (revealFlyMs + 30) + revealShowMs(n) + revealGapMs) +
    revealSlackMs;

int cardPoints(UnoCard c) {
  if (c.type == 'num') return c.value;
  if (c.isWild) return 50;
  return 20;
}

const Map<String, int> drawValue = {
  'draw2': 3,
  'draw4': 4,
  'wrev4': 4,
  'wdraw6': 6,
  'wdraw10': 10,
};

const Map<String, int> perColorCounts = {
  'skip': 3,
  'skipall': 2,
  'reverse': 3,
  'draw2': 3,
  'draw4': 2,
  'discardall': 3,
};

const Map<String, int> wildCounts = {
  'wrev4': 8,
  'wdraw6': 4,
  'wdraw10': 4,
  'roulette': 8,
};

class EnginePlayer {
  final String id;
  List<UnoCard> hand = [];
  bool out = false;

  EnginePlayer(this.id);
}

class UnoEngine {
  final Random rng;
  final List<EnginePlayer> players;
  List<UnoCard> drawPile;
  List<UnoCard> discard = [];
  int turn = 0;
  int dir = 1;
  String color = 'R';
  int pending = 0;
  int pendingMin = 0;
  bool drewThisTurn = false;
  bool roulette = false;
  String? winner;
  String? matchWinner;
  String? unoRisk;
  int? drawnId;
  int roundGain = 0;
  List<UnoCard> revealCards = <UnoCard>[];
  String? revealTo;
  int turnSeq = 0;
  DateTime _deadline = DateTime.now();
  DateTime _pauseUntil = DateTime.now();
  final int round;
  final Map<String, int> scores;
  final List<Map<String, dynamic>> events = [];

  UnoEngine(
    List<String> ids,
    Random random, {
    Map<String, int>? carry,
    this.round = 1,
  })  : rng = random,
        players = ids.map((id) => EnginePlayer(id)).toList(),
        scores = {for (final id in ids) id: carry?[id] ?? 0},
        drawPile = _shuffled(buildDeck(), random) {
    for (var i = 0; i < handSize; i++) {
      for (final p in players) {
        _drawCards(p, 1);
      }
    }
    var first = drawPile.removeLast();
    while (first.type != 'num') {
      drawPile.insert(0, first);
      first = drawPile.removeLast();
    }
    discard.add(first);
    color = first.color;
    _restartTimer();
  }

  void _restartTimer() {
    turnSeq++;
    _deadline = DateTime.now().add(const Duration(milliseconds: turnLimitMs));
  }

  int get turnLeftMs {
    if (winner != null) return 0;
    final d = _deadline.difference(DateTime.now()).inMilliseconds;
    if (d < 0) return 0;
    return d > turnLimitMs ? turnLimitMs : d;
  }

  int get pauseLeftMs {
    if (winner != null) return 0;
    final d = _pauseUntil.difference(DateTime.now()).inMilliseconds;
    return d < 0 ? 0 : d;
  }

  void _pause(int ms) {
    _pauseUntil = DateTime.now().add(Duration(milliseconds: ms));
    _deadline = _pauseUntil.add(const Duration(milliseconds: turnLimitMs));
  }

  static List<UnoCard> buildDeck() {
    final deck = <UnoCard>[];
    var id = 0;
    for (final c in unoColors) {
      for (var v = 0; v <= 9; v++) {
        for (var i = 0; i < numberCopies; i++) {
          deck.add(UnoCard(id: id++, color: c, type: 'num', value: v));
        }
      }
      perColorCounts.forEach((type, count) {
        for (var i = 0; i < count; i++) {
          deck.add(UnoCard(id: id++, color: c, type: type, value: -1));
        }
      });
    }
    wildCounts.forEach((type, count) {
      for (var i = 0; i < count; i++) {
        deck.add(UnoCard(id: id++, color: 'W', type: type, value: -1));
      }
    });
    return deck;
  }

  static List<UnoCard> _shuffled(List<UnoCard> a, Random r) {
    for (var i = a.length - 1; i > 0; i--) {
      final j = r.nextInt(i + 1);
      final t = a[i];
      a[i] = a[j];
      a[j] = t;
    }
    return a;
  }

  UnoCard get topCard => discard.last;

  List<EnginePlayer> get active => players.where((p) => !p.out).toList();

  int get totalCards {
    var n = drawPile.length + discard.length;
    for (final p in players) {
      n += p.hand.length;
    }
    return n;
  }

  void _ensureDraw() {
    if (drawPile.isNotEmpty) return;
    if (discard.length <= 1) return;
    final top = discard.removeLast();
    drawPile = _shuffled(discard, rng);
    discard = [top];
  }

  void _drawCards(EnginePlayer p, int n) {
    for (var i = 0; i < n; i++) {
      _ensureDraw();
      if (drawPile.isEmpty) break;
      p.hand.add(drawPile.removeLast());
    }
    _ensureDraw();
  }

  int _nextIndex(int from, int steps) {
    var idx = from;
    final n = players.length;
    for (var k = 0; k < steps; k++) {
      do {
        idx = (idx + dir + n) % n;
      } while (players[idx].out);
    }
    return idx;
  }

  void _advance(int steps) {
    turn = _nextIndex(turn, steps);
    drewThisTurn = false;
    drawnId = null;
    _restartTimer();
  }

  EnginePlayer? _byId(String id) {
    for (final p in players) {
      if (p.id == id) return p;
    }
    return null;
  }

  void _win(String id) {
    winner = id;
    unoRisk = null;
    var gain = 0;
    for (final p in players) {
      if (p.id == id) continue;
      gain += p.out ? mercyBonus : p.hand.fold<int>(0, (a, c) => a + cardPoints(c));
    }
    roundGain = gain;
    final total = (scores[id] ?? 0) + gain;
    scores[id] = total;
    if (total >= targetScore) matchWinner = id;
    events.add({'t': 'win', 'pid': id, 'gain': gain});
  }

  void _checkMercy() {
    for (final p in players) {
      if (!p.out && p.hand.length >= mercyLimit) {
        p.out = true;
        drawPile.insertAll(0, p.hand);
        p.hand = [];
        events.add({'t': 'mercy', 'pid': p.id});
      }
    }
    final alive = active;
    if (alive.length == 1 && winner == null) {
      _win(alive.first.id);
    }
    if (players[turn].out && winner == null) {
      roulette = false;
      turn = _nextIndex(turn, 1);
      drewThisTurn = false;
      drawnId = null;
      _restartTimer();
    }
  }

  bool canPlay(UnoCard card) {
    if (roulette) return false;
    if (pending > 0) {
      final v = drawValue[card.type];
      return v != null && v >= pendingMin;
    }
    if (card.color == 'W') return true;
    if (card.color == color) return true;
    final top = topCard;
    if (card.type == 'num') return top.type == 'num' && top.value == card.value;
    return top.type == card.type;
  }

  bool _isPlayable(UnoCard card) {
    if (drewThisTurn && drawnId != null && card.id != drawnId) return false;
    return canPlay(card);
  }

  void _rotateHands() {
    final order = <int>[];
    var idx = turn;
    do {
      order.add(idx);
      idx = _nextIndex(idx, 1);
    } while (idx != turn);
    final hands = order.map((i) => players[i].hand).toList();
    for (var k = 0; k < order.length; k++) {
      players[order[(k + 1) % order.length]].hand = hands[k];
    }
  }

  void _applyDraw(UnoCard card) {
    final v = drawValue[card.type] ?? 0;
    pending += v;
    pendingMin = v;
  }

  String? play(String pid, int cardId, {String? chosen, String? target}) {
    if (winner != null) return 'game_over';
    final me = players[turn];
    if (me.id != pid) return 'not_your_turn';
    if (pauseLeftMs > 0) return 'paused';
    if (roulette) return 'pick_color';
    final pos = me.hand.indexWhere((c) => c.id == cardId);
    if (pos < 0) return 'no_such_card';
    final card = me.hand[pos];
    if (!canPlay(card)) return 'illegal_card';
    if (drewThisTurn && drawnId != null && card.id != drawnId) {
      return 'must_play_drawn';
    }
    final needsColor = card.color == 'W' && card.type != 'roulette';
    if (needsColor && !unoColors.contains(chosen)) return 'color_required';
    EnginePlayer? tgt;
    if (card.isSeven) {
      for (final p in players) {
        if (p.id == target && !p.out && p.id != pid) {
          tgt = p;
          break;
        }
      }
      if (tgt == null && active.length > 1) return 'target_required';
    }

    unoRisk = null;
    revealCards = <UnoCard>[];
    revealTo = null;
    me.hand.removeAt(pos);
    discard.add(card);
    if (needsColor) {
      color = chosen!;
    } else if (card.color != 'W') {
      color = card.color;
    }
    events.add({'t': 'play', 'pid': pid, 'card': card.id});

    final alive = active.length;
    var steps = 1;

    switch (card.type) {
      case 'num':
        if (card.value == 0) _rotateHands();
        if (card.value == 7 && tgt != null) {
          final tmp = me.hand;
          me.hand = tgt.hand;
          tgt.hand = tmp;
        }
        break;
      case 'skip':
        steps = 2;
        break;
      case 'skipall':
        steps = 0;
        break;
      case 'reverse':
        dir = -dir;
        if (alive == 2) steps = 2;
        break;
      case 'draw2':
      case 'draw4':
      case 'wdraw6':
      case 'wdraw10':
        _applyDraw(card);
        break;
      case 'wrev4':
        dir = -dir;
        _applyDraw(card);
        if (alive == 2) steps = 2;
        break;
      case 'discardall':
        final keep = <UnoCard>[];
        for (final c in me.hand) {
          if (c.color == card.color) {
            discard.insert(discard.length - 1, c);
          } else {
            keep.add(c);
          }
        }
        me.hand = keep;
        break;
      case 'roulette':
        roulette = true;
        break;
    }

    if (me.hand.isEmpty && !me.out) {
      _win(me.id);
      return null;
    }

    unoRisk = (me.hand.length == 1 && !me.out) ? me.id : null;
    _checkMercy();
    if (winner != null) return null;
    _advance(steps);
    return null;
  }

  String? spin(String pid, String? chosen) {
    if (winner != null) return 'game_over';
    final me = players[turn];
    if (me.id != pid) return 'not_your_turn';
    if (!roulette) return 'no_roulette';
    if (!unoColors.contains(chosen)) return 'color_required';

    unoRisk = null;
    roulette = false;
    color = chosen!;
    final shown = <UnoCard>[];
    var guard = 0;
    while (guard++ < 500) {
      _ensureDraw();
      if (drawPile.isEmpty) break;
      final c = drawPile.removeLast();
      me.hand.add(c);
      shown.add(c);
      if (c.color == color) break;
    }
    _ensureDraw();
    revealCards = shown;
    revealTo = me.id;
    events.add({'t': 'roulette', 'pid': pid, 'n': shown.length});
    _checkMercy();
    if (winner == null && !me.out) {
      _advance(1);
      _pause(revealTotalMs(shown.length));
    }
    return null;
  }

  String? draw(String pid) {
    if (winner != null) return 'game_over';
    final me = players[turn];
    if (me.id != pid) return 'not_your_turn';
    if (pauseLeftMs > 0) return 'paused';
    if (roulette) return 'pick_color';
    if (drewThisTurn) return 'already_drew';

    unoRisk = null;
    drawnId = null;

    if (pending > 0) {
      final n = pending;
      _drawCards(me, n);
      events.add({'t': 'penalty', 'pid': pid, 'n': n});
      pending = 0;
      pendingMin = 0;
      _checkMercy();
      if (winner != null) return null;
      if (!me.out) _advance(1);
      return null;
    }

    var found = false;
    var guard = 0;
    while (guard++ < 500) {
      _ensureDraw();
      if (drawPile.isEmpty) break;
      final c = drawPile.removeLast();
      me.hand.add(c);
      if (canPlay(c)) {
        found = true;
        drawnId = c.id;
        break;
      }
    }
    _ensureDraw();
    events.add({'t': 'draw', 'pid': pid});
    _checkMercy();
    if (winner != null) return null;
    if (me.out) return null;
    if (!found) {
      _advance(1);
      return null;
    }
    drewThisTurn = true;
    _restartTimer();
    return null;
  }

  String? timeout() {
    if (winner != null) return 'game_over';
    _pauseUntil = DateTime.now();
    final id = players[turn].id;
    events.add({'t': 'timeout', 'pid': id});
    if (roulette) return spin(id, unoColors[rng.nextInt(unoColors.length)]);
    if (!drewThisTurn) {
      final err = draw(id);
      if (err != null) return err;
      if (winner != null) return null;
    }
    if (drewThisTurn && winner == null && players[turn].id == id) {
      _advance(1);
    }
    return null;
  }

  String? pass(String pid) {
    if (winner != null) return 'game_over';
    final me = players[turn];
    if (me.id != pid) return 'not_your_turn';
    if (pauseLeftMs > 0) return 'paused';
    if (!drewThisTurn) return 'draw_first';
    final d = drawnId;
    if (d != null) {
      for (final c in me.hand) {
        if (c.id == d && canPlay(c)) return 'must_play_drawn';
      }
    }
    _advance(1);
    return null;
  }

  String? callUno(String pid) {
    if (winner != null) return 'game_over';
    if (unoRisk != pid) return 'no_uno';
    unoRisk = null;
    events.add({'t': 'uno', 'pid': pid});
    return null;
  }

  String? catchUno(String by) {
    if (winner != null) return 'game_over';
    final catcher = _byId(by);
    final target = unoRisk;
    if (catcher == null || catcher.out || target == null || target == by) {
      return 'no_catch';
    }
    final victim = _byId(target);
    unoRisk = null;
    if (victim == null) return 'no_catch';
    _drawCards(victim, 2);
    events.add({'t': 'uno_catch', 'pid': target, 'by': by, 'n': 2});
    _checkMercy();
    return null;
  }

  GameView view(String pid) {
    EnginePlayer? me;
    for (final p in players) {
      if (p.id == pid) {
        me = p;
        break;
      }
    }
    final mine = me == null ? <UnoCard>[] : List<UnoCard>.of(me.hand);
    final myTurn = winner == null && players[turn].id == pid;
    return GameView(
      seats: players
          .map((p) => Seat(
                pid: p.id,
                count: p.hand.length,
                out: p.out,
                score: scores[p.id] ?? 0,
              ))
          .toList(),
      hand: mine,
      playable: myTurn
          ? mine.where((c) => _isPlayable(c)).map((c) => c.id).toSet()
          : <int>{},
      top: topCard,
      color: color,
      turn: players[turn].id,
      dir: dir,
      pending: pending,
      drawCount: drawPile.length,
      drewThisTurn: drewThisTurn,
      roulette: roulette && winner == null,
      winner: winner,
      round: round,
      gain: roundGain,
      matchWinner: matchWinner,
      unoPid: winner == null ? unoRisk : null,
      turnMs: winner == null ? turnLimitMs : 0,
      turnLeft: turnLeftMs,
      turnSeq: turnSeq,
      pauseLeft: pauseLeftMs,
      reveal: List<UnoCard>.of(revealCards),
      revealTo: revealTo,
    );
  }
}
