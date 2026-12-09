import 'dart:async';

import 'package:flutter/services.dart';

class Haptics {
  Haptics._();

  static bool enabled = true;

  static void _run(Future<void> Function() f) {
    if (!enabled) return;
    try {
      f().catchError((Object _) {});
    } catch (_) {}
  }

  static void tap() => _run(HapticFeedback.selectionClick);

  static void light() => _run(HapticFeedback.lightImpact);

  static void medium() => _run(HapticFeedback.mediumImpact);

  static void heavy() => _run(HapticFeedback.heavyImpact);

  static void warn() {
    light();
    Timer(const Duration(milliseconds: 70), light);
  }

  static void success() {
    medium();
    Timer(const Duration(milliseconds: 110), heavy);
  }
}
