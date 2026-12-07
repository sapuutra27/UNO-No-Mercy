import 'dart:async';
import 'dart:math';

import 'package:audioplayers/audioplayers.dart';

class Sfx {
  Sfx._();

  static final Sfx instance = Sfx._();

  static const String _dir = 'audio/';

  static const Map<String, List<String>> _groups = {
    'click': ['click.mp3'],
    'card_play': ['card_play.mp3'],
    'card_draw': ['card_draw.mp3'],
    'card_deal': ['card_deal.mp3'],
    'shuffle': ['shuffle.mp3'],
    'color_pick': ['color_pick.mp3'],
    'turn': ['turn.mp3'],
    'timer_low': ['timer_low.mp3'],
    'danger': ['danger.mp3'],
    'uno': ['uno.mp3'],
    'win_round': ['win_round.mp3'],
    'win_match': ['win_match.mp3'],
    'lose_match': ['lose_match.mp3'],
  };

  final Map<String, List<AudioPool>> _pools = {};
  final Random _rng = Random();
  final AudioPlayer _music = AudioPlayer();

  bool _ready = false;
  bool _musicLoaded = false;
  bool _paused = false;
  bool sfxOn = true;
  bool musicOn = true;
  double sfxVol = 1.0;
  double musicVol = 0.5;

  static bool isDanger(String type, int value) {
    if (type == 'num') return value == 0 || value == 7;
    return true;
  }

  Future<void> init() async {
    if (_ready) return;
    for (final e in _groups.entries) {
      final list = <AudioPool>[];
      for (final f in e.value) {
        try {
          list.add(await AudioPool.create(
            source: AssetSource('$_dir$f'),
            maxPlayers: 3,
          ));
        } catch (_) {}
      }
      if (list.isNotEmpty) _pools[e.key] = list;
    }
    try {
      await _music.setReleaseMode(ReleaseMode.loop);
      await _music.setSource(AssetSource('${_dir}music.mp3'));
      _musicLoaded = true;
    } catch (_) {
      _musicLoaded = false;
    }
    _ready = true;
    await _applyMusic();
  }

  void configure({
    required bool sfx,
    required bool music,
    required double sfxVolume,
    required double musicVolume,
  }) {
    sfxOn = sfx;
    musicOn = music;
    sfxVol = sfxVolume.clamp(0.0, 1.0).toDouble();
    musicVol = musicVolume.clamp(0.0, 1.0).toDouble();
    unawaited(_applyMusic());
  }

  void pause() {
    _paused = true;
    unawaited(_applyMusic());
  }

  void resume() {
    _paused = false;
    unawaited(_applyMusic());
  }

  Future<void> _applyMusic() async {
    if (!_ready || !_musicLoaded) return;
    try {
      await _music.setVolume(musicVol);
      if (musicOn && !_paused) {
        await _music.resume();
      } else {
        await _music.pause();
      }
    } catch (_) {}
  }

  void play(String name) {
    if (!_ready || !sfxOn || sfxVol <= 0) return;
    final list = _pools[name];
    if (list == null || list.isEmpty) return;
    final pool = list.length == 1 ? list.first : list[_rng.nextInt(list.length)];
    try {
      pool.start(volume: sfxVol).then((_) {}, onError: (_) {});
    } catch (_) {}
  }

  void playLater(String name, int ms) {
    Timer(Duration(milliseconds: ms), () => play(name));
  }
}
