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
    if (v.drewThisTurn && v.playable.length === 0) {
      r = g.pass(s, pid);
    } else if (v.playable.length > 0 && rng() < 0.9) {
      const pickId = v.playable[Math.floor(rng() * v.playable.length)];
      const card = v.hand.find((c) => c.id === pickId);
      const others = s.players.filter((p) => !p.out && p.id !== pid);
      r = g.play(s, pid, card.id, {
        color: g.COLORS[Math.floor(rng() * 4)],
        target: others.length ? others[Math.floor(rng() * others.length)].id : undefined
      });
    } else if (v.drewThisTurn) {
      r = g.pass(s, pid);
    } else {
      r = g.draw(s, pid);
    }
    if (r.error) throw new Error('seed ' + seed + ' error ' + r.error);
    if (total(s) !== expected) throw new Error('seed ' + seed + ' kartu hilang/bertambah: ' + total(s));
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
console.log('deck:', g.buildDeck().length, 'kartu');
console.log('selesai:', finished, '/', games, ' macet:', stuck, ' langkah terpanjang:', maxSteps);
if (stuck > games * 0.05) process.exit(1);
