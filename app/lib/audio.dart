import 'dart:async';
import 'dart:math';

import 'package:audioplayers/audioplayers.dart';

import 'log.dart';

class _Track {
  final String id;
  final String file;
  final double gain;
  final AudioPlayer player;
  StreamSubscription<PlayerState>? sub;
  StreamSubscription<void>? completeSub;
  bool loaded = false;
  bool started = false;

  _Track(this.id, this.file, this.gain) : player = AudioPlayer(playerId: id);
}

class Sfx {
  Sfx._();

  static final Sfx instance = Sfx._();

  static const String _dir = 'audio/';
  static const int _defaultGapMs = 45;
  static const int _defaultHoldMs = 90;
  static const int _maxWaitMs = 450;
  static const int _duckTickMs = 40;
  static const double _duckAttack = 0.6;
  static const double _duckRelease = 0.12;
  static const double _gameMusicGain = 0.6;
  static const int _maxDealTicks = 60;
  static const int dealLandMs = 300;
  static const int playLandMs = 300;
  static const int _cardSfxLeadMs = 40;
  static const int unoLeadMs = 380;
  static const int resultLeadMs = 650;

  static const List<String> _dealNames = ['deal_a', 'deal_b', 'deal_c'];

  static const Map<String, String> _files = {
    'click': 'click.wav',
    'card_play': 'card_play.wav',
    'card_draw': 'card_draw.wav',
    'deal_a': 'deal_a.wav',
    'deal_b': 'deal_b.wav',
    'deal_c': 'deal_c.wav',
    'timer_low': 'timer_low.wav',
    'wild_cards': 'wild_cards.wav',
    'action_cards': 'action_cards.mp3',
    'swap_pass_cards': 'swap_pass_cards.mp3',
    'uno': 'uno.wav',
    'win_round': 'win_round.mp3',
    'win_match': 'win_match.mp3',
    'lose_match': 'lose_match.mp3',
  };

  static const Map<String, int> _minPlayers = {
    'click': 2,
    'card_play': 3,
    'card_draw': 2,
    'wild_cards': 2,
    'action_cards': 2,
    'swap_pass_cards': 2,
    'deal_a': 2,
    'deal_b': 2,
    'deal_c': 2,
  };

  static const Map<String, int> _gapMs = {
    'click': 30,
    'card_play': 60,
    'card_draw': 90,
    'wild_cards': 200,
    'action_cards': 200,
    'swap_pass_cards': 200,
    'uno': 400,
    'deal_a': 20,
    'deal_b': 20,
    'deal_c': 20,
  };

  static const Map<String, int> _holdMs = {
    'card_play': 90,
    'card_draw': 200,
    'uno': 0,
    'wild_cards': 350,
    'action_cards': 350,
    'swap_pass_cards': 450,
    'timer_low': 0,
    'win_round': 0,
    'win_match': 0,
    'lose_match': 0,
  };

  static const Map<String, double> _duckLevels = {
    'card_play': 0.6,
    'card_draw': 0.6,
    'deal_a': 0.75,
    'deal_b': 0.75,
    'deal_c': 0.75,
    'wild_cards': 0.35,
    'action_cards': 0.4,
    'swap_pass_cards': 0.4,
    'uno': 0.3,
    'timer_low': 0.55,
    'win_round': 0.2,
    'win_match': 0.2,
    'lose_match': 0.2,
  };

  static const Map<String, int> _duckHoldMs = {
    'card_play': 300,
    'card_draw': 700,
    'deal_a': 160,
    'deal_b': 160,
    'deal_c': 160,
    'wild_cards': 800,
    'action_cards': 800,
    'swap_pass_cards': 900,
    'uno': 1500,
    'timer_low': 1200,
    'win_round': 2800,
    'win_match': 6000,
    'lose_match': 3400,
  };

  final Map<String, AudioPool> _pools = {};
  final Map<String, int> _lastMs = {};
  final Set<Timer> _timers = {};
  Timer? _duckTimer;
  final _Track _menu = _Track('music', 'music.mp3', 1.0);
  final _Track _game = _Track('bgm_game', 'bgm_game.mp3', _gameMusicGain);
  final AudioPlayer _low = AudioPlayer(playerId: 'timer_low_loop');
  bool _lowOn = false;
  bool _lowLoaded = false;
  Timer? _lowDuck;
  final Stopwatch _clock = Stopwatch()..start();

  Timer? _watchdog;
  Future<void>? _initFuture;

  bool _ready = false;
  bool _paused = false;
  bool _busy = false;
  bool _again = false;
  bool _inGame = false;
  int _laneFree = 0;
  double _duck = 1.0;
  double _duckTarget = 1.0;
  int _duckUntil = 0;
  bool sfxOn = true;
  bool musicOn = true;
  double sfxVol = 1.0;
  double musicVol = 0.5;

  bool get _wantMenu => musicOn && !_paused && !_inGame;
  bool get _wantGame => musicOn && !_paused && _inGame;
  bool get _anyMusicLoaded => _menu.loaded || _game.loaded;

  static int dealStepMs(int cards) {
    if (cards <= 0) return 55;
    final s = 1400 ~/ cards;
    if (s < 35) return 35;
    if (s > 55) return 55;
    return s;
  }

  static const Set<String> _wildTypes = {'wrev4', 'wdraw6', 'wdraw10', 'roulette'};
  static const Set<String> _actionTypes = {
    'draw2',
    'skip',
    'draw4',
    'reverse',
    'discardall',
    'skipall',
  };

  static String? cardSound(String type, int value) {
    if (_wildTypes.contains(type)) return 'wild_cards';
    if (_actionTypes.contains(type)) return 'action_cards';
    if (type == 'num' && (value == 0 || value == 7)) return 'swap_pass_cards';
    return null;
  }

  Future<void> init() {
    return _initFuture ??= _init();
  }

  Future<void> _init() async {
    try {
      final ctx = AudioContextConfig(
        focus: AudioContextConfigFocus.mixWithOthers,
        stayAwake: false,
      ).build();
      await AudioPlayer.global.setAudioContext(ctx);
      AppLog.i('audio', 'audio context mixWithOthers ok');
    } catch (e, st) {
      AppLog.e('audio', 'set audio context gagal', e, st);
    }

    for (final e in _files.entries) {
      final n = e.key;
      try {
        _pools[n] = await AudioPool.create(
          source: AssetSource('$_dir${e.value}'),
          minPlayers: _minPlayers[n] ?? 1,
          maxPlayers: 4,
          audioContext: AudioContextConfig(
            focus: AudioContextConfigFocus.mixWithOthers,
            stayAwake: false,
          ).build(),
        );
        AppLog.i('audio', 'sfx load ok: $n (${e.value})');
      } catch (e, st) {
        AppLog.e('audio', 'sfx load gagal: $n', e, st);
      }
    }

    for (final t in [_menu, _game]) {
      try {
        await t.player.setReleaseMode(ReleaseMode.loop);
        await t.player.setPlayerMode(PlayerMode.mediaPlayer);
        await t.player.setAudioContext(
          AudioContextConfig(
            focus: AudioContextConfigFocus.mixWithOthers,
            stayAwake: false,
          ).build(),
        );
        await t.player.setSource(AssetSource('$_dir${t.file}'));
        t.loaded = true;
        AppLog.i('audio', 'music load ok: ${t.id} (${t.file})');
      } catch (e, st) {
        t.loaded = false;
        AppLog.e('audio', 'music load gagal: ${t.id}', e, st);
      }
      t.completeSub = t.player.onPlayerComplete.listen((_) {
        if (_ready && _wantTrack(t)) {
          AppLog.i('audio', '${t.id} selesai, ulang otomatis');
          t.started = false;
          unawaited(_applyMusic());
        }
      });
      t.sub = t.player.onPlayerStateChanged.listen((s) {
        AppLog.i('audio', '${t.id} state: ${s.name}');
        if (_ready && t.started && _wantTrack(t)) {
          if (s == PlayerState.stopped || s == PlayerState.completed) {
            t.started = false;
            unawaited(_applyMusic());
          }
        }
      }, onError: (Object e, StackTrace st) {
        AppLog.e('audio', '${t.id} stream error', e, st);
      });
    }

    try {
      await _low.setReleaseMode(ReleaseMode.loop);
      await _low.setPlayerMode(PlayerMode.mediaPlayer);
      await _low.setAudioContext(
        AudioContextConfig(
          focus: AudioContextConfigFocus.mixWithOthers,
          stayAwake: false,
        ).build(),
      );
      await _low.setSource(AssetSource('${_dir}timer_low.wav'));
      _lowLoaded = true;
      AppLog.i('audio', 'timer_low loop load ok');
    } catch (e, st) {
      _lowLoaded = false;
      AppLog.e('audio', 'timer_low loop load gagal', e, st);
    }

    _watchdog = Timer.periodic(const Duration(seconds: 4), (_) => _check());
    _ready = true;
    AppLog.i('audio',
        'init selesai sfx=${_pools.length}/${_files.length} menu=${_menu.loaded} game=${_game.loaded}');
    await _applyMusic();
  }

  bool _wantTrack(_Track t) => identical(t, _menu) ? _wantMenu : _wantGame;

  void _check() {
    if (!_ready || !_anyMusicLoaded || _busy) return;
    for (final t in [_menu, _game]) {
      if (!t.loaded || !_wantTrack(t)) continue;
      if (t.player.state != PlayerState.playing) {
        AppLog.w('audio',
            'watchdog: ${t.id} tidak playing (${t.player.state.name}), nyalakan ulang');
        t.started = false;
        unawaited(_applyMusic());
        return;
      }
    }
  }

  void configure({
    required bool sfx,
    required bool music,
    required double sfxVolume,
    required double musicVolume,
  }) {
    final changed = sfx != sfxOn || music != musicOn || musicVolume != musicVol;
    sfxOn = sfx;
    musicOn = music;
    sfxVol = sfxVolume.clamp(0.0, 1.0).toDouble();
    musicVol = musicVolume.clamp(0.0, 1.0).toDouble();
    if (changed) {
      AppLog.i('audio', 'config sfx=$sfxOn music=$musicOn sfxVol=$sfxVol musicVol=$musicVol');
    }
    if (_lowOn) {
      if (!sfxOn || sfxVol <= 0) {
        stopLow();
      } else {
        unawaited(_low.setVolume(sfxVol).catchError((Object _) {}));
      }
    }
    unawaited(_applyMusic());
  }

  void pause() {
    if (_paused) return;
    _paused = true;
    stopLow();
    AppLog.i('audio', 'app ke background, musik pause');
    unawaited(_applyMusic());
  }

  void resume() {
    if (!_paused) return;
    _paused = false;
    AppLog.i('audio', 'app kembali, musik lanjut');
    unawaited(_applyMusic());
  }

  void setInGame(bool v) {
    if (_inGame == v) return;
    _inGame = v;
    AppLog.i('audio', v ? 'masuk game, ganti ke bgm_game' : 'keluar game, musik menu lanjut');
    _duck = 0.0;
    _duckTarget = 1.0;
    _duckUntil = 0;
    unawaited(_applyMusic());
    _startDuckTimer();
  }

  double _volFor(_Track t) =>
      (musicVol * t.gain * _duck).clamp(0.0, 1.0).toDouble();

  Future<void> _applyTrack(_Track t, bool want) async {
    if (!t.loaded) return;
    final vol = _volFor(t);
    await t.player.setVolume(vol);
    final st = t.player.state;
    if (want) {
      if (!t.started || st == PlayerState.stopped || st == PlayerState.completed) {
        await t.player.setReleaseMode(ReleaseMode.loop);
        await t.player.play(AssetSource('$_dir${t.file}'), volume: vol);
        t.started = true;
        AppLog.i('audio', '${t.id} play');
      } else if (st == PlayerState.paused) {
        await t.player.resume();
        AppLog.i('audio', '${t.id} resume');
      }
    } else if (st == PlayerState.playing) {
      await t.player.pause();
      AppLog.i('audio', '${t.id} pause');
    }
  }

  Future<void> _applyMusic() async {
    if (!_ready || !_anyMusicLoaded) return;
    if (_busy) {
      _again = true;
      return;
    }
    _busy = true;
    try {
      do {
        _again = false;
        await _applyTrack(_menu, _wantMenu);
        await _applyTrack(_game, _wantGame);
      } while (_again);
    } catch (e, st) {
      _menu.started = false;
      _game.started = false;
      AppLog.e('audio', 'apply music gagal', e, st);
    } finally {
      _busy = false;
    }
  }

  void play(String name) => _enqueue(name, 0);

  void playLater(String name, int ms) => _enqueue(name, ms);

  void playCardSound(String name) => _enqueue(name, playLandMs + _cardSfxLeadMs);

  void playLanding() => _enqueue('card_play', playLandMs);

  void dealTicks(int cards) {
    if (!_ready || !sfxOn || sfxVol <= 0 || cards <= 0) return;
    final n = cards > _maxDealTicks ? _maxDealTicks : cards;
    final step = dealStepMs(n);
    AppLog.i('audio', 'deal ticks: $n kartu, step ${step}ms');
    for (var i = 0; i < n; i++) {
      final name = _dealNames[i % _dealNames.length];
      late Timer t;
      t = Timer(Duration(milliseconds: dealLandMs + i * step), () {
        _timers.remove(t);
        _fire(name);
      });
      _timers.add(t);
    }
  }

  void startLow() {
    if (!_ready || !_lowLoaded || _lowOn || _paused) return;
    if (!sfxOn || sfxVol <= 0) return;
    _lowOn = true;
    AppLog.i('audio', 'timer_low loop mulai');
    _duckMusic('timer_low');
    _lowDuck?.cancel();
    _lowDuck = Timer.periodic(const Duration(milliseconds: 600), (_) {
      if (_lowOn) _duckMusic('timer_low');
    });
    () async {
      try {
        await _low.setReleaseMode(ReleaseMode.loop);
        await _low.play(AssetSource('${_dir}timer_low.wav'), volume: sfxVol);
        if (!_lowOn) await _low.stop();
      } catch (e, st) {
        AppLog.e('audio', 'timer_low loop gagal', e, st);
      }
    }();
  }

  void stopLow() {
    if (!_lowOn) return;
    _lowOn = false;
    _lowDuck?.cancel();
    _lowDuck = null;
    AppLog.i('audio', 'timer_low loop berhenti');
    () async {
      try {
        await _low.stop();
      } catch (e, st) {
        AppLog.e('audio', 'timer_low stop gagal', e, st);
      }
    }();
  }

  void cancelPending() {
    for (final t in _timers) {
      t.cancel();
    }
    _timers.clear();
  }

  void _enqueue(String name, int delayMs) {
    if (!_ready || !sfxOn || sfxVol <= 0) return;
    if (!_pools.containsKey(name)) {
      AppLog.w('audio', 'sfx tidak ada: $name');
      return;
    }
    final now = _clock.elapsedMilliseconds;
    var at = now + (delayMs < 0 ? 0 : delayMs);
    if (name != 'click' && name != 'uno') {
      if (_laneFree > at) {
        final capped = min(_laneFree, now + _maxWaitMs);
        if (capped > at) {
          AppLog.i('audio', 'sfx tunda: $name +${capped - at}ms');
          at = capped;
        }
      }
      final end = at + (_holdMs[name] ?? _defaultHoldMs);
      if (end > _laneFree) _laneFree = end;
    }
    final wait = at - now;
    if (wait <= 0) {
      _fire(name);
      return;
    }
    late Timer t;
    t = Timer(Duration(milliseconds: wait), () {
      _timers.remove(t);
      _fire(name);
    });
    _timers.add(t);
  }

  void _fire(String name) {
    if (!_ready || !sfxOn || sfxVol <= 0) return;
    final pool = _pools[name];
    if (pool == null) return;
    final now = _clock.elapsedMilliseconds;
    final last = _lastMs[name];
    if (last != null && now - last < (_gapMs[name] ?? _defaultGapMs)) return;
    _lastMs[name] = now;
    _duckMusic(name);
    try {
      pool.start(volume: sfxVol).then((_) {}, onError: (Object e, StackTrace st) {
        AppLog.e('audio', 'sfx start gagal: $name', e, st);
      });
    } catch (e, st) {
      AppLog.e('audio', 'sfx play error: $name', e, st);
    }
  }

  void _duckMusic(String name) {
    final level = _duckLevels[name];
    if (level == null || !_anyMusicLoaded || !musicOn) return;
    final now = _clock.elapsedMilliseconds;
    if (now >= _duckUntil) {
      _duckTarget = level;
    } else if (level < _duckTarget) {
      _duckTarget = level;
    }
    final until = now + (_duckHoldMs[name] ?? 300);
    if (until > _duckUntil) _duckUntil = until;
    _startDuckTimer();
  }

  void _startDuckTimer() {
    if (_duckTimer != null) return;
    _duckTimer = Timer.periodic(const Duration(milliseconds: _duckTickMs), (_) => _duckTick());
  }

  void _duckTick() {
    final now = _clock.elapsedMilliseconds;
    if (now >= _duckUntil) _duckTarget = 1.0;
    final diff = _duckTarget - _duck;
    if (diff.abs() < 0.01) {
      _duck = _duckTarget;
    } else {
      _duck += diff * (diff < 0 ? _duckAttack : _duckRelease);
    }
    _pushVolume();
    if (_duck == 1.0 && _duckTarget == 1.0) {
      _duckTimer?.cancel();
      _duckTimer = null;
    }
  }

  void _pushVolume() {
    for (final t in [_menu, _game]) {
      if (!t.loaded || !t.started || t.player.state != PlayerState.playing) continue;
      t.player.setVolume(_volFor(t)).catchError((Object e, StackTrace st) {
        AppLog.e('audio', 'set volume gagal: ${t.id}', e, st);
      });
    }
  }

  Future<void> dispose() async {
    for (final t in _timers) {
      t.cancel();
    }
    _timers.clear();
    _duckTimer?.cancel();
    _duckTimer = null;
    _lowDuck?.cancel();
    _lowDuck = null;
    _lowOn = false;
    try {
      await _low.dispose();
    } catch (_) {}
    _watchdog?.cancel();
    for (final t in [_menu, _game]) {
      await t.sub?.cancel();
      await t.completeSub?.cancel();
      try {
        await t.player.dispose();
      } catch (_) {}
    }
    for (final p in _pools.values) {
      try {
        await p.dispose();
      } catch (_) {}
    }
    _pools.clear();
  }
}
