# Moderation: how Clear Skies handles posts and reports

Clear Skies shows photos that people post, so Apple's App Review rule 1.2 (user-generated content) applies.
This page says what the app does and what **you (the owner) do** when something comes in.
Anything marked **TODO** needs a decision or a real value from you.

## What the app already does
1. **Posts are reviewed before they appear.** Every new sky is saved as `pending`. The globe and list only show `approved` skies (Row Level Security in `supabase/migration.sql` enforces this on the server, not just in the app).
2. **Terms on first post.** Before the first post, a short "Before you post" sheet asks the person to agree to the community rules (no faces or personal information, skies only, city level only, posts are checked, report and block exist). If the rules change, raise `TermsAcceptance.currentVersion` and everyone is asked again.
3. **Report on every post.** The "..." menu on every sky (story viewer and detail sheet) has **Report**. The reasons are: shows a face or personal info, offensive or unsafe, not a sky photo, spam or misleading. Reports are saved in the `reports` table with the reporter's anonymous id. People can't read other people's reports.
4. **Block on every post.** "Block this person" hides all of that person's skies on this phone. The blocked ids are stored only on the device.
5. **Limits.** The database allows 3 new skies and 20 reports per person per 24 hours.
6. **Privacy by design.** Only the city is stored. Photos are resized and re-saved on the phone, which removes location and other metadata. No names, no accounts.
7. **Contact.** The support email is in Settings → Contact us (`AppConfig.supportEmail`, still to be filled in).

## Your routine (in the Supabase dashboard)
**Check new posts** (aim for at least once a day, more often during haze season). In *Table Editor → skies*, filter `status = pending`, open the photo (storage bucket `sky-photos`), then set `status`:
- `approved`: it is a sky photo, with no faces or personal information.
- `rejected`: anything else. Don't re-use or share the photo.

**Check reports.** In *Table Editor → reports*, look at new rows. For each one open the sky it points to, then:
- If the report is right: set the sky to `archived` (it disappears from the globe) and consider the author, see below.
- If it isn't: leave the sky as it is.

**Repeat problems.** If the same `author_id` keeps posting things you reject or archive, ask for their anonymous account to be blocked from posting. TODO: decide how (for example a `banned_authors` table and an insert policy that checks it). The app does not build this yet.

## What counts as removable
Faces or recognisable people, car plates, house numbers or addresses, screenshots with personal details, anything graphic, hateful, sexual, or threatening, spam or ads, photos that are clearly not of the sky.
Tone for any reply: warm, calm and factual, never accusing.

## Targets (so users can trust the app)
- TODO: choose a target for reviewing new posts (for example "within 24 hours").
- Apple expects action on objectionable content reports quickly. TODO: choose a target (for example "within 24 hours") and put it in the Terms.

## Emergencies and legal requests
TODO: decide who handles legal removal requests or reports of someone in danger, and write that contact into the Terms and the About screen.

## Before App Store submission (checklist)
- [ ] Real support email in `AppConfig.supportEmail`.
- [ ] Real Terms of use and Privacy policy pages, linked in `AppConfig`. They should mention review, reporting, blocking and your response target.
- [ ] Someone (you) is ready to check `pending` posts and `reports` every day at launch.
- [ ] App Review notes: explain that posts are reviewed before they appear, and how to find Report and Block ("..." on any sky).
