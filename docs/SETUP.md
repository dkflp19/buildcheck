# Setup: backend, Riot key and release signing

## 1. Supabase project (once)

1. Create a free project at https://supabase.com. Choose an **EU** region.
2. *SQL Editor*: run `supabase/migrations/20261216000000_favourites.sql`.
3. *Authentication > Providers > Email*: keep it on. For a demo you can turn
   off "Confirm email"; then new accounts can sign in at once.
4. *Project Settings > API Keys*: copy the **Project URL** and the
   **publishable** key (`sb_publishable_…`, or the legacy **anon** key) into
   `config/dev.json` as `SUPABASE_ANON_KEY` (copy `config/dev.example.json`).
   Never use the secret / `service_role` key in the app.

## 2. Server functions and the Riot key

1. Get a development key at https://developer.riotgames.com (sign in with
   your Riot account; the key starts with `RGAPI-` and expires every 24 hours).
2. In the Supabase dashboard: *Edge Functions > Secrets*: add
   `RIOT_API_KEY` with that key. Renew it there every day you use it.
3. *Edge Functions > Deploy a new function > Via Editor*: name it
   `live-game`, paste `supabase/functions/live-game/index.ts`, deploy.
   Repeat with `delete-account` and `supabase/functions/delete-account/index.ts`.
   Keep "Verify JWT" on for both, so only signed-in users can call them.

With the Supabase CLI instead (needs Node.js):

```bash
npx supabase login
npx supabase link --project-ref YOUR-PROJECT-REF
npx supabase secrets set RIOT_API_KEY=RGAPI-...
npx supabase functions deploy live-game
npx supabase functions deploy delete-account
```

## 3. Win rates from real games (optional, needs the Riot key)

1. *SQL Editor*: run `supabase/migrations/20261216120000_win_rates.sql`.
2. *Edge Functions > Secrets*: add `COLLECTOR_TOKEN` with a long random
   value (for example from a password generator). Optional:
   `COLLECT_PLATFORM` (default `euw1`).
3. Deploy `supabase/functions/collect-matches/index.ts` as `collect-matches`
   with **Verify JWT turned off** (the token protects it instead).
4. *Database > Extensions*: enable `pg_cron` and `pg_net`.
5. Open `supabase/cron.sql`, put in your project ref and the same
   `COLLECTOR_TOKEN`, and run it in the SQL Editor.

Every 3 minutes the collector reads up to 80 ranked games (Challenger
players of one server) and adds their item results. After a few hours the
popular champions have enough games. It stops when the Riot development key
expires; the collected numbers stay.

## 4. Run the app

```bash
flutter pub get
flutter run -d chrome --dart-define-from-file=config/dev.json
```

## 5. Release candidate (signed Android build from a tag)

1. Create an upload key once (needs Java's `keytool`, for example from
   Android Studio or a JDK):

```bash
keytool -genkey -v -keystore upload-keystore.jks -keyalg RSA -keysize 2048 \
  -validity 10000 -alias upload
base64 -w 0 upload-keystore.jks > upload-keystore.b64   # Git Bash / Linux
```

   Keep the `.jks` file and its passwords in a password manager. Never commit it.
2. On GitHub: *Settings > Secrets and variables > Actions*, add
   `UPLOAD_KEYSTORE` (content of `upload-keystore.b64`), `KEYSTORE_PASSWORD`,
   `KEY_PASSWORD`, `SUPABASE_URL`, `SUPABASE_ANON_KEY`.
3. Tag a commit on `main`:

```bash
git tag v1.0.0 && git push origin v1.0.0
```

The `release` workflow runs analyze and tests, builds a signed App Bundle and
APK, refuses a debug-signed build, and attaches both to a GitHub release.
