# AGENTS.md

Instructions for coding agents working in this project.

## Project

BuildCheck: a Flutter app that compares League of Legends items for a
specific enemy team. A student course project; prefer simple, readable code
and explain what you changed and why.

## Commands

```bash
flutter pub get
flutter analyze    # must report "No issues found!"
flutter test       # every test must pass
```

Run both after every change and report their real output. Never claim a
check passed without running it.

## Conventions

- Material widgets from `package:material_ui/material_ui.dart`.
- Layers and state ownership are described in `ARCHITECTURE.md`; follow them.
- Provider state is replaced, never changed in place.
- Game data comes only from Data Dragon through `DataDragonRepository`;
  never call the network from a widget.
- Tests never use a real server: use the fakes in test/fixtures.dart
  (`FakeAuthRepository`, `FakeFavouritesRepository`, `FakeLiveGameRepository`).
- Tests never use the real network: use `MockClient` or
  `FakeGameDataRepository` (test/fixtures.dart).
- Explanations highlight decisions; never write text that tells the player
  what to buy (Riot developer policy).

## Boundaries

- Change only the files named in the task. Ask before touching others.
- Do not add packages or edit `pubspec.yaml` without asking.
- Never put an API key, token or password in the code or in the repository.
  `config/*.json` holds settings and is ignored by git; only the example is
  committed. The Riot key and the service-role key exist only as Supabase
  secrets.
- Every server table needs row-level security in a migration under
  `supabase/migrations/`.
- Do not delete or weaken tests to make them pass.
- Do not commit, push or open pull requests; the developer does that.
- Update `ARCHITECTURE.md` in the same change when the structure changes.
