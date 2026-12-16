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

1. Get a development key at https://developer.riotgames.com (it expires
   every 24 hours).
2. Install the Supabase CLI (`npm i -g supabase` or `npx supabase`), then:

```bash
npx supabase login
npx supabase link --project-ref YOUR-PROJECT-REF
npx supabase secrets set RIOT_API_KEY=RGAPI-...
npx supabase functions deploy live-game
npx supabase functions deploy delete-account
```

Renew the Riot key every day with `secrets set` while you use a development key.

## 3. Run the app

```bash
flutter pub get
flutter run -d chrome --dart-define-from-file=config/dev.json
```

## 4. Release candidate (signed Android build from a tag)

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
