# Setting up Supabase for Clear Skies

You only need this when you want real data. Until then the app runs in **mock mode**
(fake, in-memory data) and you can ignore this folder.

## 1. Create the project (about 5 minutes)
1. Make a free account at supabase.com and click **New project**. Pick a region near Southeast Asia (for example Singapore).
2. Wait until the project says it is ready.

## 2. Turn on anonymous sign-in
The app signs people in anonymously behind the scenes, so nobody needs an account.
Dashboard > **Authentication** > **Sign In / Providers** > switch on **Allow anonymous sign-ins**.

## 3. Run the migration
Dashboard > **SQL Editor** > **New query**, paste all of `migration.sql`, press **Run**.
Then do the same with `migration_003_lock_rate_limit_functions.sql` (a security tidy-up), and then `migration_004_letters_and_conditions.sql` (ten sky conditions, 400-character letters).

Already ran an older `migration.sql` (before Cloudy and Rainy existed)? Run `migration_002_cloudy_rainy.sql` once the same way, before number 003.
`migration.sql` creates the `skies` and `reports` tables, the security rules, the posting limits and the
`sky-photos` storage bucket. If you see "already exists" errors, it was already run.

## 4. Give the app its keys
Dashboard > **Project Settings** > **API**. Copy two values:
- **Project URL**
- **anon public** key (the PUBLIC one)

In Xcode, copy `ClearSkies/Resources/Config.example.plist` to `ClearSkies/Resources/Config.plist`
and paste the two values in. `Config.plist` is git-ignored so it is never committed.

> Never put the **service_role** key in the app or in git. It can read and change everything.

## What the security rules do
| Who | Can | Cannot |
|---|---|---|
| Anyone | Read **approved** skies | Read pending or rejected skies |
| Signed-in (anonymous) user | Add a sky as **pending**, as themselves. Add a report. Read their own skies. Upload a photo into their own folder | Edit or delete anything. Post as someone else. Post as "approved" |
| You, in the dashboard | Everything | n/a |

Limits: 3 skies and 20 reports per person per 24 hours. Photos: JPEG or HEIC, up to 1.5 MB.

See `MODERATION.md` (written in step 6) for how to approve posts.
