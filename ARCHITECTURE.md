# BuildCheck: architecture

## Purpose

Help a League of Legends player choose between two items or runes for a
specific enemy team, by comparing them side by side and explaining the
trade-offs. The app highlights decisions; it never dictates them (Riot
developer policy).

## Layers (dependencies point down only)

| Layer | Folder | Contains | May depend on |
|---|---|---|---|
| App | `lib/main.dart`, `lib/router.dart` | Opens `SharedPreferences`, `ProviderScope`, `BuildCheckApp`, `createRouter` | screens, state |
| Screens | `lib/screens/` | One widget per route; local UI state only | state, widgets, models |
| Widgets | `lib/widgets/` | `GameDataGate`, `EnemyTeamSection`, `EnemyPickerSheet`, `GameIcon`, `PageFrame` | state, models |
| State | `lib/state/providers.dart` | Riverpod providers | models, data |
| Models | `lib/models/` | Pure Dart: `Champion`, `Item`, `Rune`, `GameData`, `EnemyProfile`, `matchupNotes`, `comparisonRows`, `SavedComparison`, and `evaluation.dart` (`evaluateItem`, `compareItems`) | nothing from Flutter |
| Data | `lib/data/` | `data_dragon_parser.dart` (pure), `DataDragonRepository`, `GameDataCache` | models |

## Routes

| Path | Screen | Shows |
|---|---|---|
| `/` | `ChampionPickerScreen` | Search and class filter; refresh; tap a champion |
| `/champion/:id` | `OptionsScreen` | Enemy team, item search and filter, pick two items |
| `/champion/:id/compare/:a/:b` | `ComparisonScreen` | Stats table, what each item gives, notes for this enemy team; star to save |
| `/champion/:id/runes` | `RunesScreen` | Rune trees; pick two runes to read side by side |
| `/favourites` | `FavouritesScreen` | Saved comparisons |
| `/about` | `AboutScreen` | Purpose, privacy, data source, Riot legal notice |
| anything else | `NotFoundScreen` | Via `errorBuilder`; also for unknown IDs |

Addresses carry only IDs (Data Dragon's champion and item IDs). Screens look
the data up on every build.

## Where state lives

| State | Owner | Why there |
|---|---|---|
| Champions, items, runes of the patch | `GameDataNotifier` (`gameDataProvider`, an `AsyncNotifier`) | Every screen shows them; loading, data and error states |
| Downloaded files | `GameDataCache` (SharedPreferences) | Offline use; one version only |
| The enemy team (5) and your team (4) | `TeamNotifier` (`enemyTeamProvider`, `allyTeamProvider`) | Shared by the options and comparison screens |
| Saved comparisons | `FavouritesNotifier` (`favouritesProvider`), stored in SharedPreferences | Shared, and must survive a restart |
| Search texts, filters, picked items and runes | Each screen's `State` | Only that screen needs them |

## Data flow

```text
start:   main -> SharedPreferences.getInstance() -> ProviderScope
         screen -> GameDataGate -> ref.watch(gameDataProvider)
           -> DataDragonRepository.load()
              GET /api/versions.json            (newest patch first)
              saved copy has that version?  -> parse it, no downloads
              else GET champion.json, item.json, runesReforged.json
                -> parse (never save a broken copy) -> save -> GameData
              versions request fails?        -> parse the saved copy (fromCache: true)
                                                or GameDataException if none
           -> AsyncData: content | AsyncLoading: spinner | AsyncError: message + Try again

refresh: Refresh -> GameDataNotifier.refresh()
           -> ignored while loading -> invalidateSelf(asReload: true)
           -> content stays with a progress bar; on failure "Could not refresh" + Try again

compare: OptionsScreen picks two item IDs -> context.go('/champion/<id>/compare/<a>/<b>')
           -> ComparisonScreen looks up champion and items in GameData
           -> compareItems(a, b, GameContext(champion, allies, enemies, statGold))
              per item: gold value (stats priced like the patch's basic items),
              survival (effective health against the enemy damage mix),
              damage (adjusted for enemy tanks and the champion's class),
              anti-heal (per enemy healer), your team (missing or extra tanks)
           -> scores, reasons, and a verdict ("fits this game better", or a close call)

save:    star -> FavouritesNotifier.toggle -> new list -> SharedPreferences
```

## Rules

- Provider state is replaced, never changed in place.
- `ref.watch` in `build`, `ref.read` in callbacks.
- No automatic retries for game data; the user taps Try again.
- Notes explain ("Cuts healing: 2 enemies heal a lot"); they never say "buy".
- No personal data, no account, no API key in the app. The Riot legal notice
  stays on the About screen.
- Tests never use the network: the repository is tested with `MockClient`,
  screens with `FakeGameDataRepository`.

## Next

| What | Needs |
|---|---|
| Win rates per item and matchup | A backend (Supabase or Firebase) that holds the Riot API key and samples ranked matches (match-v5) within the rate limits |
| Champion-specific recommendations from real games | The same backend; Riot product registration before any public release |
| Polish localisation, accessibility pass | — |
