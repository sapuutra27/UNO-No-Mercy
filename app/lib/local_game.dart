import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';

import 'bot.dart';
import 'bot_names.dart';
import 'engine.dart';
import 'models.dart';
import 'net.dart' show errorText;
import 'session.dart';
import 'settings.dart';
import 'lang.dart';

class LocalGame extends GameSession {
  static const String humanId = 'me';
  static const int maxBots = 5;

  final AppSettings settings;
  final String playerName;
  final int botCount;
  final BotLevel level;
  final VoidCallback onExit;

  final Random _rng = Random();
  late final BotBrain _brain = BotBrain(_rng, level);
  final Map<String, String> _names = {};
  final Map<String, BotIdentity> _bots = {};
  final List<String> _ids = [];
  final StreamController<String> _toasts = StreamController<String>.broadcast();

  UnoEngine? _engine;
  GameView? _state;
  Timer? _timer;
  Timer? _turnTimer;
  bool _closed = false;
  int _extraDelayMs = 0;

  LocalGame({
    required this.settings,
    required this.playerName,
    required int bots,
    this.level = BotLevel.normal,
    required this.onExit,
  }) : botCount = bots.clamp(1, maxBots) {
    _ids.add(humanId);
    _names[humanId] = playerName;
    final picked = pickBots(_rng, botCount);
    for (var i = 0; i < picked.length; i++) {
      final id = 'bot${i + 1}';
      _ids.add(id);
      _bots[id] = picked[i];
    }
  }

  @override
  GameView? get state => _state;

  @override
  String? get pid => humanId;

  @override
  Stream<String> get toasts => _toasts.stream;

  @override
  bool get isLocal => true;

  @override
  String nameOf(String id) =>
      _bots[id]?.name ?? _names[id] ?? tr('Player', 'Pemain');

  @override
  String? avatarOf(String id) => _bots[id]?.avatar;

  void start() {
    _timer?.cancel();
    final prev = _engine;
    final carry = (prev != null && prev.winner != null && prev.matchWinner == null)
        ? Map<String, int>.of(prev.scores)
        : null;
    final round = (carry != null && prev != null) ? prev.round + 1 : 1;
    _engine = UnoEngine(_ids, _rng, carry: carry, round: round);
    _publish();
  }

  @override
  void playAgain() => start();

  @override
  void play(UnoCard card, {String? color, String? target}) {
    _humanAction((e) => e.play(humanId, card.id, chosen: color, target: target));
  }

  @override
  void draw() => _humanAction((e) => e.draw(humanId));

  @override
  void chooseRoulette(String color) =>
      _humanAction((e) => e.spin(humanId, color));

  @override
  void pass() => _humanAction((e) => e.pass(humanId));

  @override
  void callUno() => _humanAction((e) => e.callUno(humanId));

  @override
  void catchUno() => _humanAction((e) => e.catchUno(humanId));

  void _humanAction(String? Function(UnoEngine e) action) {
    final e = _engine;
    if (e == null || _closed) return;
    e.events.clear();
    final err = action(e);
    if (err != null) {
      _toasts.add(errorText(err));
      return;
    }
    _publish();
  }

  void _publish() {
    final e = _engine;
    if (e == null || _closed) return;
    _state = e.view(humanId);
    _handleEvents(e.events);
    e.events.clear();
    notifyListeners();
    _schedule();
    _armTurn();
  }

  void _armTurn() {
    _turnTimer?.cancel();
    final e = _engine;
    if (e == null || _closed || e.winner != null) return;
    _turnTimer = Timer(Duration(milliseconds: e.turnLeftMs + 50), _onTurnTimeout);
  }

  void _onTurnTimeout() {
    final e = _engine;
    if (e == null || _closed || e.winner != null) return;
    if (e.turnLeftMs > 0) {
      _armTurn();
      return;
    }
    e.events.clear();
    e.timeout();
    _publish();
  }

  void _handleEvents(List<Map<String, dynamic>> events) {
    for (final ev in events) {
      final t = ev['t'];
      final id = ev['pid'] as String? ?? '';
      final who = nameOf(id);
      if (t == 'timeout') {
        _toasts.add(tr('$who ran out of time', '$who waktu habis'));
      } else if (t == 'mercy') {
        _toasts.add(tr('$who is out', '$who gugur'));
      } else if (t == 'penalty') {
        _toasts.add(tr('$who draws ${ev['n']}', '$who tarik ${ev['n']}'));
      } else if (t == 'draw' && id != humanId) {
        _toasts.add(tr('$who draws a card', '$who tarik kartu'));
      } else if (t == 'uno') {
        _toasts.add('$who: UNO!');
      } else if (t == 'roulette') {
        final n = (ev['n'] as num?)?.toInt() ?? 0;
        _extraDelayMs = revealTotalMs(n);
      } else if (t == 'uno_catch') {
        _toasts.add(tr('$who forgot UNO, draws ${ev['n']}', '$who lupa UNO, tarik ${ev['n']}'));
      }
    }
  }

  void _schedule() {
    _timer?.cancel();
    final e = _engine;
    final extra = _extraDelayMs;
    _extraDelayMs = 0;
    if (e == null || _closed || e.winner != null) return;
    if (e.players[e.turn].id == humanId) return;
    var ms = settings.botDelayMs + extra;
    if (e.unoRisk != null) ms += 1500;
    _timer = Timer(Duration(milliseconds: ms), _botStep);
  }

  void _botStep() {
    final e = _engine;
    if (e == null || _closed || e.winner != null) return;
    final cur = e.players[e.turn].id;
    if (cur == humanId) return;
    e.events.clear();
    final risk = e.unoRisk;
    if (risk != null && risk != cur &&
        _rng.nextDouble() < botProfiles[level]!.catchUno) {
      e.catchUno(cur);
      if (e.winner != null) {
        _publish();
        return;
      }
    }
    final a = _brain.decide(e.view(cur), cur);
    String? err;
    switch (a.kind) {
      case 'play':
        err = e.play(cur, a.card!.id, chosen: a.color, target: a.target);
        break;
      case 'roulette':
        err = e.spin(cur, a.color);
        break;
      case 'pass':
        err = e.pass(cur);
        break;
      default:
        err = e.draw(cur);
    }
    if (err != null) err = e.draw(cur);
    if (err != null) e.pass(cur);
    if (e.unoRisk == cur &&
        _rng.nextDouble() < botProfiles[level]!.callUno) e.callUno(cur);
    _publish();
  }

  @override
  Future<void> leave() async {
    _closed = true;
    _timer?.cancel();
    _turnTimer?.cancel();
    onExit();
  }

  @override
  void dispose() {
    _closed = true;
    _timer?.cancel();
    _turnTimer?.cancel();
    _toasts.close();
    super.dispose();
  }
}
