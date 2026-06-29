# VWL Outreach Hub — Setup Guide

A small one-page website where professors submit outreach material (publications, media coverage, talks, conferences, …) and the outreach team sees everything in one chronological inbox.

You build the whole thing yourself by clicking through Supabase — **no programming required**. It takes about 15 minutes. The parts only you can do are listed below; everything else is already coded.

You have three files:

- **`index.html`** — the website itself (login, upload form, admin inbox).
- **`supabase-setup.sql`** — sets up the database (you paste it once).
- **`SETUP.md`** — this guide.

---

## Step 1 — Create a free Supabase account

1. Go to **https://supabase.com** and click **Start your project** → sign up (GitHub or e-mail).
2. Click **New project**.
   - **Name:** `vwl-outreach` (anything).
   - **Database password:** pick one and save it somewhere (you rarely need it).
   - **Region:** choose **Europe (Frankfurt) `eu-central-1`** — keeps data in the EU, best for a Swiss university.
3. Wait ~2 minutes while the project is created.

## Step 2 — Create the database

1. In the left sidebar click **SQL Editor** → **New query**.
2. Open **`supabase-setup.sql`**, copy the entire content, paste it into the editor.
3. Click **Run** (bottom right). You should see "Success. No rows returned." That created all tables, security rules, and the file-storage bucket.

## Step 3 — Get your two connection values

1. Left sidebar → **Project Settings** (gear icon) → **API**.
2. Copy two values:
   - **Project URL** — looks like `https://abcdxyz.supabase.co`
   - **anon public** key — a long string under "Project API keys".

> The **anon** key is safe to put in a public webpage. Do **not** use the `service_role` key.

## Step 4 — Connect the website to your project

1. Open **`index.html`** in any text editor (Notepad, TextEdit, VS Code…).
2. Near the top of the `<script>` section you'll find:

   ```js
   const SUPABASE_URL      = "YOUR_SUPABASE_URL";
   const SUPABASE_ANON_KEY = "YOUR_SUPABASE_ANON_KEY";
   ```

3. Replace the two placeholders with your real values from Step 3. Keep the quotes. Save.

That's it — the site is now functional.

## Step 5 — Tell Supabase where the login links may return to

So that the magic-link e-mails send people back to your site:

1. Supabase → **Authentication** → **URL Configuration**.
2. **Site URL:** the address where the site will live (see Step 7). For local testing use `http://localhost:8000`.
3. Add the same address under **Redirect URLs**. You can add several (local + final URL).

## Step 6 — Test it locally (optional but recommended)

The page must be opened over `http://…`, **not** by double-clicking the file (magic links won't work from a `file://` path).

- Easiest way, if you have Python: open a terminal in the folder with `index.html` and run
  `python3 -m http.server 8000`
  then open **http://localhost:8000** in your browser.
- Enter your e-mail → check inbox → click the link → enter your name → you're in. You'll see the submission form.

## Step 7 — Put it online

The site is a single static file, so hosting is free and easy. Pick one:

- **Netlify Drop** (no account needed for a quick test): go to **https://app.netlify.com/drop** and drag the folder in. You get a public URL instantly.
- **Cloudflare Pages / GitHub Pages / Vercel** — also free; connect a folder or repo.
- **University web space** — ask the VWL/IT web admin to host the single `index.html`. This is the cleanest long-term option.

After it's online, copy the final URL back into Supabase **Authentication → URL Configuration** (Step 5) as Site URL + Redirect URL.

## Step 8 — Make yourself (and your team) an "outreach admin"

Everyone logs in the same way. New users are normal **professors** by default (they see the upload form). The **outreach team** sees the inbox with everyone's submissions. To promote someone:

1. That person logs in **once** (so their account exists).
2. Supabase → **SQL Editor** → **New query**, run:

   ```sql
   update public.profiles set role = 'admin' where email = 'your.name@unibe.ch';
   ```

3. They refresh the page → they now see the **Outreach inbox** instead of the upload form.

Repeat for each outreach team member.

---

## Day-to-day use

**Professors:** open the site → enter e-mail → click the link in their inbox → fill the form. Only the **title** is required; type, date, description, an external link, and any number of files (PDF, images, Word, PowerPoint, Excel…) are optional. The "My submissions" tab shows what they've sent.

**Outreach team:** open the site → log in → see every submission newest-first, with author, type, date, description, links, and downloadable files. Filter by type, by person, or search the text.

---

## Good to know

- **Free tier:** 50,000 users, 500 MB database, 1 GB file storage — far more than you'll need. If file storage ever runs low, you can clear old files or upgrade.
- **Inactivity pause:** a free Supabase project pauses after ~1 week with zero activity. If that happens, just open your Supabase dashboard and click **Restore** — data is kept.
- **Adding/renaming submission types:** edit the `SUBMISSION_TYPES` list near the top of `index.html` (label + value pairs). No database change needed.
- **Privacy:** files live in a *private* bucket; downloads use short-lived signed links. Professors can only see their own submissions; only admins see everything. With the Frankfurt region, data stays in the EU. If the university later wants full control, the same `index.html` can be pointed at a university-hosted database.

---

## Quick troubleshooting

- **"This page is not connected to its database yet."** → Step 4 wasn't done (placeholders still in `index.html`).
- **Magic link does nothing / wrong page** → the URL isn't in Supabase **Redirect URLs** (Step 5), or you opened the file via `file://` instead of `http://` (Step 6).
- **Login works but can't submit / empty inbox** → the SQL in Step 2 didn't run successfully; re-run `supabase-setup.sql`.
- **An admin still sees the upload form** → they must log in once *before* you run the `update … set role='admin'` query, then refresh.
