const http = require('http');
const crypto = require('crypto');
const { WebSocketServer } = require('ws');
const game = require('./game');

const PORT = process.env.PORT || 8080;
const MAX_PLAYERS = 6;
const MIN_PLAYERS = 2;
const ROOM_IDLE_MS = 15 * 60 * 1000;
const CODE_CHARS = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';

const rooms = new Map();

const server = http.createServer((req, res) => {
  res.writeHead(200, { 'Content-Type': 'text/plain' });
  res.end('unomercy-server ok');
});
const wss = new WebSocketServer({ server });

function makeCode() {
  for (let attempt = 0; attempt < 50; attempt++) {
    let code = '';
    for (let i = 0; i < 5; i++) code += CODE_CHARS[crypto.randomInt(CODE_CHARS.length)];
    if (!rooms.has(code)) return code;
  }
  return null;
}

function send(ws, msg) {
  if (ws && ws.readyState === 1) ws.send(JSON.stringify(msg));
}

function cleanName(name) {
  const n = String(name || '').replace(/[^\p{L}\p{N} _-]/gu, '').trim().slice(0, 16);
  return n || 'Pemain';
}

function broadcastRoom(room) {
  const members = [];
  for (const m of room.members.values()) {
    members.push({ pid: m.pid, name: m.name, online: !!m.ws });
  }
  const msg = { t: 'room', code: room.code, host: room.host, started: !!room.game, members };
  for (const m of room.members.values()) send(m.ws, msg);
}

function armTurn(room) {
  if (room.turnTimer) clearTimeout(room.turnTimer);
  room.turnTimer = null;
  const g = room.game;
  if (!g || g.winner) return;
  room.turnTimer = setTimeout(() => {
    if (room.game !== g || g.winner) return;
    if (game.turnLeft(g) > 0) return armTurn(room);
    game.timeout(g);
    broadcastState(room);
  }, game.turnLeft(g) + 50);
}

function dropRoom(code) {
  const room = rooms.get(code);
  if (room && room.turnTimer) clearTimeout(room.turnTimer);
  rooms.delete(code);
}

function broadcastState(room) {
  if (!room.game) return;
  const events = room.game.events;
  room.game.events = [];
  for (const m of room.members.values()) {
    send(m.ws, { t: 'state', state: game.viewFor(room.game, m.pid), events });
  }
  armTurn(room);
}

function findByToken(room, token) {
  for (const m of room.members.values()) {
    if (m.token === token) return m;
  }
  return null;
}

function attach(ws, room, member) {
  if (member.ws && member.ws !== ws) {
    member.ws.ctx = null;
    member.ws.close();
  }
  member.ws = ws;
  ws.ctx = { room, member };
  room.lastActive = Date.now();
  send(ws, { t: 'joined', code: room.code, pid: member.pid, token: member.token });
  broadcastRoom(room);
  if (room.game) {
    send(ws, { t: 'state', state: game.viewFor(room.game, member.pid), events: [] });
  }
}

const EMOTES = new Set([
  '😂',
  '😭',
  '😎',
  '😈',
  '😝',
  '😀',
  '😅',
  '🤣',
  '😍',
  '🥰',
  '😘',
  '😜',
  '🤪',
  '🤔',
  '😏',
  '😴',
  '😡',
  '🤬',
  '😱',
  '😳',
  '🥺',
  '😢',
  '🤯',
  '😬',
  '🙄',
  '😤',
  '🥳',
  '🤩',
  '🤡',
  '💀',
  '👻',
  '👍',
  '👎',
  '👏',
  '🙏',
  '💪',
  '🔥',
  '❤️',
  '💔',
  '🎉',
  '💯',
  '🤝',
  '🙈',
  '🍀',
  '👀'
]);
const EMOTE_COOLDOWN_MS = 1200;

function addMember(room, name) {
  const member = {
    pid: crypto.randomBytes(4).toString('hex'),
    token: crypto.randomBytes(16).toString('hex'),
    name: cleanName(name),
    ws: null,
    lastEmote: 0
  };
  room.members.set(member.pid, member);
  return member;
}

function handle(ws, msg) {
  if (!msg || typeof msg.t !== 'string') return;

  if (msg.t === 'create') {
    if (ws.ctx) return send(ws, { t: 'error', msg: 'already_in_room' });
    const code = makeCode();
    if (!code) return send(ws, { t: 'error', msg: 'server_busy' });
    const room = { code, host: null, members: new Map(), game: null, turnTimer: null, lastActive: Date.now() };
    const member = addMember(room, msg.name);
    room.host = member.pid;
    rooms.set(code, room);
    return attach(ws, room, member);
  }

  if (msg.t === 'join') {
    if (ws.ctx) return send(ws, { t: 'error', msg: 'already_in_room' });
    const room = rooms.get(String(msg.code || '').toUpperCase());
    if (!room) return send(ws, { t: 'error', msg: 'room_not_found' });
    if (room.game && !room.game.winner) return send(ws, { t: 'error', msg: 'game_in_progress' });
    if (room.members.size >= MAX_PLAYERS) return send(ws, { t: 'error', msg: 'room_full' });
    const member = addMember(room, msg.name);
    return attach(ws, room, member);
  }

  if (msg.t === 'resume') {
    const room = rooms.get(String(msg.code || '').toUpperCase());
    if (!room) return send(ws, { t: 'error', msg: 'room_not_found' });
    const member = findByToken(room, String(msg.token || ''));
    if (!member) return send(ws, { t: 'error', msg: 'bad_token' });
    return attach(ws, room, member);
  }

  const ctx = ws.ctx;
  if (!ctx) return send(ws, { t: 'error', msg: 'not_in_room' });
  const { room, member } = ctx;
  room.lastActive = Date.now();

  if (msg.t === 'emote') {
    const e = typeof msg.e === 'string' ? msg.e : '';
    if (!EMOTES.has(e)) return;
    const now = Date.now();
    if (now - member.lastEmote < EMOTE_COOLDOWN_MS) return;
    member.lastEmote = now;
    for (const m of room.members.values()) {
      if (m.ws) send(m.ws, { t: 'emote', pid: member.pid, e });
    }
    return;
  }

  if (msg.t === 'start') {
    if (room.host !== member.pid) return send(ws, { t: 'error', msg: 'host_only' });
    if (room.game && !room.game.winner) return send(ws, { t: 'error', msg: 'already_started' });
    const online = [...room.members.values()].filter((m) => m.ws);
    if (online.length < MIN_PLAYERS) return send(ws, { t: 'error', msg: 'need_more_players' });
    const prev = room.game;
    const carry = prev && prev.winner && !prev.matchWinner ? prev.scores : null;
    room.game = game.createGame(online.map((m) => m.pid), Math.random, {
      carry,
      round: carry ? prev.round + 1 : 1
    });
    for (const m of [...room.members.values()]) {
      if (!m.ws) room.members.delete(m.pid);
    }
    broadcastRoom(room);
    return broadcastState(room);
  }

  if (msg.t === 'leave') {
    return leave(ws);
  }

  if (!room.game) return send(ws, { t: 'error', msg: 'not_started' });

  let result;
  if (msg.t === 'play') {
    result = game.play(room.game, member.pid, Number(msg.card), { color: msg.color, target: msg.target });
  } else if (msg.t === 'roulette') {
    result = game.spin(room.game, member.pid, msg.color);
  } else if (msg.t === 'draw') {
    result = game.draw(room.game, member.pid);
  } else if (msg.t === 'pass') {
    result = game.pass(room.game, member.pid);
  } else if (msg.t === 'uno') {
    result = game.callUno(room.game, member.pid);
  } else if (msg.t === 'catch') {
    result = game.catchUno(room.game, member.pid);
  } else {
    return send(ws, { t: 'error', msg: 'unknown_action' });
  }
  if (result.error) return send(ws, { t: 'error', msg: result.error });
  broadcastState(room);
}

function leave(ws) {
  const ctx = ws.ctx;
  if (!ctx) return;
  const { room, member } = ctx;
  ws.ctx = null;
  member.ws = null;
  if (!room.game || room.game.winner) {
    room.members.delete(member.pid);
    if (room.host === member.pid) {
      const next = room.members.values().next().value;
      room.host = next ? next.pid : null;
    }
  }
  if (room.members.size === 0) dropRoom(room.code);
  else broadcastRoom(room);
}

wss.on('connection', (ws) => {
  ws.ctx = null;
  ws.alive = true;
  ws.on('pong', () => {
    ws.alive = true;
  });
  ws.on('message', (data) => {
    if (data.length > 2048) return;
    let msg;
    try {
      msg = JSON.parse(data.toString());
    } catch (e) {
      return;
    }
    try {
      handle(ws, msg);
    } catch (e) {
      console.error('handler error', e);
      send(ws, { t: 'error', msg: 'internal' });
    }
  });
  ws.on('close', () => {
    const ctx = ws.ctx;
    if (!ctx) return;
    ctx.member.ws = null;
    ws.ctx = null;
    if (!ctx.room.game || ctx.room.game.winner) {
      leave({ ctx: { room: ctx.room, member: ctx.member } });
    } else {
      broadcastRoom(ctx.room);
    }
  });
});

setInterval(() => {
  for (const ws of wss.clients) {
    if (!ws.alive) {
      ws.terminate();
      continue;
    }
    ws.alive = false;
    ws.ping();
  }
  const now = Date.now();
  for (const [code, room] of rooms) {
    const anyOnline = [...room.members.values()].some((m) => m.ws);
    if (!anyOnline && now - room.lastActive > ROOM_IDLE_MS) dropRoom(code);
  }
}, 30000);

server.listen(PORT, () => {
  console.log('listening on ' + PORT);
});
