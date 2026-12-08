import 'package:flutter/foundation.dart';

import 'models.dart';

abstract class GameSession extends ChangeNotifier {
  GameView? get state;
  String? get pid;
  Stream<String> get toasts;
  bool get isLocal;

  String nameOf(String id);
  String? avatarOf(String id) => null;
  void play(UnoCard card, {String? color, String? target});
  void draw();
  void pass();
  void callUno();
  void catchUno();
  void playAgain();
  Future<void> leave();
}
