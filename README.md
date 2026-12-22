# Vidora

A free-tier, YouTube-style video sharing project using Supabase and Render Static Sites.

## Deploy on Render
1. Push this repository to GitHub.
2. In Render, choose **New → Static Site** and connect `anthonydev-1/vidora`.
3. Render detects `render.yaml`. The publish directory is the repository root.
4. Deploy. No paid Render service is required for this static frontend.

## Connect Supabase
1. Open your existing YapGuard project in Supabase.
2. Run `supabase/schema.sql` in the SQL Editor.
3. Open Project Settings → API and copy the **Project URL** and **anon/public key**.
4. Add them to `config.js` as `VIDORA_SUPABASE_URL` and `VIDORA_SUPABASE_ANON_KEY`.
5. Commit the updated config.js and redeploy.

The anon/public key is intended for browser use. Never expose the service_role key.

## Free-tier limits
This app uses Supabase Auth, Postgres and Storage. Free plans have storage, bandwidth and database limits. Video upload and playback consume bandwidth; this project cannot provide unlimited YouTube-scale hosting for free. Keep uploads modest and monitor Supabase usage.

## Current implementation
The frontend supports email/password auth, public video feed, search, category filtering, uploads, playback, likes, comments and history when the Supabase schema and config are installed. More advanced creator analytics, subscriptions and playlists can be added in later iterations.