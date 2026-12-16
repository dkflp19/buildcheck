# Project Proposal: BuildCheck

Course: Multiplatform Mobile Software Engineering in Practice (AGH).
Details: [product discovery](discovery/product-discovery.md) and
[product development record](discovery/product-record.md).

## Project Name

BuildCheck

## Team Members

| # | Full Name | GitHub Username | Role |
|---|-----------|-----------------|------|
| 1 | Kacper Landowski | dkflp19 | All roles: product, mobile, backend, testing (individual project) |

## Client

No external client. The users are League of Legends players; interviews with
at least three players are planned (questions in the
[product record](discovery/product-record.md), section 2).

| Client (role, organisation) | First meeting (date) | Check-ins |
|---|---|---|
| League players (friends and classmates) | [to be filled after the interviews] | after each sprint |

## Problem Statement

Newer and mid-level League of Legends players copy one "best build" from
statistics sites without knowing when it is wrong for the game they are in,
for example against a team that heals a lot or deals mostly magic damage.
They find out in the game, when the gold is already spent. Today they switch
between several desktop sites during champion select, which is slow on a phone.

## Evidence So Far

| | Summary | Link |
|---|---|---|
| Conversations | Planned: at least 3 players, 5 questions | [product record](discovery/product-record.md) |
| Riskiest assumption | Players want to understand situational choices, not only copy one build | same |
| Test and stop criterion | If fewer than 2 of 3 players say two options with an explanation help more than one build, rethink the idea | same |
| Result and decision | [after the interviews] | |
| Still open | Whether players will check a phone during champion select | |

## Who Uses, Chooses and Pays

| Role | Who in your project | What they need to hear |
|---|---|---|
| Uses | League players, mostly casual to mid-rank | "Which of these two fits this game, and why?" in under 30 seconds |
| Chooses | The player | Free, no ads, no tracking |
| Pays | Nobody (free course project) | |
| Could block | Riot Games (developer policies, product registration) | The app highlights decisions and never dictates them; no API key in the app |
| Affected, not paying | Other players in the same game | Only their champions are read, never names or IDs |

## What the App Promises

```text
For whom      League of Legends players who want to understand their build
Situation     Before or during a game, choosing between two items or runes
Action        Pick or read both teams, then compare two options side by side
Promise       See which option fits this game better, and why; you decide
Quote         [from the interviews]
```

## Decision and Recommendation

| | Summary |
|---|---|
| Decision | How a player chooses between two items for a specific game |
| Options compared | Existing sites (OP.GG, U.GG, Mobalytics, Blitz); asking a friend; this app |
| Recommendation | A phone app that explains the trade-off for the actual teams |
| Kill criterion | See "Test and stop criterion" above |

## First Slice and What Comes Next

| Slice | Stories |
|---|---|
| **First slice** (sprint 2) | US-1 pick champion, US-2 enemy team, US-3 compare two items (sample data) |
| **Next** (sprint 3) | Real patch data (Data Dragon), evaluation and verdict, account, favourites on the server, live game import |
| **Later** | Win rates from real matches (needs a production Riot API key), localisation |

| Course requirement | Story or slice |
|---|---|
| Screen 1 of 3+ | Champion picker |
| Screen 2 of 3+ | Options: teams and items |
| Screen 3 of 3+ | Comparison with verdict (also: runes, favourites, account, login, about) |
| API connection | Supabase (account, favourites, live-game function) and Riot Data Dragon |
| Authentication | Email and password with Supabase Auth |

## Technical Approach

| Layer | Technology / Tool | Brief Justification |
|-------|-------------------|---------------------|
| Frontend | Flutter (Dart) | Course requirement; Android, iOS and web from one codebase |
| State | Riverpod | As in the course labs; async states for loading and errors |
| Navigation | go_router | Addresses carry only IDs; login redirect |
| Backend | Supabase (Postgres, Auth, Edge Functions) | Accounts, favourites with row-level security, a server function that holds the Riot API key |
| Game data | Riot Data Dragon, Riot API (account-v1, spectator-v5) | Real data for the current patch; live teams |
| CI/CD | GitHub Actions | Quality gate on every PR; signed release build from a tag |
