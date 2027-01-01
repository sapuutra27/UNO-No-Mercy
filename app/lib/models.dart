class UnoCard {
  final int id;
  final String color;
  final String type;
  final int value;

  const UnoCard({
    required this.id,
    required this.color,
    required this.type,
    required this.value,
  });

  factory UnoCard.fromJson(Map<String, dynamic> j) => UnoCard(
        id: (j['id'] as num).toInt(),
        color: j['color'] as String,
        type: j['type'] as String,
        value: (j['value'] as num).toInt(),
      );

  bool get isWild => color == 'W';
  bool get isSeven => type == 'num' && value == 7;
}

class Seat {
  final String pid;
  final int count;
  final bool out;
  final int score;

  const Seat({
    required this.pid,
    required this.count,
    required this.out,
    this.score = 0,
  });

  factory Seat.fromJson(Map<String, dynamic> j) => Seat(
        pid: j['pid'] as String,
        count: (j['count'] as num).toInt(),
        out: j['out'] as bool,
        score: (j['score'] as num?)?.toInt() ?? 0,
      );
}

class GameView {
  final List<Seat> seats;
  final List<UnoCard> hand;
  final Set<int> playable;
  final UnoCard top;
  final String color;
  final String turn;
  final int dir;
  final int pending;
  final int drawCount;
  final bool drewThisTurn;
  final bool roulette;
  final String? winner;
  final int round;
  final int gain;
  final String? matchWinner;
  final String? unoPid;
  final int turnMs;
  final int turnLeft;
  final int turnSeq;
  final int pauseLeft;
  final List<UnoCard> reveal;
  final String? revealTo;

  const GameView({
    required this.seats,
    required this.hand,
    required this.playable,
    required this.top,
    required this.color,
    required this.turn,
    required this.dir,
    required this.pending,
    required this.drawCount,
    required this.drewThisTurn,
    this.roulette = false,
    required this.winner,
    this.round = 1,
    this.gain = 0,
    this.matchWinner,
    this.unoPid,
    this.turnMs = 0,
    this.turnLeft = 0,
    this.turnSeq = 0,
    this.pauseLeft = 0,
    this.reveal = const <UnoCard>[],
    this.revealTo,
  });

  factory GameView.fromJson(Map<String, dynamic> j) => GameView(
        seats: (j['players'] as List)
            .map((e) => Seat.fromJson(e as Map<String, dynamic>))
            .toList(),
        hand: (j['hand'] as List)
            .map((e) => UnoCard.fromJson(e as Map<String, dynamic>))
            .toList(),
        playable: (j['playable'] as List).map((e) => (e as num).toInt()).toSet(),
        top: UnoCard.fromJson(j['top'] as Map<String, dynamic>),
        color: j['color'] as String,
        turn: j['turn'] as String,
        dir: (j['dir'] as num).toInt(),
        pending: (j['pending'] as num).toInt(),
        drawCount: (j['drawCount'] as num).toInt(),
        drewThisTurn: j['drewThisTurn'] as bool,
        roulette: (j['roulette'] as bool?) ?? false,
        winner: j['winner'] as String?,
        round: (j['round'] as num?)?.toInt() ?? 1,
        gain: (j['gain'] as num?)?.toInt() ?? 0,
        matchWinner: j['matchWinner'] as String?,
        unoPid: j['unoPid'] as String?,
        turnMs: (j['turnMs'] as num?)?.toInt() ?? 0,
        turnLeft: (j['turnLeft'] as num?)?.toInt() ?? 0,
        turnSeq: (j['turnSeq'] as num?)?.toInt() ?? 0,
        pauseLeft: (j['pauseLeft'] as num?)?.toInt() ?? 0,
        reveal: ((j['reveal'] as List?) ?? const <dynamic>[])
            .map((e) => UnoCard.fromJson(e as Map<String, dynamic>))
            .toList(),
        revealTo: j['revealTo'] as String?,
      );
}

class Member {
  final String pid;
  final String name;
  final bool online;

  const Member({required this.pid, required this.name, required this.online});

  factory Member.fromJson(Map<String, dynamic> j) => Member(
        pid: j['pid'] as String,
        name: j['name'] as String,
        online: j['online'] as bool,
      );
}

class RoomInfo {
  final String code;
  final String? host;
  final bool started;
  final List<Member> members;

  const RoomInfo({
    required this.code,
    required this.host,
    required this.started,
    required this.members,
  });

  factory RoomInfo.fromJson(Map<String, dynamic> j) => RoomInfo(
        code: j['code'] as String,
        host: j['host'] as String?,
        started: j['started'] as bool,
        members: (j['members'] as List)
            .map((e) => Member.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}
