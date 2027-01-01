import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'emotes.dart';
import 'engine.dart';
import 'log.dart';
import 'models.dart';

class _Member {
  final String pid;
  final String token;
  final String name;
  WebSocket? ws;
  int lastEmote = 0;

  _Member(this.pid, this.token, this.name);
}

class _Room {
  final String code;
  String? host;
  final Map<String, _Member> members = {};
  UnoEngine? game;
  Timer? turnTimer;
  int lastActive = DateTime.now().millisecondsSinceEpoch;

  _Room(this.code);
}

class _Ctx {
  final _Room room;
  final _Member member;

  _Ctx(this.room, this.member);
}

class HostServer {
  static const int basePort = 8080;
  static const int maxPlayers = 6;
  static const int minPlayers = 2;
  static const int roomIdleMs = 15 * 60 * 1000;
  static const String codeChars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';

  final Random _rng = Random.secure();
  final Map<String, _Room> _rooms = {};
  final Map<WebSocket, _Ctx> _ctx = {};
  HttpServer? _http;
  Timer? _sweeper;
  int port = 0;

  bool get running => _http != null;

  Future<int?> start() async {
    for (var p = basePort; p < basePort + 10; p++) {
      try {
        final s = await HttpServer.bind(InternetAddress.anyIPv4, p);
        _http = s;
        port = p;
        s.listen(_onRequest, onError: (Object _) {});
        _sweeper = Timer.periodic(const Duration(seconds: 30), (_) => _sweep());
        AppLog.i('host', 'server berjalan di port $p');
        return p;
      } catch (e) {
        AppLog.w('host', 'port $p tidak bisa dipakai: $e');
      }
    }
    AppLog.e('host', 'semua port $basePort-${basePort + 9} gagal');
    return null;
  }

  Future<void> stop() async {
    _sweeper?.cancel();
    _sweeper = null;
    final socks = _ctx.keys.toList();
    _ctx.clear();
    for (final ws in socks) {
      unawaited(ws.close().catchError((Object _) {}));
    }
    for (final r in _rooms.values) {
      r.turnTimer?.cancel();
    }
    _rooms.clear();
    final s = _http;
    _http = null;
    try {
      await s?.close(force: true);
    } catch (_) {}
  }

  Future<List<String>> addresses() async {
    final out = <String>[];
    try {
      final ifs = await NetworkInterface.list(
        type: InternetAddressType.IPv4,
        includeLoopback: false,
      );
      for (final i in ifs) {
        final n = i.name.toLowerCase();
        if (n.startsWith('rmnet') || n.startsWith('ccmni') || n.startsWith('v4-')) {
          continue;
        }
        for (final a in i.addresses) {
          if (a.isLinkLocal) continue;
          out.add('${a.address}:$port');
        }
      }
    } catch (_) {}
    return out;
  }

  Future<void> _onRequest(HttpRequest req) async {
    try {
      if (WebSocketTransformer.isUpgradeRequest(req)) {
        final ws = await WebSocketTransformer.upgrade(req);
        ws.pingInterval = const Duration(seconds: 30);
        _onSocket(ws);
      } else {
        req.response.statusCode = HttpStatus.ok;
        req.response.headers.contentType = ContentType.text;
        req.response.write('unomercy-host ok');
        await req.response.close();
      }
    } catch (e, st) {
      AppLog.e('host', 'request gagal', e, st);
    }
  }

  void _onSocket(WebSocket ws) {
    ws.listen(
      (dynamic data) {
        if (data is! String || data.length > 2048) return;
        Map<String, dynamic>? parsed;
        try {
          final d = jsonDecode(data);
          if (d is Map<String, dynamic>) parsed = d;
        } catch (_) {
          return;
        }
        final msg = parsed;
        if (msg == null) return;
        try {
          _handle(ws, msg);
        } catch (e, st) {
          AppLog.e('host', 'handler error pada pesan ${msg['t']}', e, st);
          _fail(ws, 'internal');
        }
      },
      onDone: () => _onClosed(ws),
      onError: (Object _) => _onClosed(ws),
      cancelOnError: true,
    );
  }

  void _onClosed(WebSocket ws) {
    final ctx = _ctx.remove(ws);
    if (ctx == null) return;
    _doLeave(ctx);
  }

  void _send(WebSocket? ws, Map<String, dynamic> msg) {
    if (ws == null || ws.readyState != WebSocket.open) return;
    try {
      ws.add(jsonEncode(msg));
    } catch (_) {}
  }

  void _fail(WebSocket ws, String code) {
    _send(ws, <String, dynamic>{'t': 'error', 'msg': code});
  }

  String _str(dynamic v) => v is String ? v : '';

  String _cleanName(dynamic raw) {
    final cleaned = _str(raw)
        .replaceAll(RegExp(r'[^\p{L}\p{N} _\-]', unicode: true), '')
        .trim();
    final cut = cleaned.length > 16 ? cleaned.substring(0, 16) : cleaned;
    return cut.isEmpty ? 'Pemain' : cut;
  }

  String _hex(int bytes) {
    final sb = StringBuffer();
    for (var i = 0; i < bytes; i++) {
      sb.write(_rng.nextInt(256).toRadixString(16).padLeft(2, '0'));
    }
    return sb.toString();
  }

  String? _makeCode() {
    for (var attempt = 0; attempt < 50; attempt++) {
      final sb = StringBuffer();
      for (var i = 0; i < 5; i++) {
        sb.write(codeChars[_rng.nextInt(codeChars.length)]);
      }
      final code = sb.toString();
      if (!_rooms.containsKey(code)) return code;
    }
    return null;
  }

  _Member _addMember(_Room room, dynamic name) {
    final m = _Member(_hex(4), _hex(16), _cleanName(name));
    room.members[m.pid] = m;
    return m;
  }

  _Member? _findByToken(_Room room, String token) {
    for (final m in room.members.values) {
      if (m.token == token) return m;
    }
    return null;
  }

  void _broadcastRoom(_Room room) {
    final members = room.members.values
        .map((m) => <String, dynamic>{
              'pid': m.pid,
              'name': m.name,
              'online': m.ws != null,
            })
        .toList();
    final msg = <String, dynamic>{
      't': 'room',
      'code': room.code,
      'host': room.host,
      'started': room.game != null,
      'members': members,
    };
    for (final m in room.members.values) {
      _send(m.ws, msg);
    }
  }

  Map<String, dynamic> _cardJson(UnoCard c) => <String, dynamic>{
        'id': c.id,
        'color': c.color,
        'type': c.type,
        'value': c.value,
      };

  Map<String, dynamic> _viewJson(UnoEngine g, String pid) {
    final v = g.view(pid);
    return <String, dynamic>{
      'players': v.seats
          .map((s) => <String, dynamic>{
                'pid': s.pid,
                'count': s.count,
                'out': s.out,
                'score': s.score,
              })
          .toList(),
      'hand': v.hand.map(_cardJson).toList(),
      'playable': v.playable.toList(),
      'top': _cardJson(v.top),
      'color': v.color,
      'turn': v.turn,
      'dir': v.dir,
      'pending': v.pending,
      'drawCount': v.drawCount,
      'drewThisTurn': v.drewThisTurn,
      'roulette': v.roulette,
      'winner': v.winner,
      'round': v.round,
      'gain': v.gain,
      'matchWinner': v.matchWinner,
      'unoPid': v.unoPid,
      'turnMs': v.turnMs,
      'turnLeft': v.turnLeft,
      'turnSeq': v.turnSeq,
      'pauseLeft': v.pauseLeft,
      'reveal': v.reveal.map(_cardJson).toList(),
      'revealTo': v.revealTo,
    };
  }

  void _broadcastState(_Room room) {
    final g = room.game;
    if (g == null) return;
    final events = List<Map<String, dynamic>>.of(g.events);
    g.events.clear();
    for (final m in room.members.values) {
      _send(m.ws, <String, dynamic>{
        't': 'state',
        'state': _viewJson(g, m.pid),
        'events': events,
      });
    }
    _armTurn(room);
  }

  void _armTurn(_Room room) {
    room.turnTimer?.cancel();
    room.turnTimer = null;
    final g = room.game;
    if (g == null || g.winner != null) return;
    room.turnTimer = Timer(Duration(milliseconds: g.turnLeftMs + 50), () {
      if (!identical(room.game, g) || g.winner != null) return;
      if (g.turnLeftMs > 0) {
        _armTurn(room);
        return;
      }
      g.timeout();
      _broadcastState(room);
    });
  }

  void _attach(WebSocket ws, _Room room, _Member member) {
    final old = member.ws;
    if (old != null && old != ws) {
      _ctx.remove(old);
      unawaited(old.close().catchError((Object _) {}));
    }
    member.ws = ws;
    _ctx[ws] = _Ctx(room, member);
    room.lastActive = DateTime.now().millisecondsSinceEpoch;
    _send(ws, <String, dynamic>{
      't': 'joined',
      'code': room.code,
      'pid': member.pid,
      'token': member.token,
    });
    _broadcastRoom(room);
    final g = room.game;
    if (g != null) {
      _send(ws, <String, dynamic>{
        't': 'state',
        'state': _viewJson(g, member.pid),
        'events': <dynamic>[],
      });
    }
  }

  void _doLeave(_Ctx ctx) {
    final room = ctx.room;
    final member = ctx.member;
    member.ws = null;
    final g = room.game;
    if (g == null || g.winner != null) {
      room.members.remove(member.pid);
      if (room.host == member.pid) {
        room.host = room.members.isEmpty ? null : room.members.values.first.pid;
      }
    }
    if (room.members.isEmpty) {
      room.turnTimer?.cancel();
      _rooms.remove(room.code);
    } else {
      _broadcastRoom(room);
    }
  }

  void _handle(WebSocket ws, Map<String, dynamic> msg) {
    final t = msg['t'];
    if (t is! String) return;
    final ctx = _ctx[ws];

    if (t == 'create') {
      if (ctx != null) {
        _fail(ws, 'already_in_room');
        return;
      }
      final code = _makeCode();
      if (code == null) {
        _fail(ws, 'server_busy');
        return;
      }
      final room = _Room(code);
      final member = _addMember(room, msg['name']);
      room.host = member.pid;
      _rooms[code] = room;
      _attach(ws, room, member);
      return;
    }

    if (t == 'join') {
      if (ctx != null) {
        _fail(ws, 'already_in_room');
        return;
      }
      final room = _rooms[_str(msg['code']).toUpperCase()];
      if (room == null) {
        _fail(ws, 'room_not_found');
        return;
      }
      final g = room.game;
      if (g != null && g.winner == null) {
        _fail(ws, 'game_in_progress');
        return;
      }
      if (room.members.length >= maxPlayers) {
        _fail(ws, 'room_full');
        return;
      }
      _attach(ws, room, _addMember(room, msg['name']));
      return;
    }

    if (t == 'resume') {
      final room = _rooms[_str(msg['code']).toUpperCase()];
      if (room == null) {
        _fail(ws, 'room_not_found');
        return;
      }
      final member = _findByToken(room, _str(msg['token']));
      if (member == null) {
        _fail(ws, 'bad_token');
        return;
      }
      _attach(ws, room, member);
      return;
    }

    if (ctx == null) {
      _fail(ws, 'not_in_room');
      return;
    }
    final room = ctx.room;
    final member = ctx.member;
    room.lastActive = DateTime.now().millisecondsSinceEpoch;

    if (t == 'emote') {
      final e = _str(msg['e']);
      if (!kEmotes.contains(e)) return;
      final now = DateTime.now().millisecondsSinceEpoch;
      if (now - member.lastEmote < 1200) return;
      member.lastEmote = now;
      for (final m in room.members.values) {
        _send(m.ws, <String, dynamic>{
          't': 'emote',
          'pid': member.pid,
          'e': e,
        });
      }
      return;
    }

    if (t == 'start') {
      if (room.host != member.pid) {
        _fail(ws, 'host_only');
        return;
      }
      final cur = room.game;
      if (cur != null && cur.winner == null) {
        _fail(ws, 'already_started');
        return;
      }
      final online = room.members.values.where((m) => m.ws != null).toList();
      if (online.length < minPlayers) {
        _fail(ws, 'need_more_players');
        return;
      }
      final carry = (cur != null && cur.winner != null && cur.matchWinner == null)
          ? Map<String, int>.of(cur.scores)
          : null;
      final round = (carry != null && cur != null) ? cur.round + 1 : 1;
      room.game = UnoEngine(
        online.map((m) => m.pid).toList(),
        _rng,
        carry: carry,
        round: round,
      );
      room.members.removeWhere((_, m) => m.ws == null);
      _broadcastRoom(room);
      _broadcastState(room);
      return;
    }

    if (t == 'leave') {
      final c = _ctx.remove(ws);
      if (c != null) _doLeave(c);
      return;
    }

    final g = room.game;
    if (g == null) {
      _fail(ws, 'not_started');
      return;
    }

    String? err;
    if (t == 'play') {
      final card = msg['card'] is num ? (msg['card'] as num).toInt() : -1;
      final color = msg['color'] is String ? msg['color'] as String : null;
      final target = msg['target'] is String ? msg['target'] as String : null;
      err = g.play(member.pid, card, chosen: color, target: target);
    } else if (t == 'roulette') {
      final color = msg['color'] is String ? msg['color'] as String : null;
      err = g.spin(member.pid, color);
    } else if (t == 'draw') {
      err = g.draw(member.pid);
    } else if (t == 'pass') {
      err = g.pass(member.pid);
    } else if (t == 'uno') {
      err = g.callUno(member.pid);
    } else if (t == 'catch') {
      err = g.catchUno(member.pid);
    } else {
      err = 'unknown_action';
    }
    if (err != null) {
      _fail(ws, err);
      return;
    }
    _broadcastState(room);
  }

  void _sweep() {
    final now = DateTime.now().millisecondsSinceEpoch;
    _rooms.removeWhere((_, room) {
      final anyOnline = room.members.values.any((m) => m.ws != null);
      final drop = !anyOnline && now - room.lastActive > roomIdleMs;
      if (drop) room.turnTimer?.cancel();
      return drop;
    });
  }
}
