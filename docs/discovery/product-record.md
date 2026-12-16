# BuildCheck: Product Development Record

How I apply each stage of software product development to my project

**Author:** Kacper Landowski

**Course:** Multiplatform Mobile Software Engineering in Practice, AGH

**Date:** 15 December 2026

> *Lab 5 task. This record was compiled late, on 15 December 2026, after the original deadline. Sprint 1 is in progress; later sprints are a plan. This is an individual project, so all roles are held by one person. Text in \[square brackets\] is completed when the interviews are done.*

# 1. Roles

This is an individual project. Kacper Landowski holds every role:

| **Role**             | **Responsibilities**                                     |
|----------------------|----------------------------------------------------------|
| Product owner and UX | Idea, interviews, backlog priorities, wireframes         |
| Mobile developer     | Flutter app: screens, state, navigation, offline storage |
| Backend and data     | Riot API access, Data Dragon import, data collector      |
| Testing and QA       | Acceptance criteria, unit and widget tests, CI           |

**Ways of working:** one GitHub repository; every change goes through a pull request with the course template, even when working alone, so the history shows what changed and why; main is protected, and a classmate is asked to review larger pull requests; a GitHub project board with the columns Backlog, Sprint Backlog, In Progress, In Review and Done; a weekly planning session on Thursdays to move cards and update this record.

# 2. Idea and validation

**Idea:** BuildCheck, a mobile app that compares League of Legends items and runes side by side for a specific matchup and explains the trade-offs.

**Assumptions to test:**

- Players want to understand situational choices, not only copy one build.

- A phone is convenient during champion select or between games.

- Existing tools are too dense for newer players.

**Validation method:** short interviews with at least three League players (friends and classmates, in person or on Discord), and a review of competitor products (Lab 6 document, section 2). Interview questions:

1.  Which rank are you, and how often do you play?

2.  How do you decide which items and runes to buy today? Which tools do you use?

3.  Describe the last time a recommended build did not work for you. What happened?

4.  Would you check an app on your phone during champion select? Why or why not?

5.  Which would help you more: one recommended build, or two options with an explanation?

| **Interviewee** | **Rank / experience** | **Key answer** | **Supports assumption?** |
|-----------------|-----------------------|----------------|--------------------------|
| \[P1\]          | \[ \]                 | \[ \]          | \[ \]                    |
| \[P2\]          | \[ \]                 | \[ \]          | \[ \]                    |
| \[P3\]          | \[ \]                 | \[ \]          | \[ \]                    |

Interviews planned for 15–18 December 2026; answers are added here when collected.

**Decision:** \[continue / adjust the idea, based on the interviews\].

# 3. Product discovery

Full results are in the Lab 6 document "BuildCheck: Product Discovery". Summary:

- Market: very large audience; strong competitors (OP.GG, U.GG, Mobalytics, Blitz). Our angle is explained side-by-side comparison on mobile.

- Rules: Riot developer policies (no dictating decisions, no hidden information, API key never in the app, legal notice) and GDPR (minimal data, age of consent 16 in Poland).

- Users: three personas (learner, climber, one-trick).

- MVP scope: champion and role selection, enemy team input, item comparison with explanations, patch label.

# 4. Requirements

## 4.1 User stories

| **ID** | **User story**                                                                               | **Priority** |
|--------|----------------------------------------------------------------------------------------------|--------------|
| US-1   | As a player, I want to pick my champion and role so that I see options for it                | Must         |
| US-2   | As a player, I want to enter the enemy champions so that the comparison fits my game         | Must         |
| US-3   | As a player, I want to compare two items side by side so that I can choose between them      | Must         |
| US-4   | As a newer player, I want a short explanation of each option so that I learn when to use it  | Must         |
| US-5   | As a player, I want to see the patch and sample size so that I know how reliable the data is | Must         |
| US-6   | As a player, I want to save builds and open them offline                                     | Should       |

## 4.2 Example acceptance criteria (US-3)

1.  Given a champion and two items, when I open the comparison, then both items show cost, main stats and one strength and one weakness.

2.  Given fewer than 100 comparable games, when I open the comparison, then the statistics are marked "low confidence" with the sample size.

3.  Given no network, when I open a saved comparison, then the last downloaded data is shown with its date.

## 4.3 Non-functional requirements

- A comparison opens in under 2 seconds on a mid-range phone with cached data.

- Works on Android, iOS and web from one Flutter codebase; usable at 320 px width.

- The Riot API key never reaches the device; all traffic uses HTTPS.

- The Riot legal notice is visible on the About screen.

# 5. Design

**Architecture:** Flutter app (Riverpod for state, go_router for navigation) → our backend (Supabase or Firebase, decided in sprint 2) → Riot API and Data Dragon. Layers follow the course convention: lib/data (repositories), lib/state (providers), lib/screens, lib/widgets, lib/models. Details: Lab 6 document, section 7, and the project’s ARCHITECTURE.md.

**Main screens:** Champion picker → Enemy team → Options list → Comparison → Favourites → About (legal notice, privacy).

**Design artefacts:** wireframes planned for sprint 2 (by 9 January 2027); ARCHITECTURE.md is created with the repository in sprint 2.

# 6. Development process

- Work is planned in sprints; each task is a card on the board and a branch named feature/\<short-name\>.

- Every change reaches main only through a pull request with a filled template (what and why, design, how to review, evidence); larger pull requests are reviewed by a classmate.

- Agent-assisted work follows the course workflow: acceptance criteria first, a plan, a bounded change, diff review, our own checks, and the agent use recorded in the pull request. AGENTS.md describes the rules for agents.

- flutter analyze and flutter test must pass before review; CI runs them on every pull request (set up in sprint 2).

| **Sprint**                    | **Planned**                               | **Status**  | **Notes**                                          |
|-------------------------------|-------------------------------------------|-------------|----------------------------------------------------|
| 1 Discovery (to 18 Dec)       | Idea, interviews, discovery document      | In progress | Discovery document done 15 Dec; interviews pending |
| 2 Prototype (19 Dec – 9 Jan)  | Static screens, repository, CI, board     | Planned     | Includes the Christmas break                       |
| 3 Data (10 – 23 Jan)          | Data Dragon import, backend, async states | Planned     |                                                    |
| 4 Statistics (24 Jan – 6 Feb) | Collector, real comparisons, persistence  | Planned     |                                                    |
| 5 Release (7 – 20 Feb)        | Runes, tests, legal notice, demo          | Planned     | Dates to be aligned with the course calendar       |

# 7. Testing and quality

- Unit tests for the comparison logic and data parsing (pure Dart, in lib/models).

- Widget tests for each screen, including loading, empty and error states and narrow screens.

- Repository tests with a fake server, as in Lab 6, so tests never call the real Riot API.

- Manual checks of each acceptance criterion before a pull request, recorded in its Evidence section.

- Usability check with 3 players from the interviews before the final demo.

# 8. Release and deployment

- Demo build for Android (APK) and web for the final presentation.

- Before any public release: register the product in the Riot Developer Portal, apply for a production key, publish a privacy notice.

- Configuration per environment in config/\<env\>.json; no credentials in the repository.

# 9. Maintenance and feedback

- Each new game patch: the collector refreshes the data; the app shows the patch label.

- Feedback from testers goes to the Backlog column and is prioritised at sprint planning.

- A short retrospective at the end of each sprint: what went well, what to change.

# 10. Decision log

| **Date**      | **Decision**                                                        | **Reason**                                                     |
|---------------|---------------------------------------------------------------------|----------------------------------------------------------------|
| 15 Dec 2026   | Build BuildCheck as a comparison tool, not a "best build" generator | Crowded market; Riot policy forbids dictating player decisions |
| 15 Dec 2026   | No user accounts in the MVP                                         | Data minimisation; many players are under 16                   |
| 15 Dec 2026   | Backend holds the Riot API key                                      | Riot policy: no key in distributed apps                        |
| by 9 Jan 2027 | Choose the backend: Supabase or Firebase                            | Decided in sprint 2 after a short spike with both              |
