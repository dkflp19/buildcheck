# BuildCheck: Product Discovery

A mobile companion that compares League of Legends items and runes for a given matchup

**Author:** Kacper Landowski

**Course:** Multiplatform Mobile Software Engineering in Practice, AGH

**Date:** 15 December 2026

> *Lab 6 task, submitted late on 15 December 2026. Prepared with an AI assistant (Claude, Anthropic) for research and drafting, then reviewed and edited by the author.*

# 1. The idea in one paragraph

BuildCheck is a mobile app for League of Legends players. Before or between games, the player picks their champion, role and the enemy champions, and the app compares item and rune options side by side: what each option is good at, how it performs in comparable games, and what it gives up. The player makes the final choice. The app explains trade-offs instead of copying a single "best build".

**Problem:** existing tools show one recommended build based on overall win rates. Newer and mid-level players copy it without knowing when it is wrong, for example against a full-AP enemy team or a heavy-healing composition.

**Value:** a fast, phone-sized answer to "X or Y in this game, and why?", with the reasoning visible.

# 2. Market assessment

## 2.1 Size of the audience

Riot Games last published an official monthly player count in 2016 (100 million). Third-party estimates for 2026 place League of Legends at roughly 120–150 million monthly players, with China the largest region. These are estimates, not official numbers, so we treat them only as evidence that the audience is very large.

## 2.2 Competitors

| **Product**                              | **What it offers**                                                                        | **Gap we can use**                                                               |
|------------------------------------------|-------------------------------------------------------------------------------------------|----------------------------------------------------------------------------------|
| OP.GG                                    | Web and app: player profiles, champion builds, tier lists, live statistics                | Build pages show one recommended path; little explanation of situational choices |
| U.GG                                     | Web: champion statistics, tier lists, recommended builds with win rates                   | Desktop-first; limited "why"                                                     |
| Mobalytics                               | Desktop app and web: builds, counters, learning content, overlays                         | Overlay is on PC; heavy for a quick phone check                                  |
| Blitz                                    | Desktop app plus a mobile app: imports runes, spells and builds, pick and ban suggestions | Imports a single static build path; ad-heavy free tier                           |
| Porofessor, League of Graphs, LoLalytics | Statistics, champion select overlays, matchup data                                        | Data-dense; aimed at experienced players                                         |
| Riot Mobile (official)                   | Account, news, match history                                                              | No build comparison                                                              |

**Conclusion:** the market is crowded, so we do not compete on "the best build". Our position is **side-by-side comparison with explanations, on the phone, for a specific enemy team**. This also keeps us within Riot’s rule that apps may highlight decisions but must not dictate them (section 3).

## 2.3 Monetisation (only if the product is ever published)

- Riot allows monetisation only for registered products with status Approved or Acknowledged, and requires a free tier, which may include advertising.

- Paid content must be transformative; subscriptions, donations or crowdfunding are acceptable. No betting or gambling.

- For the course project the app is free and non-commercial.

# 3. Regulations and platform rules

## 3.1 Riot Games developer policies

| **Rule**                                                                                               | **What it means for BuildCheck**                                                         |
|--------------------------------------------------------------------------------------------------------|------------------------------------------------------------------------------------------|
| Every product that serves players must be registered in the Riot Developer Portal; changes are audited | Register the project before any public release; keep the description up to date          |
| Products must not create an unfair advantage; they may highlight decisions but must not dictate them   | Present options and trade-offs; the player chooses. Avoid wording such as "always buy X" |
| No game-session-specific information that the player would not otherwise know                          | Only use what the player enters or sees in champion select; no live in-game tracking     |
| Products cannot de-anonymise players who cannot reasonably be identified                               | Do not reveal hidden players; show aggregate statistics only                             |
| Do not include the API key in code, especially in distributed binaries; use HTTPS                      | The mobile app never holds the key; a small backend calls the Riot API                   |
| Required legal notice where players can see it: "\[Product\] isn’t endorsed by Riot Games…"            | Show it on the About screen and in the store listing                                     |
| Use Data Dragon and the Press Kit for game assets                                                      | Item, rune and champion data and icons come from Data Dragon                             |

## 3.2 API access limits

- A development key is created automatically, expires every 24 hours and is limited to 20 requests per second and 100 per 2 minutes, per region. That is enough for the course prototype.

- A production key (starting at 500 requests per 10 seconds) needs an application with a working prototype or mock-up. We only need it if the app is released publicly.

- Consequence: statistics must be pre-computed and cached on our backend, not fetched live for every user.

## 3.3 Personal data (GDPR, Poland)

- Riot IDs and match history are personal data. We store as little as possible: the app works without an account, and an optional Riot ID is used only to suggest the user’s champions.

- Many players are teenagers. In Poland, a child can consent to data processing from the age of 16; below that, a parent must consent. So the MVP collects no personal data, and any later account feature needs an age check.

- A privacy notice, a way to delete stored data, and EU hosting for the backend.

# 4. Users

| **Persona**          | **Who**                                                | **Need**                                               | **Frustration today**                                    |
|----------------------|--------------------------------------------------------|--------------------------------------------------------|----------------------------------------------------------|
| Ola, the learner     | 17, plays casually for six months, Iron–Silver         | Understand why an item is bought, not only what to buy | Copies builds that fail against the enemy team           |
| Marek, the climber   | 22, student, Gold–Platinum, plays ranked most evenings | Quick situational choice between two items             | Alt-tabbing between several sites during champion select |
| Zofia, the one-trick | 20, mains one champion                                 | Rune and item adjustments per matchup                  | Generic pages ignore the specific enemy                  |

*The personas are assumptions. They are checked in interviews planned for 15–18 December 2026 (Lab 5 document, section 2).*

# 5. Use cases

| **ID** | **Use case**                                                                                         | **Priority** |
|--------|------------------------------------------------------------------------------------------------------|--------------|
| UC-1   | Choose my champion and role, and see the item and rune options for it                                | Must         |
| UC-2   | Enter up to five enemy champions and see how the options change for that team                        | Must         |
| UC-3   | Compare two items side by side: stats, cost, strengths, weaknesses, statistics from comparable games | Must         |
| UC-4   | Compare two rune pages side by side                                                                  | Should       |
| UC-5   | Read a short explanation of why an option suits this matchup                                         | Must         |
| UC-6   | Save a build to favourites and open it offline                                                       | Should       |
| UC-7   | See which game patch the data is for, and when it was last updated                                   | Must         |
| UC-8   | Optionally enter my Riot ID to list my most played champions                                         | Could        |

# 6. User journeys

## Journey A: "X or Y?" in champion select (Marek)

1.  Opens the app; the last used champion and role are already selected.

2.  Adds the enemy team by typing the first letters of each champion.

3.  The app highlights two common second items for this matchup.

4.  Opens the comparison: one is stronger against the enemy’s healing, the other gives more damage. Statistics from comparable games are shown with sample sizes.

5.  Chooses and closes the app. Target: under 30 seconds.

## Journey B: Learning a champion (Ola)

1.  Picks a champion she is learning and opens "Core options".

2.  Reads the short explanation of each item’s job (survive, deal damage, counter healing).

3.  Saves her own build to favourites for offline use.

## Journey C: New patch

1.  The backend detects a new Data Dragon version and recomputes statistics.

2.  The app shows "Patch 16.x, data from N games, updated today". Until there is enough data, it says so instead of showing unreliable numbers.

# 7. High-level architecture

The architecture follows the course’s layering (data → state → screens) and keeps the Riot API key off the phone.

| **Component**    | **Technology**                                                         | **Responsibility**                                                                                                                    |
|------------------|------------------------------------------------------------------------|---------------------------------------------------------------------------------------------------------------------------------------|
| Mobile app       | Flutter, Riverpod, go_router                                           | Screens, local state, offline favourites; talks only to our backend                                                                   |
| Local storage    | On-device database (e.g. drift or Hive)                                | Favourites and the last downloaded data for offline use                                                                               |
| Backend API      | Supabase (Postgres + Edge Functions) or Firebase (decided in sprint 2) | Serves pre-computed comparisons; holds the Riot API key                                                                               |
| Data collector   | Scheduled job on the backend                                           | Samples ranked matches through the Riot API (match-v5), within rate limits; aggregates item and rune results per champion and matchup |
| Static game data | Riot Data Dragon                                                       | Champions, items, runes, icons and patch versions                                                                                     |

**Data flow:** Data Dragon and match data → collector → aggregated tables → backend API → app repository (lib/data) → Riverpod notifier (lib/state) → screens. The app shows loading, data, empty and error states, and a refresh, as practised in Labs 5 and 6.

## Main risks

| **Risk**                                                              | **Mitigation**                                                                    |
|-----------------------------------------------------------------------|-----------------------------------------------------------------------------------|
| Not enough match data for rare matchups within development-key limits | Show sample sizes; fall back to champion-level data; label low-confidence results |
| Riot does not approve the product for public release                  | Keep it a course prototype; follow the policies from the start                    |
| A new patch makes data out of date                                    | Patch label on every screen; recompute per patch                                  |
| Scope too large for one semester                                      | MVP limited to UC-1, 2, 3, 5 and 7                                                |

# 8. Initial roadmap

| **Sprint**                | **Goal**           | **Outcome**                                                                                                               |
|---------------------------|--------------------|---------------------------------------------------------------------------------------------------------------------------|
| Sprint 1 (to 18 Dec 2026) | Discovery          | This document, interviews, project proposal                                                                               |
| Sprint 2 (19 Dec – 9 Jan) | Static prototype   | Flutter screens for champion picker and item comparison with sample data; repository, CI, board                           |
| Sprint 3 (10 – 23 Jan)    | Data and backend   | Data Dragon import; backend with sample aggregated data; repository + async notifier with loading, empty and error states |
| Sprint 4 (24 Jan – 6 Feb) | Real statistics    | Collector with the development key; matchup comparisons from real games; persistence for favourites                       |
| Sprint 5 (7 – 20 Feb)     | Polish and release | Rune comparison, accessibility, tests, legal notice, demo; optional Riot product registration                             |

*Dates are a plan and will be aligned with the course calendar.*

# Sources

- Riot Developer Portal: General policies, League of Legends policies, API keys and rate limits (developer.riotgames.com).

- Similarweb competitor rankings for op.gg and blitz.gg (2026); App Store listing for Blitz.

- Third-party player estimates: DemandSage, WeCoach, TurboSmurfs (2026).

- Bird & Bird, "Children in the digital world: Poland" (age of digital consent).
