# Render + Supabase free pilot

The root render.yaml selects a free Docker web service. It uses Supabase for database
state and private uploads; no persistent Render disk is needed. Local mode still uses SQLite.

1. Create a Free Supabase project. Run deploy/supabase.sql in its SQL editor.
   It creates the backend-only state table and a private rebite-private bucket.
   Anonymous/authenticated Supabase clients have no access to the state table or RPC.
2. Publish the repository privately on GitHub, excluding .env, data, uploads and builds.
3. Connect that repository to Render and create a Blueprint from render.yaml.
4. Supply SUPABASE_URL, SUPABASE_SECRET_KEY (server secret or legacy service-role key),
   and CORS_ORIGIN (the Flutter web origin). Render generates separate signing secrets.
   Never place the Supabase secret in Flutter, Git, screenshots, or chat messages.
5. Check /health, /docs and registration/login against the HTTPS onrender.com address.
   Register a personal customer account before promoting it to admin.
6. Update Flutter's REBITE_API_URL and rebuild/reinstall the app.

## Data persistence

The pilot retains the existing API's in-memory models. Each API request reloads a versioned
database snapshot; writes commit through a compare-and-swap Postgres function before the
success response is sent. Requests within a process are serialized. Conflicting deployment
instances receive 503 instead of silently overwriting data. Reload before retrying a failed
non-idempotent action. This is suitable only for small pilot datasets; move to normalized
Postgres queries and row-level transactions before scaling traffic/data.

Meal photos are fetched through the authenticated API. Registration documents remain private.
Temporary uploads are removed after cloud upload. An upload whose metadata save fails can
leave an unreferenced private object; periodically review these for storage retention.

The cloud database starts empty. Local demo accounts/data are not automatically transferred.
Do not seed demo accounts in production. Make independent database and object backups.

## Admin setup

With the API stopped, run scripts/promote-admin.js using STORAGE_BACKEND=supabase,
SUPABASE_URL, SUPABASE_SECRET_KEY, and API_STOPPED=yes in a trusted shell. Pass the
registered email as the argument. Restart the service and log in again afterward.
Do not place secrets on the command line or in source control.

## Free plan limitations

Render can sleep after 15 minutes of inactivity; the next request may take about a minute.
Supabase may pause after seven days of low activity. Free quotas and availability can change:
https://render.com/docs/free and https://supabase.com/pricing.
This setup does not promise uninterrupted production hosting. Password recovery, social login,
and online payments remain unconfigured as documented in the backend README.

## Web dashboard release

The same Docker service hosts the Flutter dashboard at /dashboard/ and redirects / there.
API routes remain under /api/v1 and documentation stays at /docs. Web sign-in opens directly;
admin accounts see moderation, accounts, orders, complaint replies and decision history.

Build from repository root before committing a web release:

```sh
flutter build web --release --no-web-resources-cdn --base-href=/dashboard/ --dart-define=REBITE_API_URL=https://rebite-api.onrender.com/api/v1
python3 scripts/package-web.py
```

`backend/public` is a generated, tracked release bundle so the free Render Docker builder
only needs Node, not an additional Flutter SDK installation. Never copy environment files
into this directory. Rebuild it whenever Flutter changes. Static assets use revalidation.

Profile photos use private storage and only their owner can fetch them. Changing a password
invalidates existing access and refresh sessions. Retired profile objects remain private;
include them in the periodic orphan-storage cleanup noted above.

Remaining external integrations: Google/Apple sign-in, email/SMS password recovery, and
online card payments require configured providers. Cash and free donation orders work.
