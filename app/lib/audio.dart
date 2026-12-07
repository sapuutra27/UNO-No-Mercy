import 'dart:async';
import 'dart:math';

import 'package:audioplayers/audioplayers.dart';

import 'log.dart';

class Sfx {
  Sfx._();

  static final Sfx instance = Sfx._();

  static const String _dir = 'audio/';
  static const int _defaultGapMs = 45;
  static const int _defaultHoldMs = 150;
  static const int _maxWaitMs = 1800;
  static const int _dangerLeadMs = 320;
  static const int _duckMs = 900;
  static const double _duckLevel = 0.35;
  static const int dealGapMs = 2150;

  static const Map<String, String> _files = {
    'click': 'click.mp3',
    'card_play': 'card_play.wav',
    'card_draw': 'card_draw.wav',
    'card_deal': 'card_deal.wav',
    'shuffle': 'shuffle.wav',
    'color_pick': 'color_pick.wav',
    'turn': 'turn.wav',
    'timer_low': 'timer_low.wav',
    'danger': 'danger.wav',
    'uno': 'uno.wav',
    'win_round': 'win_round.mp3',
    'win_match': 'win_match.mp3',
    'lose_match': 'lose_match.mp3',
  };

  static const Map<String, int> _minPlayers = {
    'click': 2,
    'card_play': 3,
    'card_draw': 2,
    'turn': 2,
    'danger': 2,
  };

  static const Map<String, int> _gapMs = {
    'click': 30,
    'card_play': 60,
    'card_draw': 90,
    'turn': 300,
    'danger': 300,
    'uno': 600,
  };

  static const Map<String, int> _holdMs = {
    'card_play': 150,
    'card_draw': 450,
    'card_deal': 700,
    'color_pick': 500,
    'turn': 450,
    'uno': 900,
    'danger': 650,
    'shuffle': 0,
    'timer_low': 0,
    'win_round': 0,
    'win_match': 0,
    'lose_match': 0,
  };

  final Map<String, AudioPool> _pools = {};
  final Map<String, int> _lastMs = {};
  final Set<Timer> _timers = {};
  Timer? _duckTimer;
  final AudioPlayer _music = AudioPlayer(playerId: 'music');
  final Stopwatch _clock = Stopwatch()..start();

  StreamSubscription<PlayerState>? _stateSub;
  Timer? _watchdog;
  Future<void>? _initFuture;

  bool _ready = false;
  bool _musicLoaded = false;
  bool _musicStarted = false;
  bool _paused = false;
  bool _busy = false;
  bool _again = false;
  int _laneFree = 0;
  double _duck = 1.0;
  bool sfxOn = true;
  bool musicOn = true;
  double sfxVol = 1.0;
  double musicVol = 0.5;

  static bool isDanger(String type, int value) {
    if (type == 'num') return value == 0 || value == 7;
    return true;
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

    try {
      await _music.setReleaseMode(ReleaseMode.loop);
      await _music.setPlayerMode(PlayerMode.mediaPlayer);
      await _music.setAudioContext(
        AudioContextConfig(
          focus: AudioContextConfigFocus.mixWithOthers,
          stayAwake: false,
        ).build(),
      );
      await _music.setSource(AssetSource('${_dir}music.mp3'));
      _musicLoaded = true;
      AppLog.i('audio', 'music load ok');
    } catch (e, st) {
      _musicLoaded = false;
      AppLog.e('audio', 'music load gagal', e, st);
    }

    _stateSub = _music.onPlayerStateChanged.listen((s) {
      AppLog.i('audio', 'music state: ${s.name}');
      if (_ready && musicOn && !_paused && _musicStarted) {
        if (s == PlayerState.stopped || s == PlayerState.completed) {
          _musicStarted = false;
          unawaited(_applyMusic());
        }
      }
    }, onError: (Object e, StackTrace st) {
      AppLog.e('audio', 'music stream error', e, st);
    });

    _watchdog = Timer.periodic(const Duration(seconds: 4), (_) => _check());
    _ready = true;
    AppLog.i('audio',
        'init selesai sfx=${_pools.length}/${_files.length} music=$_musicLoaded');
    await _applyMusic();
  }

  void _check() {
    if (!_ready || !_musicLoaded || !musicOn || _paused || _busy) return;
    if (_music.state != PlayerState.playing) {
      AppLog.w('audio', 'watchdog: musik tidak playing (${_music.state.name}), nyalakan ulang');
      _musicStarted = false;
      unawaited(_applyMusic());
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
    unawaited(_applyMusic());
  }

  void pause() {
    if (_paused) return;
    _paused = true;
    AppLog.i('audio', 'app ke background, musik pause');
    unawaited(_applyMusic());
  }

  void resume() {
    if (!_paused) return;
    _paused = false;
    AppLog.i('audio', 'app kembali, musik lanjut');
    unawaited(_applyMusic());
  }

  Future<void> _applyMusic() async {
    if (!_ready || !_musicLoaded) return;
    if (_busy) {
      _again = true;
      return;
    }
    _busy = true;
    try {
      do {
        _again = false;
        await _music.setVolume((musicVol * _duck).clamp(0.0, 1.0).toDouble());
        final want = musicOn && !_paused;
        final st = _music.state;
        if (want) {
          if (!_musicStarted || st == PlayerState.stopped || st == PlayerState.completed) {
            await _music.play(AssetSource('${_dir}music.mp3'),
                volume: (musicVol * _duck).clamp(0.0, 1.0).toDouble());
            _musicStarted = true;
            AppLog.i('audio', 'music play');
          } else if (st == PlayerState.paused) {
            await _music.resume();
            AppLog.i('audio', 'music resume');
          }
        } else if (st == PlayerState.playing) {
          await _music.pause();
          AppLog.i('audio', 'music pause');
        }
      } while (_again);
    } catch (e, st) {
      _musicStarted = false;
      AppLog.e('audio', 'apply music gagal', e, st);
    } finally {
      _busy = false;
    }
  }

  void play(String name) => _enqueue(name, 0);

  void playLater(String name, int ms) => _enqueue(name, ms);

  void playDanger() => _enqueue('danger', _dangerLeadMs);

  void _enqueue(String name, int delayMs) {
    if (!_ready || !sfxOn || sfxVol <= 0) return;
    if (!_pools.containsKey(name)) {
      AppLog.w('audio', 'sfx tidak ada: $name');
      return;
    }
    final now = _clock.elapsedMilliseconds;
    var at = now + (delayMs < 0 ? 0 : delayMs);
    if (name != 'click') {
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
    if (name == 'danger') _duckMusic();
    try {
      pool.start(volume: sfxVol).then((_) {}, onError: (Object e, StackTrace st) {
        AppLog.e('audio', 'sfx start gagal: $name', e, st);
      });
    } catch (e, st) {
      AppLog.e('audio', 'sfx play error: $name', e, st);
    }
  }

  void _duckMusic() {
    if (!_musicLoaded || !musicOn) return;
    _duck = _duckLevel;
    unawaited(_applyMusic());
    _duckTimer?.cancel();
    _duckTimer = Timer(const Duration(milliseconds: _duckMs), () {
      _duck = 1.0;
      unawaited(_applyMusic());
    });
  }

  Future<void> dispose() async {
    for (final t in _timers) {
      t.cancel();
    }
    _timers.clear();
    _duckTimer?.cancel();
    _watchdog?.cancel();
    await _stateSub?.cancel();
    try {
      await _music.dispose();
    } catch (_) {}
    for (final p in _pools.values) {
      try {
        await p.dispose();
      } catch (_) {}
    }
    _pools.clear();
  }
}
