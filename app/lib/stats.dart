import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'log.dart';

enum StatMode { solo, online }

class StatBucket {
  int matches = 0;
  int wins = 0;
  int rounds = 0;
  int roundWins = 0;
  int bestScore = 0;
  int streak = 0;
  int bestStreak = 0;

  int get losses => matches - wins;
  double get winRate => matches == 0 ? 0 : wins / matches;
}

class GameStats extends ChangeNotifier {
  GameStats._();
  static final GameStats instance = GameStats._();

  static const List<String> _fields = [
    'matches',
    'wins',
    'rounds',
    'roundWins',
    'bestScore',
    'streak',
    'bestStreak',
  ];

  final Map<StatMode, StatBucket> _b = {
    StatMode.solo: StatBucket(),
    StatMode.online: StatBucket(),
  };

  SharedPreferences? _prefs;
  bool ready = false;

  StatBucket bucket(StatMode m) => _b[m]!;

  StatBucket get all {
    final s = _b[StatMode.solo]!;
    final o = _b[StatMode.online]!;
    return StatBucket()
      ..matches = s.matches + o.matches
      ..wins = s.wins + o.wins
      ..rounds = s.rounds + o.rounds
      ..roundWins = s.roundWins + o.roundWins
      ..bestScore = s.bestScore > o.bestScore ? s.bestScore : o.bestScore
      ..streak = lastMode == StatMode.online ? o.streak : s.streak
      ..bestStreak = s.bestStreak > o.bestStreak ? s.bestStreak : o.bestStreak;
  }

  StatMode lastMode = StatMode.solo;

  String _k(StatMode m, String f) => 'stat_${m.name}_$f';

  int _get(StatBucket b, String f) {
    switch (f) {
      case 'matches':
        return b.matches;
      case 'wins':
        return b.wins;
      case 'rounds':
        return b.rounds;
      case 'roundWins':
        return b.roundWins;
      case 'bestScore':
        return b.bestScore;
      case 'streak':
        return b.streak;
      default:
        return b.bestStreak;
    }
  }

  void _set(StatBucket b, String f, int v) {
    switch (f) {
      case 'matches':
        b.matches = v;
        break;
      case 'wins':
        b.wins = v;
        break;
      case 'rounds':
        b.rounds = v;
        break;
      case 'roundWins':
        b.roundWins = v;
        break;
      case 'bestScore':
        b.bestScore = v;
        break;
      case 'streak':
        b.streak = v;
        break;
      default:
        b.bestStreak = v;
    }
  }

  Future<void> load() async {
    try {
      final p = await SharedPreferences.getInstance();
      _prefs = p;
      for (final m in StatMode.values) {
        final b = _b[m]!;
        for (final f in _fields) {
          final v = p.getInt(_k(m, f)) ?? 0;
          _set(b, f, v < 0 ? 0 : v);
        }
      }
      lastMode = (p.getString('stat_last_mode') == 'online')
          ? StatMode.online
          : StatMode.solo;
      AppLog.i('stats', 'dimuat: ${all.matches} pertandingan');
    } catch (e, st) {
      AppLog.e('stats', 'gagal memuat statistik', e, st);
    }
    ready = true;
    notifyListeners();
  }

  Future<void> _save(StatMode m) async {
    final p = _prefs;
    if (p == null) return;
    try {
      final b = _b[m]!;
      for (final f in _fields) {
        await p.setInt(_k(m, f), _get(b, f));
      }
      await p.setString('stat_last_mode', lastMode.name);
    } catch (e, st) {
      AppLog.e('stats', 'gagal menyimpan statistik', e, st);
    }
  }

  void recordRound(StatMode m, {required bool won, required int myScore}) {
    final b = _b[m]!;
    b.rounds++;
    if (won) b.roundWins++;
    if (myScore > b.bestScore) b.bestScore = myScore;
    lastMode = m;
    AppLog.i('stats', 'ronde ${m.name} won=$won skor=$myScore');
    _save(m);
    notifyListeners();
  }

  void recordMatch(StatMode m, {required bool won}) {
    final b = _b[m]!;
    b.matches++;
    if (won) {
      b.wins++;
      b.streak++;
      if (b.streak > b.bestStreak) b.bestStreak = b.streak;
    } else {
      b.streak = 0;
    }
    lastMode = m;
    AppLog.i('stats', 'match ${m.name} won=$won total=${b.matches}');
    _save(m);
    notifyListeners();
  }

  Future<void> reset() async {
    for (final m in StatMode.values) {
      _b[m] = StatBucket();
      await _save(m);
    }
    AppLog.i('stats', 'statistik direset');
    notifyListeners();
  }
}
