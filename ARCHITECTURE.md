# BuildCheck: architecture

## Purpose

Help a League of Legends player choose between two items or runes for a
specific enemy team, by comparing them side by side and explaining the
trade-offs. The app highlights decisions; it never dictates them (Riot
developer policy).

## Layers (dependencies point down only)

| Layer | Folder | Contains | May depend on |
|---|---|---|---|
| App | `lib/main.dart`, `lib/router.dart`, `lib/config.dart` | Initialises Supabase and `SharedPreferences`, `ProviderScope`, `BuildCheckApp`, `routerProvider` with the sign-in redirect | screens, state |
| Screens | `lib/screens/` | One widget per route; local UI state only | state, widgets, models |
| Widgets | `lib/widgets/` | `GameDataGate`, `EnemyTeamSection`, `EnemyPickerSheet`, `GameIcon`, `PageFrame` | state, models |
| State | `lib/state/providers.dart` | Riverpod providers | models, data |
| Models | `lib/models/` | Pure Dart: `Champion`, `Item`, `Rune`, `GameData`, `EnemyProfile`, `matchupNotes`, `comparisonRows`, `SavedComparison`, and `evaluation.dart` (`evaluateItem`, `compareItems`) | nothing from Flutter |
| Data | `lib/data/` | `data_dragon_parser.dart` (pure), `DataDragonRepository`, `GameDataCache`; `backend.dart`: `AuthRepository`, `FavouritesRepository`, `LiveGameRepository` and their Supabase versions | models |
| Server | `supabase/` | Table `favourites` with row-level security; win-rate tables; functions `live-game` (holds the Riot key), `delete-account` and `collect-matches` (run by pg_cron) | — |

## Routes

| Path | Screen | Shows |
|---|---|---|
| `/login` | `LoginScreen` | Sign in or create an account (public) |
| `/` | `ChampionPickerScreen` | Read teams from my game; search and class filter; refresh |
| `/champion/:id` | `OptionsScreen` | Enemy team, item search and filter, pick two items |
| `/champion/:id/compare/:a/:b` | `ComparisonScreen` | Stats table, what each item gives, notes for this enemy team; star to save |
| `/champion/:id/runes` | `RunesScreen` | Rune trees; pick two runes to read side by side |
| `/favourites` | `FavouritesScreen` | Saved comparisons (from the server) |
| `/account` | `AccountScreen` | Email, sign out, delete account |
| `/about` | `AboutScreen` | Purpose, privacy, data source, Riot legal notice (public) |
| anything else | `NotFoundScreen` | Via `errorBuilder`; also for unknown IDs |

Every page except `/login` and `/about` needs an account: the router's redirect sends signed-out users to `/login?from=…` and back after sign-in. Addresses carry only IDs (Data Dragon's champion and item IDs). Screens look
the data up on every build.

## Where state lives

| State | Owner | Why there |
|---|---|---|
| Champions, items, runes of the patch | `GameDataNotifier` (`gameDataProvider`, an `AsyncNotifier`) | Every screen shows them; loading, data and error states |
| Downloaded files | `GameDataCache` (SharedPreferences) | Offline use; one version only |
| The enemy team (5) and your team (4) | `TeamNotifier` (`enemyTeamProvider`, `allyTeamProvider`) | Shared by the options and comparison screens |
| The signed-in user | `CurrentUserNotifier` (`currentUserProvider`), fed by the auth repository's stream | The router and favourites depend on it |
| Saved comparisons | `FavouritesNotifier` (`favouritesProvider`, an `AsyncNotifier`), stored in Supabase | Follow the account; reset when the user changes |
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

sign in: LoginScreen -> AuthRepository.signIn -> Supabase Auth
           -> changes stream -> currentUserProvider -> router redirect leaves /login
           -> favouritesProvider rebuilds for the new user

save:    star -> FavouritesNotifier.toggle -> new list at once -> Supabase upsert/delete
           -> refused: the old list comes back and a message is shown

live:    "Read teams from my game" -> Riot ID + server -> LiveGameRepository.lookUp
           -> function live-game (Riot key from a secret):
              account-v1 by Riot ID -> PUUID -> spectator-v5 active game
              -> only champion IDs: mine, allies, enemies
           -> champions by key -> allyTeamProvider / enemyTeamProvider -> /champion/<mine>

stats:   pg_cron every 3 min -> collect-matches (token-protected, service role)
           -> Challenger ladder -> players -> match-v5 IDs -> queue
           -> up to 80 Riot requests: match details -> per participant: final items, win,
              lane opponent (same teamPosition) -> sums per patch/champion/item
           -> record_match_stats (one transaction: counts added, matches marked collected)
         ComparisonScreen -> itemWinRatesProvider((version, championKey, opponentKey))
           -> item_stats / matchup_item_stats for this patch and the previous one
           -> combinePatches -> Wilson interval, two-proportion z-test -> "clearly more often"
              or "within chance" or "not enough games"

delete:  Account -> confirm -> function delete-account (service role on the server)
           -> auth user deleted -> favourites deleted by cascade -> sign out
```

## Rules

- Provider state is replaced, never changed in place.
- `ref.watch` in `build`, `ref.read` in callbacks.
- No automatic retries for game data; the user taps Try again.
- Notes explain ("Cuts healing: 2 enemies heal a lot"); they never say "buy".
- Minimal personal data (see docs/PRIVACY.md). No secret in the app: only the
  public anon key; the Riot key and service role stay on the server. The Riot
  legal notice stays on the About screen.
- Tests never use the network: the repository is tested with `MockClient`,
  screens with `FakeGameDataRepository`.

## Next

| What | Needs |
|---|---|
| More win-rate data, other ranks and servers | A production Riot API key |
| Public release | Riot product registration; a web page for account deletion (Google Play) |
| Polish localisation, accessibility pass | — |
