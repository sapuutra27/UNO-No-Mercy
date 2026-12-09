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
| **Host from your phone** | One player hosts the room directly from the app, no separate server needed. The lobby shows the WiFi/hotspot address for friends to copy. The app tries ports 8080 to 8089 |
| **Single player** | Play offline against 1 to 5 bots with adjustable bot speed |
| **Private rooms** | Create a room, get a 5-character code, friends join with the code |
| **2 to 6 players** | The host decides when the match starts |
| **Reconnect support** | Lost connection? The app rejoins your seat automatically with a secure token |
| **Server-authoritative** | The server shuffles, deals and validates every move, so cheating is not possible |
| **Hidden hands** | Each player only ever receives their own cards |
| **Match scoring** | Play multiple rounds, earn points from your opponents' leftover cards and race to 1000 |
| **UNO call and catch** | Call UNO when you are down to one card, or catch a player who forgot and make them draw 2 |
| **Mercy rule** | Reach 25 cards and you are out |
| **Turn timer** | 20 seconds per turn, with a progress bar and a warning sound when time is running low |
| **Difficulty levels** | Single player bots come in Easy, Normal, Hard, Very Hard and No Mercy. All levels play fair and never see your hand |
| **Bot avatars** | Bots get random profile photos from 50 bundled images (25 boys, 25 girls) with random names. Works fully offline, with initials as fallback |
| **Eliminated spectator mode** | When you are out in single player you can keep watching and change the bot speed on the fly |
| **Animations** | Cards fly from the deck when dealing, from your hand or the bots' seats when played, and a spinning icon shows the play direction |
| **Sound** | Menu and in-game background music, plus sound effects for dealing, playing, drawing, action and wild cards, UNO, low timer, and round or match results. Music ducks automatically under sound effects, each channel has its own volume and toggle |
| **Two languages** | Full English and Indonesian interface, switch any time in Options |
| **Help** | In-app rulebook screen that follows the official UNO Show 'em No Mercy booklet |
| **Customization** | Card size, accent color, card glow, automatic hand sorting, haptic feedback, and restore defaults |
| **Statistics** | Own screen in the main menu with win rate, wins, losses, highest score, rounds played and won, and win streaks. Filter by All, Solo or Online. Saved on your phone and can be reset |
| **Quick emotes** | In online rooms, open the emote button and pick from 45 emojis (😂😭😎😈😝 as favorites). The emoji pops up above the sender's seat for everyone, with a cooldown to prevent spam |
| **Haptic feedback** | Phone vibration on buttons, playing a card, your turn, penalties, low timer, UNO, round results and emotes. Can be turned off in Options |
| **Log file** | Writes errors and app events to a log file to make bug reports easier |
| **Tested rules engine** | Simulated with 600 bot games, zero stuck games, card count always stays at 168 |

---

## In Progress

These features are being built and are not in the current version yet.

| Feature | Details |
|---|---|
| **Table themes** | Pick the table background from several options in Options |
| **In-game chat** | Send text messages to other players during an online match |
| **Real card artwork** | Card faces drawn closer to the physical deck, replacing the current icon-based cards |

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
- **UNO:** when you play your second to last card you must call UNO. If another player catches you before you do, you draw 2 cards.
- **Mercy:** a player holding 25 or more cards is eliminated and their cards return to the deck.
- **Turn timer:** every turn has 20 seconds. When the bar runs out the game draws for that player automatically, bots included. If the drawn card is playable but not played, the turn is skipped.
- **Round win:** be the first to empty your hand, or be the last player standing.

### Scoring

The winner of a round collects points from the cards left in every opponent's hand.

| Card | Points |
|---|---|
| Number card | Its face value (0 to 9) |
| Colored action card | 20 |
| Wild card | 50 |
| Each opponent eliminated by Mercy | 250 |

Scores carry over between rounds. The first player to reach **1000 points** wins the match. In online rooms the host starts the next round, in single player the next round starts from the result screen.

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

> Free tiers may sleep when idle, so the first connection can take 30 to 60 seconds.

You do not need a server at all if one player hosts from their phone. Everyone must be on the same WiFi or hotspot.

---

## Protocol

Clients and server talk in JSON over WebSocket. The full message list is in [`PROTOCOL.md`](PROTOCOL.md).

```json
{ "t": "create", "name": "TwentySeven" }
{ "t": "join", "code": "AB3XK", "name": "Friend" }
{ "t": "start" }
{ "t": "play", "card": 12, "color": "R" }
{ "t": "draw" }
{ "t": "uno" }
{ "t": "catch" }
```

---

## Android App

The Flutter client lives in `app/`. The GitHub Actions workflow in `.github/workflows/build-apk.yml` builds a release APK on every push to `main` that touches `app/`, on manual run, and attaches it to the release when you push a `v*` tag.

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
│   ├── assets
│   │   ├── audio          music and sound effects
│   │   ├── bots           bot profile photos (boys and girls)
│   │   ├── fonts          Nove font
│   │   └── images         logo, menu background, app icon
│   └── lib
│       ├── main.dart          app entry, navigation, host handling
│       ├── audio.dart         music, sound effects and ducking
│       ├── log.dart           log file writer
│       ├── lang.dart          English and Indonesian switch
│       ├── settings.dart      saved options
│       ├── models.dart        cards, seats and game view
│       ├── session.dart       shared interface for online and local games
│       ├── engine.dart        local rules engine
│       ├── bot.dart           bot brain and difficulty profiles
│       ├── bot_names.dart     random bot names and avatars
│       ├── host_server.dart   in-app host server
│       ├── local_game.dart    single player session
│       ├── net.dart           WebSocket client
│       ├── screens            splash, menu, options, help, credits, lobby, table
│       └── widgets            cards, seat layout, card animations, menu UI kit (nm_ui.dart)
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
- [x] Single player against bots with 5 difficulty levels
- [x] Host a room from the phone
- [x] Sound effects and background music
- [x] Match scoring, UNO call and catch, turn timer
- [x] English and Indonesian interface
- [x] Card, deal and direction animations
- [x] Bundled bot avatars that work offline
- [x] GitHub Actions workflow to build the APK automatically
- [x] Log file for errors and bugs
- [x] Statistics (wins, losses, highest score, win rate)
- [x] Quick emotes in online rooms
- [x] Haptic feedback
- [ ] Table themes
- [ ] In-game chat
- [ ] Real card artwork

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
