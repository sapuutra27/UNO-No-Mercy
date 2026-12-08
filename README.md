<div align="center">

<img src="app/assets/images/logo.png" alt="UNO Show 'em No Mercy" width="420">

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

## Features

| Feature | Details |
|---|---|
| **Online multiplayer** | Play with friends anywhere through a real-time WebSocket server |
| **Host from your phone** | One player can host the room directly from the app, no separate server needed |
| **Single player** | Play offline against bots with adjustable bot speed |
| **Private rooms** | Create a room, get a 5-character code, friends join with the code |
| **2 to 6 players** | The host decides when the match starts |
| **Reconnect support** | Lost connection? Rejoin your seat with a secure token |
| **Server-authoritative** | The server shuffles, deals and validates every move, so cheating is not possible |
| **Hidden hands** | Each player only ever receives their own cards |
| **Mercy rule** | Reach 25 cards and you are out |
| **Sound** | Background music in the menu and in game, plus sound effects, each with its own volume and toggle |
| **Difficulty levels** | Single player bots come in Easy, Normal, Hard, Very Hard and No Mercy. All levels play fair and never see your hand |
| **Help** | In-app rulebook screen that follows the official UNO Show 'em No Mercy booklet |
| **Bot avatars** | Single player bots get random profile photos from randomuser.me, with initials as fallback when offline |
| **Customization** | Card size, accent color, card glow and automatic hand sorting |
| **Tested rules engine** | Simulated with 600 bot games, zero stuck games, card count always stays at 168 |

---

## Game Rules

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

- **Stacking:** draw cards can be answered with another draw card of the same or higher value (+2, +4, +6, +10).
- **Draw until you can play:** when you have no playable card, you keep drawing until you get one, then you may play it or pass.
- **Mercy:** a player holding 25 or more cards is eliminated and their cards return to the deck.
- **Turn timer:** every turn has 20 seconds. When the bar runs out the game draws for that player automatically, bots included. If the drawn card is playable but not played, the turn is skipped.
- **Win:** be the first to empty your hand, or be the last player standing.

---

## Deck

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

## Quick Start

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

## Deploy

The server is a single Node.js process, so it runs on any free host that supports WebSockets.

| Host | Start command |
|---|---|
| Render | `npm start` |
| Fly.io | `npm start` |
| Railway | `npm start` |

> Free tiers may sleep when idle, so the first connection can take a few seconds.

---

## Protocol

Clients and server talk in JSON over WebSocket. The full message list is in [`PROTOCOL.md`](PROTOCOL.md).

```json
{ "t": "create", "name": "TwentySeven" }
{ "t": "join", "code": "AB3XK", "name": "Friend" }
{ "t": "start" }
{ "t": "play", "card": 12, "color": "R" }
{ "t": "draw" }
```

---

## Android App

The Flutter client lives in `app/`. The GitHub Actions workflow in `.github/workflows/build-apk.yml` builds a release APK on every push that touches `app/`, and attaches it to the release when you push a `v*` tag.

To build locally:

```bash
cd app
flutter pub get
flutter build apk --release --split-per-abi
```

The app icon (logo on a black background) is generated during the build by `flutter_launcher_icons`, using the images in `app/assets/images`.

### Log file

The app writes a log to help track errors and bugs. It records app start, lifecycle changes, navigation, audio loading and state changes, connection and host server errors, and every unhandled Flutter or Dart error with its stack trace.

```
Android/data/com.twentyseven.unomercy/logs/unomercy.log
```

When the file grows past 512 KB it is rotated to `unomercy.log.old` and a new one is started. If you report a bug, please attach this file.

---

## Project Structure

```
UNO-No-Mercy
├── .github/workflows
│   └── build-apk.yml      APK build workflow
├── app                    Flutter Android client
│   ├── assets/audio       music and sound effects
│   ├── assets/images      logo, menu background, app icon
│   └── lib
│       ├── audio.dart         music and sound effects
│       ├── log.dart           log file writer
│       ├── engine.dart        local rules engine
│       ├── host_server.dart   in-app host server
│       ├── local_game.dart    single player session
│       ├── net.dart           WebSocket client
│       ├── screens            menu, lobby, table, options
│       └── widgets            card widgets and the menu UI kit (nm_ui.dart)
├── src
│   ├── game.js            rules engine
│   ├── server.js          rooms and WebSocket server
│   └── simulate.js        bot simulation tests
├── PROTOCOL.md            message reference
├── package.json
└── README.md
```

---

## Roadmap

- [x] Rules engine for UNO No Mercy
- [x] Room system with codes and reconnect
- [x] Simulation tests
- [x] Flutter Android app (menu, lobby, room, game table)
- [x] Single player against bots
- [x] Host a room from the phone
- [x] Sound effects and background music
- [x] GitHub Actions workflow to build the APK automatically
- [x] Log file for errors and bugs
- [ ] Card art and more animations
- [ ] In-game chat

---

## Credits

<div align="center">

| Role | Name |
|---|---|
| **Original game** | **Mattel**, creator of UNO and UNO Show 'em No Mercy |
| **App Developer** | **TwentySeven** |

</div>

---

## Disclaimer

This is an unofficial fan-made project for personal use with friends. It is **not affiliated with, endorsed by, or sponsored by Mattel**. UNO and UNO Show 'em No Mercy are trademarks of Mattel, Inc. All rights to the original game, name and card designs belong to their respective owners.

<div align="center">

<br>

Made by **TwentySeven**

</div>
