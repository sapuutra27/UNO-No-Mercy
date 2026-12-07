import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';

import 'bot.dart';
import 'engine.dart';
import 'models.dart';
import 'net.dart' show errorText;
import 'session.dart';
import 'settings.dart';

class LocalGame extends GameSession {
  static const String humanId = 'me';
  static const List<String> botNames = [
    'Rex',
    'Luna',
    'Kai',
    'Mira',
    'Zed',
    'Nia',
  ];

  final AppSettings settings;
  final String playerName;
  final int botCount;
  final VoidCallback onExit;

  final Random _rng = Random();
  late final BotBrain _brain = BotBrain(_rng);
  final Map<String, String> _names = {};
  final List<String> _ids = [];
  final StreamController<String> _toasts = StreamController<String>.broadcast();

  UnoEngine? _engine;
  GameView? _state;
  Timer? _timer;
  bool _closed = false;

  LocalGame({
    required this.settings,
    required this.playerName,
    required int bots,
    required this.onExit,
  }) : botCount = bots.clamp(1, botNames.length) {
    _ids.add(humanId);
    _names[humanId] = playerName;
    for (var i = 0; i < botCount; i++) {
      final id = 'bot${i + 1}';
      _ids.add(id);
      _names[id] = 'Bot ${botNames[i]}';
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
  String nameOf(String id) => _names[id] ?? 'Pemain';

  void start() {
    _timer?.cancel();
    _engine = UnoEngine(_ids, _rng);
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
  void pass() => _humanAction((e) => e.pass(humanId));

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
  }

  void _handleEvents(List<Map<String, dynamic>> events) {
    for (final ev in events) {
      final t = ev['t'];
      final id = ev['pid'] as String? ?? '';
      final who = nameOf(id);
      if (t == 'mercy') {
        _toasts.add('$who gugur, kartunya mencapai 25');
      } else if (t == 'penalty') {
        _toasts.add('$who menarik ${ev['n']} kartu');
      } else if (t == 'draw' && id != humanId) {
        _toasts.add('$who menarik kartu');
      }
    }
  }

  void _schedule() {
    _timer?.cancel();
    final e = _engine;
    if (e == null || _closed || e.winner != null) return;
    if (e.players[e.turn].id == humanId) return;
    final humanOut = e.players.first.out;
    final ms = humanOut ? 250 : settings.botDelayMs;
    _timer = Timer(Duration(milliseconds: ms), _botStep);
  }

  void _botStep() {
    final e = _engine;
    if (e == null || _closed || e.winner != null) return;
    final cur = e.players[e.turn].id;
    if (cur == humanId) return;
    final a = _brain.decide(e.view(cur), cur);
    e.events.clear();
    String? err;
    switch (a.kind) {
      case 'play':
        err = e.play(cur, a.card!.id, chosen: a.color, target: a.target);
        break;
      case 'pass':
        err = e.pass(cur);
        break;
      default:
        err = e.draw(cur);
    }
    if (err != null) err = e.draw(cur);
    if (err != null) e.pass(cur);
    _publish();
  }

  @override
  Future<void> leave() async {
    _closed = true;
    _timer?.cancel();
    onExit();
  }

  @override
  void dispose() {
    _closed = true;
    _timer?.cancel();
    _toasts.close();
    super.dispose();
  }
}
