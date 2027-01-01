import 'package:flutter/foundation.dart';

import 'models.dart';

class EmoteEvent {
  final String pid;
  final String emoji;

  const EmoteEvent(this.pid, this.emoji);
}

abstract class GameSession extends ChangeNotifier {
  GameView? get state;
  String? get pid;
  Stream<String> get toasts;
  bool get isLocal;
  Stream<EmoteEvent> get emotes => const Stream<EmoteEvent>.empty();
  void sendEmote(String emoji) {}

  String nameOf(String id);
  String? avatarOf(String id) => null;
  void play(UnoCard card, {String? color, String? target});
  void draw();
  void chooseRoulette(String color);
  void pass();
  void callUno();
  void catchUno();
  void playAgain();
  Future<void> leave();
}
