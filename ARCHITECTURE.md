# BuildCheck: architecture

## Purpose

Help a League of Legends player choose between two items for a specific
enemy team, by comparing them side by side and explaining the trade-offs.
The app highlights decisions; it never dictates them (Riot developer policy).

## Layers (dependencies point down only)

| Layer | Folder | Contains | May depend on |
|---|---|---|---|
| App | `lib/main.dart`, `lib/router.dart` | `ProviderScope`, `BuildCheckApp`, `createRouter` | screens |
| Screens | `lib/screens/` | One widget per route; local UI state only | state, widgets, models |
| State | `lib/state/` | Riverpod providers | models, data |
| Widgets | `lib/widgets/` | Reusable layout (`PageFrame`, `DataLabel`) | models |
| Models | `lib/models/` | Pure Dart: `Champion`, `Item`, `EnemyProfile`, `matchupNotes`, `comparisonRows`, `SavedComparison` | nothing from Flutter |
| Data | `lib/data/` | `GameDataRepository`, `SampleGameDataRepository`, sample data | models |

## Routes

| Path | Screen | Shows |
|---|---|---|
| `/` | `ChampionPickerScreen` | Search and role filter; tap a champion |
| `/champion/:id` | `OptionsScreen` | Enemy team chips (max 5) and the items that suit the champion; pick two |
| `/champion/:id/compare/:a/:b` | `ComparisonScreen` | Stats table, strengths, weaknesses, notes for this enemy team; star to save |
| `/favourites` | `FavouritesScreen` | Saved comparisons |
| `/about` | `AboutScreen` | Purpose, privacy, Riot legal notice |
| anything else | `NotFoundScreen` | Via `errorBuilder`; also for unknown IDs |

Addresses carry only IDs. Screens look the data up on every build.

## Where state lives

| State | Owner | Why there |
|---|---|---|
| Champions and items | `gameDataRepositoryProvider` | The data boundary; Data Dragon replaces the sample data later |
| The enemy team | `EnemyTeamNotifier` (`enemyTeamProvider`) | Shared by the options and comparison screens |
| Saved comparisons | `FavouritesNotifier` (`favouritesProvider`) | Shared by the comparison and favourites screens |
| Search text, role filter | `ChampionPickerScreen`'s `State` | Only that screen needs them |
| The two picked items | `OptionsScreen`'s `State` | Local until the user taps Compare; then they are in the address |

## Rules

- Provider state is replaced, never changed in place.
- `ref.watch` in `build`, `ref.read` in callbacks.
- Notes explain ("Cuts healing: 2 enemies heal a lot"); they never say "buy X".
- No personal data and no account. The Riot legal notice stays on the About screen.

## Not yet built

| Sprint | What |
|---|---|
| 3 | Backend (Supabase or Firebase) holding the Riot API key; a repository that reads Data Dragon through it; loading, empty and error states; real patch label |
| 4 | Data collector (match-v5, within rate limits) for matchup statistics; favourites saved on the device |
| 5 | Rune comparison, accessibility pass, release build |

The Riot API key never goes into this app: Riot's policies forbid keys in
distributed binaries.
