# BuildCheck

A mobile companion for League of Legends players. Pick your champion and the
enemy team, then compare two items or two runes side by side: stats, cost,
what each one gives, and notes on how it fits this enemy team. BuildCheck
explains the options; the player decides.

Course project for *Multiplatform Mobile Software Engineering in Practice*
(AGH). Author: Kacper Landowski.

## Features

- Every champion, item and rune of the **current patch**, with images, from
  Riot's public Data Dragon files (no API key needed).
- Search and filter champions (by class) and items (damage, defence, anti-heal).
- Enemy team of up to five champions; notes per item such as
  "Cuts healing: 2 enemies on the enemy team heal a lot".
- Side-by-side item comparison with a stats table, and rune comparison.
- Favourites, saved on the device.
- Works offline with the last downloaded patch; refreshes when a new patch is out.
- Loading, error and "Try again" states; a refresh keeps the current data on screen.

## Run it

Needs Flutter 3.50.2 or later.

```bash
flutter create --platforms=android,ios,web .   # adds the platform folders
flutter pub get
flutter run -d chrome
flutter analyze
flutter test
```

## Project layout

| Folder | Contents |
|---|---|
| `lib/models/` | Pure Dart: champions, items, runes, matchup notes, comparison rows |
| `lib/data/` | Data Dragon parser, repository and on-device cache |
| `lib/state/` | Riverpod providers: game data, enemy team, favourites |
| `lib/screens/` | Champions, options, item comparison, runes, favourites, about |
| `lib/widgets/` | Shared widgets: loading/error gate, enemy team picker, images |
| `test/` | Parser, repository, state, matchup and widget tests (no network) |

See `ARCHITECTURE.md` for the design and `AGENTS.md` for the rules coding
agents follow.

## Not built yet

Win rates from real matches need a Riot API key, which Riot's policies do not
allow inside an app. That needs a small backend that holds the key and
collects match statistics; see `ARCHITECTURE.md`, "Next".

## Legal

BuildCheck isn't endorsed by Riot Games and doesn't reflect the views or
opinions of Riot Games or anyone officially involved in producing or managing
Riot Games properties. Riot Games, and all associated properties are
trademarks or registered trademarks of Riot Games, Inc.
