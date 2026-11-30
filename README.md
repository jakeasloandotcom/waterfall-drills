# Waterfall Drills

Duolingo-style drills for CPG finance: unit economics, gross margin, working capital, the capital stack, cap tables, and CEO equity. One self-contained `index.html`, no build step. Optional accounts and a leaderboard run on Supabase.

## Run it locally

Open `index.html` in a browser. That's it.

## Publish on GitHub Pages

1. Create a new repository on GitHub (for example `waterfall-drills`). Public is required for free GitHub Pages.
2. Push this folder:
   ```bash
   git init
   git add .
   git commit -m "Initial commit: Waterfall Drills"
   git branch -M main
   git remote add origin https://github.com/<your-username>/waterfall-drills.git
   git push -u origin main
   ```
3. On GitHub: **Settings → Pages → Build and deployment → Source: Deploy from a branch → Branch: `main` / root → Save**.
4. After a minute or two the site is live at `https://<your-username>.github.io/waterfall-drills/`.

## How it works

- All lessons live in the `UNITS` array in `index.html`.
- Numeric questions use generators (`G(p => ...)`) with a per-lesson `setup()`, so every run gets new numbers.
- Progress, XP and streaks are saved in the browser's `localStorage`. Players who create an account (email + password) also sync progress to Supabase and appear on the leaderboard.
- Supabase setup lives in `supabase/setup.sql` (tables `profiles` = public name + XP, `progress` = private per player, both behind row level security). The publishable key in `index.html` is meant to be public.
- In Supabase, Authentication → Sign In / Providers → "Confirm email" is off, because the built-in email sender only reaches project team members. Add custom SMTP before turning it back on or adding password resets.

## Ideas for Claude Code

- Split `index.html` into `index.html`, `styles.css`, `app.js`, `lessons.js`.
- Add a lesson: copy an existing lesson object in `UNITS`, give it a new `id`, and write its `setup()` and question generators.
- Add a custom domain under **Settings → Pages**.
