const COLORS = ['R', 'Y', 'G', 'B'];
const MERCY_LIMIT = 25;
const HAND_SIZE = 7;
const TARGET_SCORE = 1000;
const MERCY_BONUS = 250;
const TURN_LIMIT_MS = 20000;
const DRAW_VALUE = { draw2: 2, draw4: 4, wrev4: 4, wdraw6: 6, wdraw10: 10 };

const DECK_CONFIG = {
  numberCopies: 2,
  perColor: { skip: 3, skipall: 2, reverse: 3, draw2: 3, draw4: 2, discardall: 3 },
  wild: { wrev4: 8, wdraw6: 4, wdraw10: 4, roulette: 8 }
};

function buildDeck() {
  const deck = [];
  let id = 0;
  for (const color of COLORS) {
    for (let v = 0; v <= 9; v++) {
      for (let i = 0; i < DECK_CONFIG.numberCopies; i++) {
        deck.push({ id: id++, color, type: 'num', value: v });
      }
    }
    for (const type of Object.keys(DECK_CONFIG.perColor)) {
      for (let i = 0; i < DECK_CONFIG.perColor[type]; i++) {
        deck.push({ id: id++, color, type, value: -1 });
      }
    }
  }
  for (const type of Object.keys(DECK_CONFIG.wild)) {
    for (let i = 0; i < DECK_CONFIG.wild[type]; i++) {
      deck.push({ id: id++, color: 'W', type, value: -1 });
    }
  }
  return deck;
}

function shuffle(arr, rng) {
  for (let i = arr.length - 1; i > 0; i--) {
    const j = Math.floor(rng() * (i + 1));
    const t = arr[i];
    arr[i] = arr[j];
    arr[j] = t;
  }
  return arr;
}

function cardPoints(c) {
  if (c.type === 'num') return c.value;
  if (c.color === 'W') return 50;
  return 20;
}

function topCard(s) {
  return s.discard[s.discard.length - 1];
}

function ensureDraw(s) {
  if (s.draw.length > 0) return;
  if (s.discard.length <= 1) return;
  const top = s.discard.pop();
  s.draw = shuffle(s.discard, s.rng);
  s.discard = [top];
}

function drawCards(s, player, n) {
  for (let i = 0; i < n; i++) {
    ensureDraw(s);
    if (s.draw.length === 0) break;
    player.hand.push(s.draw.pop());
  }
  ensureDraw(s);
}

function activePlayers(s) {
  return s.players.filter((p) => !p.out);
}

function nextIndex(s, from, steps) {
  let idx = from;
  const n = s.players.length;
  for (let k = 0; k < steps; k++) {
    do {
      idx = (idx + s.dir + n) % n;
    } while (s.players[idx].out);
  }
  return idx;
}

function restartTurn(s) {
  s.turnSeq += 1;
  s.turnDeadline = Date.now() + TURN_LIMIT_MS;
}

function turnLeft(s) {
  if (s.winner !== null) return 0;
  return Math.min(TURN_LIMIT_MS, Math.max(0, s.turnDeadline - Date.now()));
}

function pauseLeft(s) {
  if (s.winner !== null) return 0;
  return Math.max(0, s.pauseUntil - Date.now());
}

function revealTotalMs(n) {
  const show = n <= 4 ? 640 : n <= 8 ? 440 : 260;
  return 700 + n * (2 * 460 + show + 160) + 250;
}

function pause(s, ms) {
  s.pauseUntil = Date.now() + ms;
  s.turnDeadline = s.pauseUntil + TURN_LIMIT_MS;
}

function advance(s, steps) {
  s.turn = nextIndex(s, s.turn, steps);
  s.drewThisTurn = false;
  s.drawnId = null;
  restartTurn(s);
}

function win(s, id) {
  s.winner = id;
  s.unoRisk = null;
  let gain = 0;
  for (const p of s.players) {
    if (p.id === id) continue;
    gain += p.out ? MERCY_BONUS : p.hand.reduce((a, c) => a + cardPoints(c), 0);
  }
  s.roundGain = gain;
  s.scores[id] = (s.scores[id] || 0) + gain;
  if (s.scores[id] >= TARGET_SCORE) s.matchWinner = id;
  s.events.push({ t: 'win', pid: id, gain });
}

function checkMercy(s) {
  for (const p of s.players) {
    if (!p.out && p.hand.length >= MERCY_LIMIT) {
      p.out = true;
      s.draw.unshift(...p.hand);
      p.hand = [];
      s.events.push({ t: 'mercy', pid: p.id });
    }
  }
  const alive = activePlayers(s);
  if (alive.length === 1 && s.winner === null) win(s, alive[0].id);
  if (s.players[s.turn].out && s.winner === null) {
    s.roulette = false;
    s.turn = nextIndex(s, s.turn, 1);
    s.drewThisTurn = false;
    s.drawnId = null;
    restartTurn(s);
  }
}

function canPlay(s, card) {
  if (s.roulette) return false;
  if (s.pending > 0) {
    const v = DRAW_VALUE[card.type];
    return v !== undefined && v >= s.pendingMin;
  }
  if (card.color === 'W') return true;
  if (card.color === s.color) return true;
  const top = topCard(s);
  if (card.type === 'num') return top.type === 'num' && top.value === card.value;
  return top.type === card.type;
}

function isPlayable(s, card) {
  if (s.drewThisTurn && s.drawnId !== null && card.id !== s.drawnId) return false;
  return canPlay(s, card);
}

function createGame(playerIds, rng = Math.random, opts = {}) {
  const carry = opts.carry || {};
  const scores = {};
  for (const id of playerIds) scores[id] = carry[id] || 0;
  const s = {
    rng,
    scores,
    round: opts.round || 1,
    matchWinner: null,
    roundGain: 0,
    unoRisk: null,
    drawnId: null,
    players: playerIds.map((id) => ({ id, hand: [], out: false })),
    draw: shuffle(buildDeck(), rng),
    discard: [],
    turn: 0,
    dir: 1,
    color: null,
    pending: 0,
    pendingMin: 0,
    drewThisTurn: false,
    roulette: false,
    winner: null,
    turnSeq: 0,
    turnDeadline: 0,
    pauseUntil: 0,
    reveal: [],
    revealTo: null,
    events: []
  };
  for (let i = 0; i < HAND_SIZE; i++) {
    for (const p of s.players) drawCards(s, p, 1);
  }
  let first = s.draw.pop();
  while (first.type !== 'num') {
    s.draw.unshift(first);
    first = s.draw.pop();
  }
  s.discard.push(first);
  s.color = first.color;
  restartTurn(s);
  return s;
}

function rotateHands(s) {
  const order = [];
  let idx = s.turn;
  do {
    order.push(idx);
    idx = nextIndex(s, idx, 1);
  } while (idx !== s.turn);
  const hands = order.map((i) => s.players[i].hand);
  for (let k = 0; k < order.length; k++) {
    s.players[order[(k + 1) % order.length]].hand = hands[k];
  }
}

function applyDraw(s, card) {
  s.pending += DRAW_VALUE[card.type];
  s.pendingMin = DRAW_VALUE[card.type];
}

function play(s, pid, cardId, opts = {}) {
  if (s.winner !== null) return { error: 'game_over' };
  const me = s.players[s.turn];
  if (me.id !== pid) return { error: 'not_your_turn' };
  if (pauseLeft(s) > 0) return { error: 'paused' };
  if (s.roulette) return { error: 'pick_color' };
  const pos = me.hand.findIndex((c) => c.id === cardId);
  if (pos < 0) return { error: 'no_such_card' };
  const card = me.hand[pos];
  if (!canPlay(s, card)) return { error: 'illegal_card' };
  if (s.drewThisTurn && s.drawnId !== null && card.id !== s.drawnId) return { error: 'must_play_drawn' };
  const needsColor = card.color === 'W' && card.type !== 'roulette';
  if (needsColor && !COLORS.includes(opts.color)) return { error: 'color_required' };
  let target = null;
  if (card.type === 'num' && card.value === 7) {
    target = s.players.find((p) => p.id === opts.target && !p.out && p.id !== pid);
    if (!target && activePlayers(s).length > 1) return { error: 'target_required' };
  }

  s.unoRisk = null;
  s.reveal = [];
  s.revealTo = null;
  me.hand.splice(pos, 1);
  s.discard.push(card);
  if (needsColor) s.color = opts.color;
  else if (card.color !== 'W') s.color = card.color;
  s.events.push({ t: 'play', pid, card: card.id });

  const alive = activePlayers(s).length;
  let steps = 1;

  switch (card.type) {
    case 'num':
      if (card.value === 0) rotateHands(s);
      if (card.value === 7 && target) {
        const tmp = me.hand;
        me.hand = target.hand;
        target.hand = tmp;
      }
      break;
    case 'skip':
      steps = 2;
      break;
    case 'skipall':
      steps = 0;
      break;
    case 'reverse':
      s.dir = -s.dir;
      if (alive === 2) steps = 2;
      break;
    case 'draw2':
    case 'draw4':
    case 'wdraw6':
    case 'wdraw10':
      applyDraw(s, card);
      break;
    case 'wrev4':
      s.dir = -s.dir;
      applyDraw(s, card);
      if (alive === 2) steps = 2;
      break;
    case 'discardall': {
      const keep = [];
      for (const c of me.hand) {
        if (c.color === card.color) s.discard.splice(s.discard.length - 1, 0, c);
        else keep.push(c);
      }
      me.hand = keep;
      break;
    }
    case 'roulette':
      s.roulette = true;
      break;
  }

  if (me.hand.length === 0 && !me.out) {
    win(s, me.id);
    return { ok: true };
  }

  s.unoRisk = me.hand.length === 1 && !me.out ? me.id : null;
  checkMercy(s);
  if (s.winner !== null) return { ok: true };
  advance(s, steps);
  return { ok: true };
}

function spin(s, pid, color) {
  if (s.winner !== null) return { error: 'game_over' };
  const me = s.players[s.turn];
  if (me.id !== pid) return { error: 'not_your_turn' };
  if (!s.roulette) return { error: 'no_roulette' };
  if (!COLORS.includes(color)) return { error: 'color_required' };

  s.unoRisk = null;
  s.roulette = false;
  s.color = color;
  const shown = [];
  let guard = 0;
  while (guard++ < 500) {
    ensureDraw(s);
    if (s.draw.length === 0) break;
    const c = s.draw.pop();
    me.hand.push(c);
    shown.push(c);
    if (c.color === color) break;
  }
  ensureDraw(s);
  s.reveal = shown;
  s.revealTo = me.id;
  s.events.push({ t: 'roulette', pid, n: shown.length });
  checkMercy(s);
  if (s.winner === null && !me.out) {
    advance(s, 1);
    pause(s, revealTotalMs(shown.length));
  }
  return { ok: true };
}

function draw(s, pid) {
  if (s.winner !== null) return { error: 'game_over' };
  const me = s.players[s.turn];
  if (me.id !== pid) return { error: 'not_your_turn' };
  if (pauseLeft(s) > 0) return { error: 'paused' };
  if (s.roulette) return { error: 'pick_color' };
  if (s.drewThisTurn) return { error: 'already_drew' };

  s.unoRisk = null;
  s.drawnId = null;

  if (s.pending > 0) {
    drawCards(s, me, s.pending);
    s.events.push({ t: 'penalty', pid, n: s.pending });
    s.pending = 0;
    s.pendingMin = 0;
    checkMercy(s);
    if (s.winner !== null) return { ok: true };
    if (!me.out) advance(s, 1);
    return { ok: true };
  }

  let found = false;
  let guard = 0;
  while (guard++ < 500) {
    ensureDraw(s);
    if (s.draw.length === 0) break;
    const c = s.draw.pop();
    me.hand.push(c);
    if (canPlay(s, c)) {
      found = true;
      s.drawnId = c.id;
      break;
    }
  }
  ensureDraw(s);
  s.events.push({ t: 'draw', pid });
  checkMercy(s);
  if (s.winner !== null) return { ok: true };
  if (me.out) return { ok: true };
  if (!found) {
    advance(s, 1);
    return { ok: true };
  }
  s.drewThisTurn = true;
  restartTurn(s);
  return { ok: true };
}

function timeout(s) {
  if (s.winner !== null) return { error: 'game_over' };
  s.pauseUntil = 0;
  const pid = s.players[s.turn].id;
  s.events.push({ t: 'timeout', pid });
  if (s.roulette) return spin(s, pid, COLORS[Math.floor(s.rng() * COLORS.length)]);
  if (!s.drewThisTurn) {
    const r = draw(s, pid);
    if (r.error) return r;
    if (s.winner !== null) return { ok: true };
  }
  if (s.drewThisTurn && s.winner === null && s.players[s.turn].id === pid) advance(s, 1);
  return { ok: true };
}

function pass(s, pid) {
  if (s.winner !== null) return { error: 'game_over' };
  const me = s.players[s.turn];
  if (me.id !== pid) return { error: 'not_your_turn' };
  if (pauseLeft(s) > 0) return { error: 'paused' };
  if (!s.drewThisTurn) return { error: 'draw_first' };
  if (s.drawnId !== null) {
    const c = me.hand.find((x) => x.id === s.drawnId);
    if (c && canPlay(s, c)) return { error: 'must_play_drawn' };
  }
  advance(s, 1);
  return { ok: true };
}

function callUno(s, pid) {
  if (s.winner !== null) return { error: 'game_over' };
  if (s.unoRisk !== pid) return { error: 'no_uno' };
  s.unoRisk = null;
  s.events.push({ t: 'uno', pid });
  return { ok: true };
}

function catchUno(s, by) {
  if (s.winner !== null) return { error: 'game_over' };
  const catcher = s.players.find((p) => p.id === by);
  const targetId = s.unoRisk;
  if (!catcher || catcher.out || targetId === null || targetId === by) return { error: 'no_catch' };
  const victim = s.players.find((p) => p.id === targetId);
  s.unoRisk = null;
  if (!victim) return { error: 'no_catch' };
  drawCards(s, victim, 2);
  s.events.push({ t: 'uno_catch', pid: targetId, by, n: 2 });
  checkMercy(s);
  return { ok: true };
}

function viewFor(s, pid) {
  const me = s.players.find((p) => p.id === pid);
  const mine = me ? me.hand : [];
  const myTurn = s.winner === null && s.players[s.turn].id === pid;
  return {
    players: s.players.map((p) => ({ pid: p.id, count: p.hand.length, out: p.out, score: s.scores[p.id] || 0 })),
    hand: mine,
    playable: myTurn ? mine.filter((c) => isPlayable(s, c)).map((c) => c.id) : [],
    top: topCard(s),
    color: s.color,
    turn: s.players[s.turn].id,
    dir: s.dir,
    pending: s.pending,
    drawCount: s.draw.length,
    drewThisTurn: s.drewThisTurn,
    roulette: s.roulette && s.winner === null,
    winner: s.winner,
    round: s.round,
    gain: s.roundGain,
    matchWinner: s.matchWinner,
    unoPid: s.winner === null ? s.unoRisk : null,
    turnMs: s.winner === null ? TURN_LIMIT_MS : 0,
    turnLeft: turnLeft(s),
    pauseLeft: pauseLeft(s),
    reveal: s.reveal.slice(),
    revealTo: s.revealTo,
    turnSeq: s.turnSeq
  };
}

module.exports = {
  COLORS,
  MERCY_LIMIT,
  TARGET_SCORE,
  MERCY_BONUS,
  TURN_LIMIT_MS,
  turnLeft,
  pauseLeft,
  timeout,
  cardPoints,
  buildDeck,
  createGame,
  canPlay,
  play,
  draw,
  spin,
  pass,
  callUno,
  catchUno,
  viewFor
};
