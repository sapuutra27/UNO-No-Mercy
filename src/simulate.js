const g = require('./game');

function seeded(seed) {
  let a = seed >>> 0;
  return () => {
    a = (a + 0x6d2b79f5) >>> 0;
    let t = a;
    t = Math.imul(t ^ (t >>> 15), t | 1);
    t ^= t + Math.imul(t ^ (t >>> 7), t | 61);
    return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
  };
}

function total(s) {
  let n = s.draw.length + s.discard.length;
  for (const p of s.players) n += p.hand.length;
  return n;
}

function runGame(seed, count) {
  const rng = seeded(seed);
  const ids = [];
  for (let i = 0; i < count; i++) ids.push('p' + i);
  const s = g.createGame(ids, rng);
  const expected = g.buildDeck().length;
  let steps = 0;
  while (s.winner === null && steps++ < 4000) {
    const pid = s.players[s.turn].id;
    const v = g.viewFor(s, pid);
    let r;
    if (s.unoRisk !== null && s.unoRisk !== pid && rng() < 0.5) {
      const rc = g.catchUno(s, pid);
      if (rc.error) throw new Error('seed ' + seed + ' catch error ' + rc.error);
      if (total(s) !== expected) throw new Error('seed ' + seed + ' kartu hilang setelah catch');
      if (s.winner !== null) break;
    } else if (s.unoRisk === pid && rng() < 0.5) {
      const ru = g.callUno(s, pid);
      if (ru.error) throw new Error('seed ' + seed + ' uno error ' + ru.error);
    }
    if (s.roulette) {
      r = g.spin(s, pid, g.COLORS[Math.floor(rng() * 4)]);
      s.pauseUntil = 0;
    } else if (v.drewThisTurn && v.playable.length === 0) {
      r = g.pass(s, pid);
    } else if (v.playable.length > 0 && (v.drewThisTurn || rng() < 0.9)) {
      const pickId = v.playable[Math.floor(rng() * v.playable.length)];
      const card = v.hand.find((c) => c.id === pickId);
      const others = s.players.filter((p) => !p.out && p.id !== pid);
      r = g.play(s, pid, card.id, {
        color: g.COLORS[Math.floor(rng() * 4)],
        target: others.length ? others[Math.floor(rng() * others.length)].id : undefined
      });
    } else {
      r = g.draw(s, pid);
    }
    if (r.error) throw new Error('seed ' + seed + ' error ' + r.error);
    if (total(s) !== expected) throw new Error('seed ' + seed + ' kartu hilang/bertambah: ' + total(s));
  }
  if (s.winner !== null) {
    let expectedGain = 0;
    for (const p of s.players) {
      if (p.id === s.winner) continue;
      expectedGain += p.out ? g.MERCY_BONUS : p.hand.reduce((a, c) => a + g.cardPoints(c), 0);
    }
    if (s.roundGain !== expectedGain || s.scores[s.winner] !== expectedGain) {
      throw new Error('seed ' + seed + ' skor salah');
    }
  }
  return { done: s.winner !== null, steps };
}

let finished = 0;
let stuck = 0;
let maxSteps = 0;
const games = 600;
for (let i = 0; i < games; i++) {
  const r = runGame(i + 1, 2 + (i % 5));
  if (r.done) finished++;
  else stuck++;
  if (r.steps > maxSteps) maxSteps = r.steps;
}
function testTimeout() {
  const ids = ['a', 'b', 'c'];
  const expected = g.buildDeck().length;
  for (let seed = 1; seed <= 200; seed++) {
    const s = g.createGame(ids, seeded(seed));
    for (let k = 0; k < 40 && s.winner === null; k++) {
      const before = s.turn;
      const seq = s.turnSeq;
      const handBefore = s.players[before].hand.length;
      s.turnDeadline = Date.now() - 1;
      if (g.turnLeft(s) !== 0) throw new Error('turnLeft harus 0');
      const r = g.timeout(s);
      if (r.error) throw new Error('timeout error ' + r.error);
      if (s.winner !== null) break;
      if (s.turn === before && !s.players[before].out) throw new Error('giliran tidak pindah setelah timeout');
      if (s.drewThisTurn) throw new Error('drewThisTurn harus false setelah timeout');
      if (s.turnSeq === seq) throw new Error('timer tidak di-restart');
      if (s.players[before].hand.length <= handBefore && !s.players[before].out) throw new Error('kartu tidak ditarik');
      if (g.turnLeft(s) <= 0) throw new Error('timer baru harus > 0');
      let n = s.draw.length + s.discard.length;
      for (const p of s.players) n += p.hand.length;
      if (n !== expected) throw new Error('kartu hilang saat timeout');
      s.events = [];
    }
  }
  const s2 = g.createGame(ids, seeded(7));
  const v = g.viewFor(s2, 'a');
  if (v.turnMs !== g.TURN_LIMIT_MS || v.turnLeft <= 0 || v.turnSeq < 1) throw new Error('view timer salah');
  console.log('tes timeout: ok');
}
testTimeout();

function testRoulette() {
  const s = g.createGame(['a', 'b', 'c'], seeded(3));
  const card = { id: 9999, color: 'W', type: 'roulette', value: -1 };
  s.players[0].hand.push(card);
  const before = s.color;
  const r = g.play(s, 'a', card.id);
  if (r.error) throw new Error('roulette tanpa warna ditolak: ' + r.error);
  if (!s.roulette || s.players[s.turn].id !== 'b' || s.color !== before) throw new Error('roulette harus menunggu korban');
  if (g.draw(s, 'b').error !== 'pick_color') throw new Error('korban tidak boleh tarik biasa');
  const handBefore = s.players[1].hand.length;
  const res = g.spin(s, 'b', 'G');
  if (res.error) throw new Error('spin error ' + res.error);
  const hand = s.players[1].hand;
  if (hand.length <= handBefore || hand[hand.length - 1].color !== 'G') throw new Error('harus tarik sampai warna pilihan');
  if (s.roulette || s.color !== 'G' || s.players[s.turn].id !== 'c') throw new Error('giliran setelah roulette salah');
  if (g.pauseLeft(s) <= 0) throw new Error('harus jeda setelah roulette');
  if (g.draw(s, 'c').error !== 'paused') throw new Error('input harus ditolak saat jeda');
  const view = g.viewFor(s, 'c');
  if (view.turnLeft !== g.TURN_LIMIT_MS) throw new Error('timer harus penuh selama jeda');
  if (view.reveal.length !== hand.length - handBefore || view.revealTo !== 'b') throw new Error('reveal salah');
  s.pauseUntil = Date.now() - 1;
  if (g.draw(s, 'c').error) throw new Error('input harus diterima setelah jeda');
  console.log('tes roulette: ok');
}
testRoulette();

console.log('deck:', g.buildDeck().length, 'kartu');
console.log('selesai:', finished, '/', games, ' macet:', stuck, ' langkah terpanjang:', maxSteps);
if (stuck > games * 0.05) process.exit(1);
