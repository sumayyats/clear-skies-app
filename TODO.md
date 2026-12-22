# TODO (things only you can do or confirm)

## New Figma design: please decide before it is built
- [ ] **Envelope button** on Place preview (it replaced Share): what does tapping it do, and do you still want sharing?
- [ ] **Write back** (screen 04): replies need their own review, report and block rules.
- [ ] **Names on letters** ("Aisyah wrote..."): posting is anonymous today. Decide whether people choose a display name.
- [ ] **Extra details** (screen 05: smell, visibility, mask): are these asked when posting? Screens 07 and 08 do not ask for them.
- [ ] **Temperature and air quality** must come from a real data source, with its credit shown.
- [ ] **Saved places** (Settings) is new and needs building.

## Needed before App Store
- [ ] **Apple Developer account** (paid) and a real **bundle identifier**. The project keeps a placeholder until then.
- [ ] **App Store Connect**: create the app record, fill the App Privacy "nutrition label" (see below), add screenshots, age rating.
- [ ] **Privacy policy URL** and **Terms of use URL** (App Review needs both). Replace the placeholders in `Core/Data/AppConfig.swift`.
- [ ] **Support email**. Replace `support@example.com` in `AppConfig.swift`.
- [ ] **Game URL** for the Play card in Learn. Replace the placeholder in `AppConfig.swift`.
- [ ] **Supabase project**: follow `supabase/README.md` (create project, anonymous sign-in on, run `migration.sql`, add keys to `Config.plist`).
- [ ] Check that the name "Clear Skies" is available in App Store Connect.

## Moderation and terms (see MODERATION.md)
- [ ] **Terms wording**: the "Before you post" sheet (`Features/Post/TermsSheet.swift`) has short plain rules. Have them checked, and make sure your real Terms page says the same.
- [ ] Decide your **review and report response times** and a way to **block repeat posters** (MODERATION.md lists the TODOs).
- [ ] Decide who handles **emergency or legal requests** and add that contact.

## Please confirm (my proposals)
- [ ] **Dark mode colours**: Figma has light values only. Dark values are in `Assets.xcassets` (colour sets named `Semantic...`). Replace or approve.
- [ ] **Red sky colour** `#C0392B` (`PaletteRedSky`): not in Figma. Confirm or replace.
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
- [ ] **Cities list**: `Resources/cities.json` is a STARTER list of about 70 cities (now including 15 in the United Kingdom) (Indonesia, neighbours, a few fire regions worldwide) with approximate city-centre coordinates. Replace with a GeoNames subset (CC BY 4.0). Needs your OK to download it.
- [ ] **Camera**: the live viewfinder and taking a photo can only be tested on a real iPhone (the simulator has no camera).
- [ ] Posting and reporting to Supabase are written but untested until your Supabase project and `Config.plist` exist.
- [ ] Globe: test on a real older iPhone for smoothness (simulator looks smooth).
- [x] Home city setting in Settings (used for the weather pill and the "km away" line on each sky).
- [ ] **Home city distance unit:** the "About 120 km from Kuching" line always says km. Check you are happy with that (US visitors would see km too).

## Location and weather (added for "Use my location")
- [ ] **Open-Meteo licence:** the free service is for NON-commercial use and needs the credit (already in About). If Clear Skies ever earns money, get their paid plan or switch provider.
- [ ] **App Store privacy answers:** in App Store Connect declare *Coarse Location*, used for app functionality, not linked to you, not used for tracking. Also mention in your privacy policy that location is used once to find the nearest city and is never stored.
- [ ] **Check the permission sentence** (Info.plist `NSLocationWhenInUseUsageDescription`, set in the project settings) matches how you want to say it.
- [ ] Cities list is ~500 cities: someone far from all of them (200 km+) gets "No city near you yet". Add more cities to `cities.json` if you see that.
