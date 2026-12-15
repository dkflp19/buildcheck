# BuildCheck

A mobile companion for League of Legends players. Pick your champion and the
enemy team, then compare two items side by side: stats, cost, strengths,
weaknesses, and notes on how each fits this enemy team. BuildCheck explains
the options; the player decides.

Course project for *Multiplatform Mobile Software Engineering in Practice*
(AGH). Author: Kacper Landowski.

## Status

Sprint 2 prototype: all screens work with **sample data**. Real data from
Riot's Data Dragon and match statistics come in sprints 3 and 4 (see
`ARCHITECTURE.md`, "Not yet built").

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
| `lib/models/` | Pure Dart: champions, items, matchup notes, comparison rows |
| `lib/data/` | `GameDataRepository` and the sample data |
| `lib/state/` | Riverpod providers: repository, enemy team, favourites |
| `lib/screens/` | Champion picker, options, comparison, favourites, about |
| `lib/widgets/` | Shared layout widgets |
| `test/` | Unit and widget tests |

## Legal

BuildCheck isn't endorsed by Riot Games and doesn't reflect the views or
opinions of Riot Games or anyone officially involved in producing or managing
Riot Games properties. Riot Games, and all associated properties are
trademarks or registered trademarks of Riot Games, Inc.
