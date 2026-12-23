# TODO (things only you can do or confirm)

## New Figma design
Decided: letters are anonymous, there are no replies, no smell/visibility/mask rows, and the envelope button opens Your letters.
- [ ] **Clear icon**: the Figma icon library has no painted Clear sun, so the app uses the line sun drawn on screen 07. Replace `SkyClear` if you paint one.
- [ ] **Letter font**: Special Elite has no Vietnamese, Greek or Cyrillic letters. The phone swaps in another font for those. Check you are happy with that.
- [ ] **Database**: run `supabase/migration_004_letters_and_conditions.sql` on the real Supabase project (it exists now, and has everything up to number 003).
- [x] **Air quality credit**: About now credits CAMS next to Open-Meteo. The place sheet sends Open-Meteo only the city's centre point.
- [ ] **Sample photos**: the four pictures in `Assets.xcassets/SamplePhotos` come from your Figma file, and the GitHub repo is public. Confirm you may share them, or send replacements.
- [x] **Envelope button** on the place sheet opens Your letters.

## Needed before App Store
- [ ] **Apple Developer account** (paid) and a real **bundle identifier**. The project keeps a placeholder until then.
- [ ] **App Store Connect**: create the app record, fill the App Privacy "nutrition label" (see below), add screenshots, age rating.
- [ ] **Privacy policy and Terms of use**: the pages in the app (`Features/Settings/LegalPage.swift`) are short summaries with an orange PLACEHOLDER line. Write the full texts, have them checked, then remove that line. App Store Connect also asks for a web address (URL) for the privacy policy.
- [ ] **Support email**: put it in `Core/Data/AppConfig.swift` (`supportEmail`). Until then, Contact us shows a placeholder and its button is off.
- [ ] **Game URL** for the Play card in Learn. Replace the placeholder in `AppConfig.swift`.
- [ ] **Supabase project**: follow `supabase/README.md` (create project, anonymous sign-in on, run `migration.sql`, add keys to `Config.plist`).
- [ ] Check that the name "Clear Skies" is available in App Store Connect.

## Moderation and terms (see MODERATION.md)
- [ ] **Terms wording**: the "Before you post" sheet (`Features/Post/TermsSheet.swift`) has short plain rules. Have them checked, and make sure your real Terms page says the same. The four rules are shared with Settings > Community rules (`RuleCards`).
- [ ] Decide your **review and report response times** and a way to **block repeat posters** (MODERATION.md lists the TODOs).
- [ ] Decide who handles **emergency or legal requests** and add that contact.

## Please confirm (my proposals)
- [ ] **Suggestions on the back of the photo** (`WeatherTip.swift`, Figma "05 Suggestions by weather"): please check the wording, and where cold (10°, 5°, 0°) and very hot (32°) begin. Those numbers are my proposal. Smoke, heat and flood wording was checked against [EPA](https://www.epa.gov/wildfires/reduce-your-smoke-exposure), [WHO](https://www.who.int/news-room/q-a-detail/heatwaves-how-to-stay-cool) and the [US National Weather Service](https://www.weather.gov/safety/flood-during). The other suggestions are common sense and have no source yet.
- [ ] **Dark mode colours**: Figma has light values only. Dark values are in `Assets.xcassets` (colour sets named `Semantic...`). Replace or approve.
- [ ] **Fire colour** `#C0392B` (`PaletteRedSky`, used before for Red sky): my proposal. Confirm or replace.
- [x] Pin colours stay readable on every theme (pins keep their colours and a white edge; checked on Night).

## App Privacy label notes (for App Store Connect)
- Collected: **photos** (you post them) and **city-level location** (the city you pick, not GPS).
- Not collected: precise location, contacts, identifiers for advertising.
- **No tracking, no ads, no analytics.**
- Anonymous account id is created so you can post without signing up (linked to your posts, not to your identity).

## Learn (waiting on you)
- [ ] You are gathering the **Learn resources** (what to do in haze, prevention, videos, the game link). Send them when ready and I'll build the Learn screens from them. Nothing is invented in the meantime.

## Themes
- [ ] Look at the four themes on a real iPhone (Night and Golden Hour especially) and say if you want different colours or a different playful theme.

## Content (Learn tab, step 7)
- [ ] Every article gets a Sources section with `TODO` markers. Verify or add links before release.

## Known gaps in the code so far
- [x] **Cities list**: `Resources/cities.json` now has about 9,300 GeoNames cities (CC BY 4.0), made by `Tools/make_cities.py`. The names and countries are GeoNames' own. Two countries on it have no flag on your Figma flag page (Israel and Kosovo), so they show the emoji flag.
- [ ] **Camera**: the live viewfinder and taking a photo can only be tested on a real iPhone (the simulator has no camera).
- [ ] Posting and reporting to Supabase are written but untested until your Supabase project and `Config.plist` exist.
- [ ] Globe: test on a real older iPhone for smoothness (simulator looks smooth).
- [x] Home city setting in Settings (used for the weather pill and the "km away" line on each sky).
- [ ] **Home city distance unit:** the "About 120 km from London" line always says km. Check you are happy with that (US visitors would see km too).

## Location and weather (added for "Use my location")
- [ ] **Open-Meteo licence:** the free service is for NON-commercial use and needs the credit (already in About). If Clear Skies ever earns money, get their paid plan or switch provider.
- [ ] **App Store privacy answers:** in App Store Connect declare *Coarse Location*, used for app functionality, not linked to you, not used for tracking. Also mention in your privacy policy that location is used once to find the nearest city and is never stored.
- [ ] **Check the permission sentence** (Info.plist `NSLocationWhenInUseUsageDescription`, set in the project settings) matches how you want to say it.
- [ ] If someone gets "No city near you yet", they are more than 200 km from every city in the list. Tell me the place and I'll add it.
