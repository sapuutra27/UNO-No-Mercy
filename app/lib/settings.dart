import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'haptics.dart';
import 'lang.dart';

class AppSettings extends ChangeNotifier {
  static const List<Color> accents = [
    Color(0xFFE53935),
    Color(0xFFFDD835),
    Color(0xFF43A047),
    Color(0xFF1E88E5),
  ];
  static List<String> get accentNames => [
        tr('Red', 'Merah'),
        tr('Yellow', 'Kuning'),
        tr('Green', 'Hijau'),
        tr('Blue', 'Biru'),
      ];
  static List<String> get speedNames =>
      [tr('Slow', 'Lambat'), 'Normal', tr('Fast', 'Cepat')];
  static const List<int> speedMs = [1700, 1100, 500];
  static const double minScale = 0.8;
  static const double maxScale = 1.3;

  SharedPreferences? _prefs;

  bool ready = false;
  double cardScale = 1.0;
  bool autoSort = true;
  bool glow = true;
  bool haptic = true;
  int accent = 1;
  int botSpeed = 1;
  int botLevel = 1;
  bool sfxOn = true;
  bool musicOn = true;
  double sfxVol = 1.0;
  double musicVol = 0.5;

  Color get accentColor => accents[accent];
  int get botDelayMs => speedMs[botSpeed];

  Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    _prefs = p;
    cardScale = (p.getDouble('ui_card_scale') ?? 1.0).clamp(minScale, maxScale);
    autoSort = p.getBool('ui_auto_sort') ?? true;
    glow = p.getBool('ui_glow') ?? true;
    haptic = p.getBool('ui_haptic') ?? true;
    Haptics.enabled = haptic;
    accent = (p.getInt('ui_accent_v2') ?? 1).clamp(0, accents.length - 1);
    botSpeed = (p.getInt('bot_speed') ?? 1).clamp(0, speedMs.length - 1);
    botLevel = (p.getInt('bot_level') ?? 1).clamp(0, 4);
    sfxOn = p.getBool('snd_sfx_on') ?? true;
    musicOn = p.getBool('snd_music_on') ?? true;
    sfxVol = (p.getDouble('snd_sfx_vol') ?? 1.0).clamp(0.0, 1.0);
    musicVol = (p.getDouble('snd_music_vol') ?? 0.5).clamp(0.0, 1.0);
    appIndonesian = p.getBool('lang_id') ?? false;
    ready = true;
    notifyListeners();
  }

  Future<void> persist() async {
    final p = _prefs;
    if (p == null) return;
    await p.setBool('lang_id', appIndonesian);
    await p.setDouble('ui_card_scale', cardScale);
    await p.setBool('ui_auto_sort', autoSort);
    await p.setBool('ui_glow', glow);
    await p.setBool('ui_haptic', haptic);
    await p.setInt('ui_accent_v2', accent);
    await p.setInt('bot_speed', botSpeed);
    await p.setInt('bot_level', botLevel);
    await p.setBool('snd_sfx_on', sfxOn);
    await p.setBool('snd_music_on', musicOn);
    await p.setDouble('snd_sfx_vol', sfxVol);
    await p.setDouble('snd_music_vol', musicVol);
  }

  void setCardScale(double v) {
    cardScale = v.clamp(minScale, maxScale);
    notifyListeners();
  }

  void setAutoSort(bool v) {
    autoSort = v;
    notifyListeners();
    persist();
  }

  void setGlow(bool v) {
    glow = v;
    notifyListeners();
    persist();
  }

  void setHaptic(bool v) {
    haptic = v;
    Haptics.enabled = v;
    notifyListeners();
    persist();
    if (v) Haptics.medium();
  }

  void setAccent(int v) {
    accent = v.clamp(0, accents.length - 1);
    notifyListeners();
    persist();
  }

  void setBotSpeed(int v) {
    botSpeed = v.clamp(0, speedMs.length - 1);
    notifyListeners();
    persist();
  }

  void setBotLevel(int v) {
    botLevel = v.clamp(0, 4);
    notifyListeners();
    persist();
  }

  void setSfxOn(bool v) {
    sfxOn = v;
    notifyListeners();
    persist();
  }

  void setMusicOn(bool v) {
    musicOn = v;
    notifyListeners();
    persist();
  }

  void setSfxVol(double v) {
    sfxVol = v.clamp(0.0, 1.0).toDouble();
    notifyListeners();
  }

  void setMusicVol(double v) {
    musicVol = v.clamp(0.0, 1.0).toDouble();
    notifyListeners();
  }

  void setIndonesian(bool v) {
    appIndonesian = v;
    notifyListeners();
    persist();
  }

  void reset() {
    appIndonesian = false;
    cardScale = 1.0;
    autoSort = true;
    glow = true;
    haptic = true;
    Haptics.enabled = true;
    accent = 1;
    botSpeed = 1;
    botLevel = 1;
    sfxOn = true;
    musicOn = true;
    sfxVol = 1.0;
    musicVol = 0.5;
    notifyListeners();
    persist();
  }
}
