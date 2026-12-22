# Vidora

A YouTube-style video sharing project. Supabase handles accounts and video metadata; Cloudflare R2 stores video and thumbnail files.

## Services

- **Frontend:** Render Static Site from the repository root.
- **API:** Render Node web service from the `server/` directory.
- **Accounts and database:** Your existing Supabase project.
- **Media storage:** Cloudflare R2 bucket named `vidora-videos`.

## Deploy on Render

1. Connect `anthonydev-1/vidora` to Render using the Blueprint in `render.yaml`.
2. Render creates the static frontend `vidora` and API service `vidora-api`.
3. In the **vidora-api** service, add the environment variables listed below.
4. Deploy the API, then deploy the static site.

## API environment variables

Set these only on the **vidora-api** service. Never add R2 credentials to `config.js`, `app.js`, or any public GitHub file.

| Variable | Value |
|---|---|
| `R2_ACCOUNT_ID` | Your Cloudflare account ID |
| `R2_ACCESS_KEY_ID` | Access key ID from the replacement R2 token |
| `R2_SECRET_ACCESS_KEY` | Secret access key from the replacement R2 token |
| `R2_BUCKET_NAME` | `vidora-videos` |
| `R2_ENDPOINT` | Your account's R2 S3 endpoint |
| `SUPABASE_URL` | Your Supabase project URL |
| `SUPABASE_ANON_KEY` | Your Supabase publishable/anon key |
| `FRONTEND_ORIGIN` | `https://vidora.onrender.com` (change if Render gives your site a different URL) |

The API checks the user's Supabase access token before issuing upload URLs. R2 credentials remain on the server. The API issues short-lived upload URLs and redirects playback requests to short-lived signed download URLs.

## Supabase setup

1. Open your existing YapGuard Supabase project.
2. Run `supabase/schema.sql` in the SQL Editor if you have not already.
3. The browser uses the public publishable/anon key in `config.js`. Never use a Supabase service-role or secret key in the frontend.

The existing `vidora_videos`, likes, comments and history tables remain in Supabase. The `video_path` and `thumbnail_path` fields store R2 object keys.

## Cloudflare R2 CORS

In the `vidora-videos` bucket, open **Settings → CORS policy** and add a rule allowing your exact Vidora frontend origin (for example `https://vidora.onrender.com`), method `PUT`, and request header `Content-Type`. This allows the browser to upload directly to R2 using a short-lived signed URL. Do not enable public bucket access.

## Free-tier notes

This setup uses free-tier services where available, but it is not unlimited. R2 storage and operation allowances have limits, and Render free services may sleep or have usage restrictions. Large videos consume storage and download bandwidth. Keep uploads modest and monitor your provider dashboards.

## Current features

Email/password accounts, public video feed, search, category filters, direct R2 uploads, playback, likes, comments and watch history. Subscriptions and playlists are still placeholders for future work.
