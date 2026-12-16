# BuildCheck

A mobile companion for League of Legends players. Read both teams from your
running game (or pick them), then compare two items or two runes: BuildCheck
scores each item for *this* game, explains why, and says which one fits
better. The player decides.

Course project for *Multiplatform Mobile Software Engineering in Practice*
(AGH). Author: Kacper Landowski. Proposal: [docs/proposal.md](docs/proposal.md).

## Features

- **Account:** sign up and sign in with email and password (Supabase Auth);
  delete the account and its data from the app.
- **Live game:** enter your Riot ID and BuildCheck reads both teams from your
  running game through our server function (the Riot API key never leaves the
  server).
- **Real game data:** every champion, item and rune of the current patch, with
  images, from Riot's Data Dragon; works offline with the last patch.
- **Evaluation:** each item gets points for gold value, survival against the
  enemy damage mix, damage (adjusted for tanks and your champion's class),
  anti-heal and your own team, with a verdict and the reasons.
- **Win rates from real games:** a server collector reads ranked games of
  high-elo players through the Riot API; the app shows each item's win rate,
  the number of games, and whether the gap between two items is larger than
  chance, also against a lane opponent.
- **Rune comparison, favourites** (saved with your account on every device).
- Loading, empty and error states everywhere; refresh keeps data on screen.

## Run it

Needs Flutter 3.50.2 or later and a Supabase project (see
[docs/SETUP.md](docs/SETUP.md)).

```bash
cp config/dev.example.json config/dev.json   # then fill in your Supabase URL and anon key
flutter pub get
flutter run -d chrome --dart-define-from-file=config/dev.json
flutter analyze
flutter test
```

## Project layout

| Folder | Contents |
|---|---|
| `lib/models/` | Pure Dart: game data, evaluation, matchup notes, account, live game |
| `lib/data/` | Data Dragon parser, repository and cache; Supabase repositories |
| `lib/state/` | Riverpod providers |
| `lib/screens/` | Login, champions, options, comparison, runes, favourites, account, about |
| `lib/widgets/` | Loading/error gate, team picker, live game dialog, images |
| `supabase/` | Database migration (row-level security) and server functions |
| `test/` | Unit and widget tests, all without a network |
| `docs/` | Proposal, discovery, privacy, rules, accessibility, setup |
| `.github/workflows/` | CI quality gate and signed release build from a tag |

See [ARCHITECTURE.md](ARCHITECTURE.md) for the design and
[AGENTS.md](AGENTS.md) for the rules coding agents follow.

## Release

`git tag v1.0.0 && git push origin v1.0.0` builds a signed App Bundle and APK
in GitHub Actions and attaches them to a GitHub release. Secrets and signing:
[docs/SETUP.md](docs/SETUP.md).

## Limits

With a development Riot key the collector reads about 2,000 games an hour
and stops when the key expires every 24 hours; a production key removes both
limits.

## Legal

BuildCheck isn't endorsed by Riot Games and doesn't reflect the views or
opinions of Riot Games or anyone officially involved in producing or managing
Riot Games properties. Riot Games, and all associated properties are
trademarks or registered trademarks of Riot Games, Inc.
