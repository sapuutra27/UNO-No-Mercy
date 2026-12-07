<div align="center">

# 🃏 UNO No Mercy

### Play the brutal card game online with your friends.
**Create a room. Share the code. Show no mercy.**

<br>

![Status](https://img.shields.io/badge/status-in%20development-F5C518?style=for-the-badge)
![Node](https://img.shields.io/badge/node-%E2%89%A518-3C873A?style=for-the-badge&logo=node.js&logoColor=white)
![WebSocket](https://img.shields.io/badge/realtime-WebSocket-2563EB?style=for-the-badge)
![Flutter](https://img.shields.io/badge/app-Flutter-02569B?style=for-the-badge&logo=flutter&logoColor=white)
![Platform](https://img.shields.io/badge/platform-Android-3DDC84?style=for-the-badge&logo=android&logoColor=white)

<br>

🔴 🟡 🟢 🔵

</div>

---

## ✨ Features

| | Feature | Details |
|---|---|---|
| 🌐 | **Online multiplayer** | Play with friends anywhere through a real-time WebSocket server |
| 🚪 | **Private rooms** | Create a room, get a 5-character code, friends join with the code |
| 👥 | **2 to 6 players** | The host decides when the match starts |
| 🔁 | **Reconnect support** | Lost connection? Rejoin your seat with a secure token |
| 🛡️ | **Server-authoritative** | The server shuffles, deals and validates every move, so cheating is not possible |
| 🙈 | **Hidden hands** | Each player only ever receives their own cards |
| 💀 | **Mercy rule** | Reach 25 cards and you are out |
| 🧪 | **Tested rules engine** | Simulated with 600 bot games, zero stuck games, card count always stays at 168 |

---

## 🎴 Game Rules

### Special cards

| Card | Effect |
|---|---|
| **Skip** | The next player loses their turn |
| **Skip Everyone** | Every other player is skipped, so you play again |
| **Reverse** | Flips the direction of play (acts like Skip with 2 players) |
| **Draw 2 / Draw 4** | The next player must stack an equal or higher draw card, or draw the whole pile |
| **Discard All** | Discard every card of that color from your hand |
| **Wild Reverse Draw 4** | Choose a color, reverse direction and add +4 to the stack |
| **Wild Draw 6 / Draw 10** | Choose a color and add +6 or +10 to the stack |
| **Wild Color Roulette** | Choose a color. The next player draws until that color appears, then is skipped |
| **0** | Everyone passes their hand in the direction of play |
| **7** | Swap hands with a player of your choice |

### Core rules

- 🔥 **Stacking:** draw cards can be answered with another draw card of the same or higher value (+2, +4, +6, +10).
- 📥 **Draw until you can play:** when you have no playable card, you keep drawing until you get one, then you may play it or pass.
- 💀 **Mercy:** a player holding 25 or more cards is eliminated and their cards return to the deck.
- ⏱️ **Turn timer:** every turn has 20 seconds. When the bar runs out the game draws for that player automatically, bots included. If the drawn card is playable but not played, the turn is skipped.
- 🏆 **Win:** be the first to empty your hand, or be the last player standing.

---

## 🧱 Deck

The deck contains **168 cards**. Counts are fully configurable in `DECK_CONFIG` inside `src/game.js`, so you can match your own physical deck.

| Group | Cards | Copies | Total |
|---|---|---|---|
| Numbers 0-9 | per color | 2 each | 80 |
| Skip | per color | 3 | 12 |
| Skip Everyone | per color | 2 | 8 |
| Reverse | per color | 3 | 12 |
| Draw 2 | per color | 3 | 12 |
| Draw 4 | per color | 2 | 8 |
| Discard All | per color | 3 | 12 |
| Wild Reverse Draw 4 | wild | 8 | 8 |
| Wild Draw 6 | wild | 4 | 4 |
| Wild Draw 10 | wild | 4 | 4 |
| Wild Color Roulette | wild | 8 | 8 |
| | | **Total** | **168** |

---

## 🚀 Quick Start

```bash
git clone https://github.com/sapuutra27/UNO-No-Mercy.git
cd UNO-No-Mercy
npm install
npm test
npm start
```

- `npm test` runs 600 simulated bot games and verifies the rules engine.
- `npm start` launches the server on port `8080` (or the `PORT` environment variable).

---

## ☁️ Deploy

The server is a single Node.js process, so it runs on any free host that supports WebSockets.

| Host | Start command |
|---|---|
| Render | `npm start` |
| Fly.io | `npm start` |
| Railway | `npm start` |

> Free tiers may sleep when idle, so the first connection can take a few seconds.

---

## 📡 Protocol

Clients and server talk in JSON over WebSocket. The full message list is in [`PROTOCOL.md`](PROTOCOL.md).

```json
{ "t": "create", "name": "TwentySeven" }
{ "t": "join", "code": "AB3XK", "name": "Friend" }
{ "t": "start" }
{ "t": "play", "card": 12, "color": "R" }
{ "t": "draw" }
```

---

## 🗂️ Project Structure

```
UNO-No-Mercy
├── src
│   ├── game.js        rules engine
│   ├── server.js      rooms and WebSocket server
│   └── simulate.js    bot simulation tests
├── PROTOCOL.md        message reference
├── package.json
└── README.md
```

---

## 🗺️ Roadmap

- [x] Rules engine for UNO No Mercy
- [x] Room system with codes and reconnect
- [x] Simulation tests
- [ ] Flutter Android app (lobby, room, game table)
- [ ] Card art and animations
- [ ] Sound effects
- [ ] GitHub Actions workflow to build the APK automatically
- [ ] In-game chat

---

## 🙌 Credits

<div align="center">

| Role | Name |
|---|---|
| 🎴 **Original game** | **Mattel**, creator of UNO and UNO Show 'em No Mercy |
| 💻 **App Developer** | **TwentySeven** |

</div>

---

## ⚠️ Disclaimer

This is an unofficial fan-made project for personal use with friends. It is **not affiliated with, endorsed by, or sponsored by Mattel**. UNO and UNO Show 'em No Mercy are trademarks of Mattel, Inc. All rights to the original game, name and card designs belong to their respective owners.

<div align="center">

<br>

Made with by **TwentySeven**

</div>
