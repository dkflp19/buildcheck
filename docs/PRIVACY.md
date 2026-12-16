# Privacy and data inventory

BuildCheck collects as little personal data as it can. This page lists every
place data lives, why, and how long it is kept. The GDPR applies because
users can be in the EU; many League players are teenagers, and in Poland a
child can consent to data processing from the age of 16.

## Data inventory

| Data | Where | Why | Kept | Personal? |
|---|---|---|---|---|
| Email address | Supabase Auth (EU region) | To sign in | Until the account is deleted | Yes |
| Password | Supabase Auth, as a salted hash only | To sign in | Until the account is deleted | Yes (never stored in plain text) |
| Saved comparisons (champion and item IDs) | Supabase table `favourites`, linked to the user ID | To show them on every device | Until removed or the account is deleted | Linked to a person |
| Session token | On the device (Supabase client) | To stay signed in | Until sign-out | Yes |
| Riot ID entered for a live game | Sent once to our server function and to Riot | To find the player's running game | **Not stored** by BuildCheck | Yes |
| Champions in a live game | Returned to the app, kept in memory | To fill in the teams | Until the app closes | No (no names or IDs of other players) |
| Game data (champions, items, runes) | On the device (SharedPreferences) | Offline use | Until the next patch | No |
| PUUIDs of ranked players (collector) | Supabase table `collector_players`, server only | To find their ranked games for the win-rate statistics | While collecting; can be emptied at any time | Pseudonymous: Riot's encrypted player IDs, no names |
| IDs of collected matches | Supabase tables `collected_matches`, `match_queue`, server only | To count every game once | While collecting | No |
| Win-rate statistics | Supabase tables `item_stats`, `matchup_item_stats` | Shown in the app | Per patch | No: only sums per champion and item |

No analytics, no ads, no tracking, no crash-report service.

The win-rate collector stores no names and no per-player results: only the
pseudonymous IDs it needs to find games, and totals per champion and item.
No app user can read the collector tables (row-level security with no
policies).

## Legal basis and rights

- **Account and favourites:** performance of the service the user asked for
  (GDPR Art. 6(1)(b)).
- **Erasure:** *Account > Delete my account* deletes the account and, through
  `on delete cascade`, every saved comparison (server function
  `delete-account`). Both app stores require in-app account deletion.
- **Access:** a user sees everything stored about them on the Account and
  Favourites screens.

## Security

- Row-level security: each user can read, add and delete only their own
  favourites (`supabase/migrations/…_favourites.sql`).
- The Riot API key and the Supabase service-role key exist only on the
  server as secrets. The app contains only the public anon key.
- All traffic uses HTTPS. No keys, passwords or config files with real values
  are in the repository (`.gitignore`).
