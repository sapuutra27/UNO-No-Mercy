import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

import 'log.dart';
import 'models.dart';
import 'session.dart';
import 'lang.dart';

String errorText(String code) {
  switch (code) {
    case 'connect_failed':
      return tr('Cannot connect to the server. Check the address and your internet.', 'Tidak bisa terhubung ke server. Cek alamat server dan koneksi internet.');
    case 'room_not_found':
      return tr('Room not found.', 'Room tidak ditemukan.');
    case 'room_full':
      return tr('Room is full (max 6 players).', 'Room penuh (maksimal 6 pemain).');
    case 'game_in_progress':
      return tr('The game is already running.', 'Permainan sudah berjalan.');
    case 'bad_token':
      return tr('Invalid session, please join again.', 'Sesi tidak valid, silakan gabung ulang.');
    case 'host_only':
      return tr('Only the host can start.', 'Hanya host yang bisa memulai.');
    case 'need_more_players':
      return tr('At least 2 players must be online.', 'Minimal 2 pemain online.');
    case 'not_your_turn':
      return tr('It is not your turn.', 'Bukan giliranmu.');
    case 'illegal_card':
      return tr('That card cannot be played.', 'Kartu itu tidak bisa dimainkan.');
    case 'draw_first':
      return tr('Draw a card first.', 'Tarik kartu dulu.');
    case 'already_drew':
      return tr('You already drew a card.', 'Kamu sudah menarik kartu.');
    case 'must_play_drawn':
      return tr('Play the card you just drew.', 'Mainkan kartu yang baru kamu tarik.');
    case 'no_uno':
      return tr('Nobody needs to call UNO now.', 'Tidak ada yang perlu UNO sekarang.');
    case 'no_catch':
      return tr('Too late to catch UNO.', 'Sudah terlambat menangkap UNO.');
    case 'game_over':
      return tr('The game is over.', 'Permainan sudah selesai.');
    case 'no_such_card':
      return tr('Card not found.', 'Kartu tidak ditemukan.');
    case 'color_required':
      return tr('Choose a color first.', 'Pilih warna dulu.');
    case 'pick_color':
      return tr('Choose the roulette color first.', 'Pilih warna roulette dulu.');
    case 'paused':
      return tr('Wait for the roulette draw to finish.', 'Tunggu tarikan roulette selesai.');
    case 'no_roulette':
      return tr('There is no roulette to resolve.', 'Tidak ada roulette yang menunggu.');
    case 'target_required':
      return tr('Choose a target player first.', 'Pilih pemain tujuan dulu.');
    case 'already_in_room':
      return tr('You are already in a room.', 'Kamu sudah ada di room.');
    case 'server_busy':
      return tr('The server is full, try again.', 'Server sedang penuh, coba lagi.');
    default:
      return tr('Something went wrong ($code).', 'Terjadi kesalahan ($code).');
  }
}

String normalizeServerUrl(String raw) {
  var s = raw.trim();
  if (s.isEmpty) return s;
  if (s.startsWith('https://')) {
    s = 'wss://${s.substring(8)}';
  } else if (s.startsWith('http://')) {
    s = 'ws://${s.substring(7)}';
  } else if (!s.startsWith('ws://') && !s.startsWith('wss://')) {
    s = 'ws://$s';
  }
  final uri = Uri.tryParse(s);
  if (uri != null &&
      uri.scheme == 'ws' &&
      !uri.hasPort &&
      RegExp(r'^\d{1,3}(\.\d{1,3}){3}$').hasMatch(uri.host)) {
    return uri.replace(port: 8080).toString();
  }
  return s;
}

class GameClient extends GameSession {
  static const String defaultServer = 'wss://ganti-dengan-server-kamu.onrender.com';

  WebSocketChannel? _channel;
  StreamSubscription<dynamic>? _sub;
  Timer? _retry;
  SharedPreferences? _prefs;
  bool _wantConnection = false;
  final StreamController<String> _toasts = StreamController<String>.broadcast();
  final StreamController<EmoteEvent> _emotes =
      StreamController<EmoteEvent>.broadcast();

  bool ready = false;
  String serverUrl = defaultServer;
  String name = '';
  String? pid;
  String? token;
  String? code;
  RoomInfo? room;
  GameView? state;
  String? error;
  bool connecting = false;
  bool reconnecting = false;
  bool showLobby = false;

  @override
  Stream<String> get toasts => _toasts.stream;

  @override
  Stream<EmoteEvent> get emotes => _emotes.stream;

  @override
  void sendEmote(String emoji) => _send({'t': 'emote', 'e': emoji});

  @override
  bool get isLocal => false;

  Future<void> load() async {
    _prefs = await SharedPreferences.getInstance();
    serverUrl = _prefs!.getString('server') ?? defaultServer;
    name = _prefs!.getString('name') ?? '';
    code = _prefs!.getString('code');
    token = _prefs!.getString('token');
    ready = true;
    notifyListeners();
    if (code != null && token != null) {
      await resume();
    }
  }

  Future<void> saveSettings(String newName, String newServer) async {
    name = newName;
    serverUrl = newServer;
    await _prefs?.setString('name', name);
    await _prefs?.setString('server', serverUrl);
  }

  @override
  String nameOf(String id) {
    final members = room?.members ?? const <Member>[];
    for (final m in members) {
      if (m.pid == id) return m.name;
    }
    return tr('Player', 'Pemain');
  }

  Future<void> _closeChannel() async {
    await _sub?.cancel();
    _sub = null;
    try {
      await _channel?.sink.close();
    } catch (_) {}
    _channel = null;
  }

  Future<bool> _connect() async {
    await _closeChannel();
    connecting = true;
    error = null;
    notifyListeners();
    try {
      final ch = WebSocketChannel.connect(Uri.parse(normalizeServerUrl(serverUrl)));
      await ch.ready.timeout(const Duration(seconds: 60));
      _channel = ch;
      _sub = ch.stream.listen(
        _onData,
        onDone: _onClosed,
        onError: (Object e) {
          AppLog.e('net', 'socket error', e);
          _onClosed();
        },
      );
      connecting = false;
      notifyListeners();
      return true;
    } catch (e, st) {
      AppLog.e('net', 'connect gagal ke $serverUrl', e, st);
      connecting = false;
      error = 'connect_failed';
      notifyListeners();
      return false;
    }
  }

  void _send(Map<String, dynamic> msg) {
    _channel?.sink.add(jsonEncode(msg));
  }

  Future<bool> create() async {
    _wantConnection = true;
    if (!await _connect()) {
      _wantConnection = false;
      return false;
    }
    _send({'t': 'create', 'name': name});
    return true;
  }

  Future<bool> join(String roomCode) async {
    _wantConnection = true;
    if (!await _connect()) {
      _wantConnection = false;
      return false;
    }
    _send({'t': 'join', 'code': roomCode.trim().toUpperCase(), 'name': name});
    return true;
  }

  Future<void> resume() async {
    _wantConnection = true;
    reconnecting = true;
    notifyListeners();
    await _reconnect();
  }

  Future<void> _reconnect() async {
    if (!_wantConnection) return;
    final ok = await _connect();
    if (!_wantConnection) return;
    if (ok) {
      _send({'t': 'resume', 'code': code, 'token': token});
    } else {
      _retry?.cancel();
      _retry = Timer(const Duration(seconds: 3), _reconnect);
    }
  }

  void _onClosed() {
    _channel = null;
    _sub = null;
    if (_wantConnection && code != null && token != null) {
      reconnecting = true;
      notifyListeners();
      _retry?.cancel();
      _retry = Timer(const Duration(seconds: 2), _reconnect);
    }
  }

  void _onData(dynamic raw) {
    try {
      final m = jsonDecode(raw as String) as Map<String, dynamic>;
      switch (m['t']) {
        case 'joined':
          pid = m['pid'] as String;
          token = m['token'] as String;
          code = m['code'] as String;
          reconnecting = false;
          error = null;
          _prefs?.setString('code', code!);
          _prefs?.setString('token', token!);
          break;
        case 'room':
          room = RoomInfo.fromJson(m);
          break;
        case 'state':
          final view = GameView.fromJson(m['state'] as Map<String, dynamic>);
          state = view;
          if (view.winner == null) showLobby = false;
          _handleEvents(m['events']);
          break;
        case 'emote':
          final ep = m['pid'];
          final ee = m['e'];
          if (ep is String && ee is String) _emotes.add(EmoteEvent(ep, ee));
          return;
        case 'error':
          _onError(m['msg'] as String? ?? 'unknown');
          return;
      }
      notifyListeners();
    } catch (e, st) {
      AppLog.e('net', 'gagal memproses pesan server', e, st);
    }
  }

  void _handleEvents(dynamic events) {
    if (events is! List) return;
    for (final e in events) {
      if (e is! Map) continue;
      final t = e['t'];
      final who = e['pid'] is String ? nameOf(e['pid'] as String) : 'Pemain';
      if (t == 'timeout') {
        _toasts.add(tr('$who ran out of time', '$who waktu habis'));
      } else if (t == 'mercy') {
        _toasts.add(tr('$who is out', '$who gugur'));
      } else if (t == 'penalty') {
        _toasts.add(tr('$who draws ${e['n']}', '$who tarik ${e['n']}'));
      } else if (t == 'uno') {
        _toasts.add('$who: UNO!');
      } else if (t == 'uno_catch') {
        _toasts.add(tr('$who forgot UNO, draws ${e['n']}', '$who lupa UNO, tarik ${e['n']}'));
      }
    }
  }

  void _onError(String msg) {
    error = msg;
    _toasts.add(errorText(msg));
    if (msg == 'room_not_found' || msg == 'bad_token') {
      _clearSession();
    }
    if (room == null) {
      _wantConnection = false;
      _retry?.cancel();
      reconnecting = false;
      _closeChannel();
    }
    notifyListeners();
  }

  void _clearSession() {
    code = null;
    token = null;
    pid = null;
    _prefs?.remove('code');
    _prefs?.remove('token');
  }

  void start() => _send({'t': 'start'});

  @override
  void play(UnoCard card, {String? color, String? target}) {
    _send({
      't': 'play',
      'card': card.id,
      if (color != null) 'color': color,
      if (target != null) 'target': target,
    });
  }

  @override
  void draw() => _send({'t': 'draw'});

  @override
  void chooseRoulette(String color) =>
      _send({'t': 'roulette', 'color': color});

  @override
  void pass() => _send({'t': 'pass'});

  @override
  void callUno() => _send({'t': 'uno'});

  @override
  void catchUno() => _send({'t': 'catch'});

  @override
  void playAgain() => showBackToLobby();

  void showBackToLobby() {
    showLobby = true;
    notifyListeners();
  }

  @override
  Future<void> leave() async {
    _send({'t': 'leave'});
    await cancelSession();
  }

  Future<void> cancelSession() async {
    _wantConnection = false;
    _retry?.cancel();
    reconnecting = false;
    await _closeChannel();
    _clearSession();
    room = null;
    state = null;
    showLobby = false;
    error = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _retry?.cancel();
    _sub?.cancel();
    _toasts.close();
    _emotes.close();
    super.dispose();
  }
}
