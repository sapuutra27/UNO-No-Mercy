import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AppSettings extends ChangeNotifier {
  static const List<Color> accents = [
    Color(0xFFE53935),
    Color(0xFFFDD835),
    Color(0xFF43A047),
    Color(0xFF1E88E5),
  ];
  static const List<String> accentNames = ['Merah', 'Kuning', 'Hijau', 'Biru'];
  static const List<String> speedNames = ['Lambat', 'Normal', 'Cepat'];
  static const List<int> speedMs = [1700, 1100, 500];
  static const double minScale = 0.8;
  static const double maxScale = 1.3;

  SharedPreferences? _prefs;

  bool ready = false;
  double cardScale = 1.0;
  bool autoSort = true;
  bool glow = true;
  int accent = 0;
  int botSpeed = 1;

  Color get accentColor => accents[accent];
  int get botDelayMs => speedMs[botSpeed];

  Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    _prefs = p;
    cardScale = (p.getDouble('ui_card_scale') ?? 1.0).clamp(minScale, maxScale);
    autoSort = p.getBool('ui_auto_sort') ?? true;
    glow = p.getBool('ui_glow') ?? true;
    accent = (p.getInt('ui_accent') ?? 0).clamp(0, accents.length - 1);
    botSpeed = (p.getInt('bot_speed') ?? 1).clamp(0, speedMs.length - 1);
    ready = true;
    notifyListeners();
  }

  Future<void> persist() async {
    final p = _prefs;
    if (p == null) return;
    await p.setDouble('ui_card_scale', cardScale);
    await p.setBool('ui_auto_sort', autoSort);
    await p.setBool('ui_glow', glow);
    await p.setInt('ui_accent', accent);
    await p.setInt('bot_speed', botSpeed);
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

  void reset() {
    cardScale = 1.0;
    autoSort = true;
    glow = true;
    accent = 0;
    botSpeed = 1;
    notifyListeners();
    persist();
  }
}
