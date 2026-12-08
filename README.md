# Courtside Board

Live app: https://quweining518.github.io/courtside-board/

Adult tennis clinics and camps near Northwestern (Evanston), in North Jersey and across the US, by level. Weekly calendar, bookings, saved programs, and accounts so each friend keeps their own lists.

It is a plain website (no build step) that installs on phones from the browser. Accounts and saved data use a free Supabase project.

## Files

- `index.html`: the whole app, including the program data (`P`) and weekly class times (`WK`).
- `config.js`: your Supabase Project URL and publishable key. Empty means no accounts; saves stay in each browser.
- `supabase/setup.sql`: creates the table and the rules that keep each person's data private.
- `manifest.webmanifest`, `sw.js`, `icons/`: let people install it on their phone and open it offline.
- `vendor/supabase.js`: Supabase's browser library (MIT licence, see `vendor/SUPABASE-LICENSE.txt`).

## One-time setup (about 10 minutes)

### 1. Supabase (accounts and saved data)

1. Sign up at supabase.com and create a new project (free plan). Pick a region near New York or Chicago.
2. Open **SQL Editor**, paste all of `supabase/setup.sql`, and click **Run**.
3. Open **Authentication > Sign In / Providers > Email** and turn **Confirm email** off. Supabase's built-in mailer only sends to your own team, so friends would never get a confirmation email. With it off, friends can sign up with an email and password straight away.
4. Open **Project Settings > API Keys** (or **Connect**). Copy the **Project URL** and the **publishable** key (it starts with `sb_publishable_`, or use the older `anon` key). Never use the `secret` or `service_role` key here.
5. Put both into `config.js`.

### 2. Publish the site (GitHub Pages)

1. The repository must be **public** for free GitHub Pages. It holds only the app and public club info; the publishable key is designed to be public.
2. Repository **Settings > Pages**: Source **Deploy from a branch**, branch `main`, folder `/ (root)`.
3. The site appears at `https://<your-username>.github.io/<repo-name>/` within a minute or two.
4. Back in Supabase, **Authentication > URL Configuration**: set **Site URL** to that address.

### 3. Booking-open alerts (push and email)

1. Supabase > SQL Editor > New query: paste `supabase/notify.sql` and click Run.
2. GitHub repo > Settings > Secrets and variables > Actions > New repository secret:
   - `SUPABASE_SERVICE_KEY`: Supabase > Project Settings > API Keys > Secret keys (starts with `sb_secret_`). Never put it in any file.
   - `VAPID_PRIVATE_KEY`: the private half of the push key pair. The public half is in `config.js`.
3. Optional, for email: make a free Brevo account, verify a sender address, then add secrets `BREVO_API_KEY` and `ALERT_FROM_EMAIL`.
4. Actions tab > "Send booking alerts" > Run workflow, to check it runs green.

The workflow runs every 10 minutes and alerts fire 15 minutes before booking opens. GitHub sometimes starts scheduled runs late, so an alert can arrive a little later than that.
On iPhone, notifications only work after Share > Add to Home Screen and opening the app from there.

## Good to know

- Free Supabase projects pause after about a week with no activity. Opening the app or the Supabase dashboard counts. If it pauses, click **Restore** in the dashboard; nobody's data is lost. Until then the app still works, with saves kept in the browser.
- Password reset by email needs your own mail sender (Supabase **Authentication > Emails > SMTP Settings**, for example a free Brevo or Resend account). Until then, a friend who forgets a password can create a new account.
- Town search uses the free Open-Meteo geocoding service for non-commercial use.
