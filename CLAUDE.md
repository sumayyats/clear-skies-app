# Clear Skies (iPhone app)

A weather app where people share the sky above them, so others can see what it is like elsewhere, prepare for a trip and notice climate hazards. It is for a global audience; Indonesia is one example among many. **Main feature:** people post a picture of their sky with a short letter, and everyone sees those skies on an interactive 3D globe. The home screen IS the globe. It is not an official alert or forecasting service.

Mascot: **Orangi**, an orangutan. Tone: warm, calm, factual. Never scary, never preachy, never political attacks. Feel: CLEAN, CUTE, SIMPLE, lots of breathing room, native iOS.

The owner (Mayya, who builds the app) is a designer who is learning to code. **Explain in plain language, keep files small, comment anything non-obvious, and say exactly how to run things in Xcode.**

A sister project, the card game "Orangi's Clear Skies" (web, `~/Clear Skies Project`), is separate. **Never modify it.** Orangi artwork may be copied from it.

## Design: what to build from
**The design source of truth is the Figma section [ClearSkies](https://www.figma.com/design/Hlcs7bfqxONwuCEKjefy4y/Clear-Sky-Project?node-id=133-1030)** (file key `Hlcs7bfqxONwuCEKjefy4y`, page "Clear Skies v2 · app redesign", node `133:1030`). Where it differs from this file or from the current code, follow Figma and ask if unsure. The Swift code follows this design (December 2026).

Concept: a weather diary for anyone, anywhere. You photograph your sky like a polaroid, then write a short letter about it.

| Screen | Node |
|---|---|
| 01 Home (globe, weather pill, settings, Post your sky, search) | `142:22` |
| 02 Place preview | `143:17` |
| 3 Story viewer | `133:1254` |
| 03a Letter arrives (envelope front, stamp) | `143:63` |
| 03b Letter arrives (wax seal) | `133:855` |
| 04 Letter and polaroid | `143:86` |
| 05 Polaroid details (back), suggestions by weather | `143:107`, `201:20` |
| 06 Camera | `145:17` |
| 06 Camera, photo taken | `133:1141` |
| 07 Sky condition (10 choices) | `145:37` |
| 08 Write the letter (400 characters) | `145:71` |
| 09 Sent for review | `145:102` |
| 10 List view | `145:119` |
| 11 Settings | `145:148` |

- Icons: Figma page "Icon library" (node `155:17`). Painted icons are used as-is, never redrawn or recoloured.
- Button labels: 17pt SF Pro Rounded Semibold.
- Letters use a typewriter face (Special Elite in Figma): the envelope, the letter, the polaroid caption and everything on the back of the photo. Everything else is SF Pro Rounded.
- Paper is texture only (envelope, letter, stamp, wax seal). No added illustrations.

## Stack
- Swift + SwiftUI, iPhone only, portrait only, **minimum iOS 18**. Xcode 27. Native components first (TabView, sheets with detents, ShareLink, PhotosPicker, materials). Do not build replacements for system chrome.
- Small MVVM with `@Observable`.
- Globe: **RealityKit** sphere wearing a flat painted texture (one per theme, made from Natural Earth 110m land by `python3 Tools/make_flat_globe_textures.py ne_110m_land.geojson`). Pins and clusters are SwiftUI views placed with `GlobeMath` (same rotation as the 3D ball), so they stay crisp, tappable and VoiceOver-friendly. If you change the texture, check `GlobeMath.textureYawOffset` (Borneo pins must sit on Borneo). List view is the fallback. No deprecated APIs (no SceneKit).
- Weather pill (top of the globe): `LocalWeatherModel` + `OpenMeteoWeather` (free, no key, CC BY 4.0, credited in About). Replaced the old colour legend.
- Backend: **Supabase** (Postgres + Storage + anonymous sign-in). Real repository talks to Supabase; **mock mode** (in-memory) runs when `Config.plist` is missing.
- Tests: Swift Testing in `ClearSkiesTests`. Run with Cmd+U or the command below.
- No analytics, ads or tracking SDKs. Wrap local storage reads safely.

## Project file
Xcode 27 plain-text project: `ClearSkies.xcodeproj/project.xcproj`. Folders `ClearSkies/` and `ClearSkiesTests/` are **folder-synced**: any file added there appears in Xcode automatically. Close the project in Xcode before editing `project.xcproj` by hand.

## Structure
```
ClearSkies/
  App/            ClearSkiesApp, RootView (opens straight on the globe; no tab bar. Learn and Frame are hidden until they are ready)
  Features/       Globe (Home. `GlobeScreen` puts it together; `GlobeView` = the ball, `PlaceMapView` = Apple Maps once you zoom in close or open a place, zooming far out returns to the globe; `StoryBubble` = photo bubble, orange ring + number = skies you haven't watched, tracked on device by SeenSkies; tap opens `PlaceSheet` (photos, weather, latest skies), a photo there opens StoryViewer; `HomeBottomBar` = Post, search, filter; `SkyListView` = the list), Post (full screen, Figma 06 to 09: `CaptureStepView` = camera then polaroid, `ConditionStepView` = ten choices, `WriteLetterView` + `LetterEditor` = the letter on ruled paper with the city pill, `SentView`; Camera/CameraService), Letters (`LetterView` = envelope, seal, letter, back of the photo; `YourLettersView` = letters from saved places; `SavedPlacesView`; `SafetyMenu` + `SafetyFlow` + `ReportSheet` = Report and Block, always about the sky that was showing when "..." was tapped; `PaperPieces` = envelope, stamp, polaroid; `WeatherTip` = the suggestion on the back of the photo), Learn, Frame, Themes (4 themes: Clear Day, Haze, Night, Golden Hour; ThemeStore remembers the choice; Night turns the app dark), Settings (Figma 11, 15 to 18: `SettingsView`, `CommunityRulesView` with the `RuleCards` also used before a first post, `ReportOrBlockView` + blocked people, `LegalPage` and `ContactView` with placeholders, `AboutView`. Home city: `HomeCityView`, saved by `HomeCityStore`; feeds the weather pill via `LocalWeatherModel` and the "About 120 km from London" line via `SkyText.distanceFromHome`)
  Core/
    Data/         SkyRepository (protocol), Mock + Supabase implementations, AppConfig, BlockList, SavedPlaces (bookmarks, on this phone), PlaceWeather (weather details + US AQI from Open-Meteo), AppEnvironment
    Models/       Sky, City, SkyCondition (the ten sky choices: name, painted icon, colour, Orangi pose)
    DesignSystem/ Colors, Typography, Spacing, CSButton styles, CardRow + SheetPage (the white cards and page shapes in Settings), Glass (glass/frozen), CountryFlag, OrangiView, Chips, SceneBackground, DesignSystemPreview
    Utilities/    ImageProcessor (resize + strip metadata), CitySearch (about 9,300 bundled cities, use `CitySearch.bundled`), Problem (friendly error sentences, "You're offline"), GlobeMath (projection + clustering), GlobeDrag (keeps the touched spot under your finger)
  Resources/      Config.example.plist, Localizable.xcstrings
  Assets.xcassets colour sets (light+dark), Orangi poses, Flags/ (248 circle flags as SVG)
ClearSkiesTests/
Tools/            `make_flat_globe_textures.py` (globe textures) and `make_cities.py` (Resources/cities.json from GeoNames; how to run is at the top of each file)
supabase/         migration.sql, then migration_003 (locks two helper functions) and migration_004 (ten conditions, 400-character letters), README.md
```

## Commands
```bash
# Build for the simulator (iPhone 17)
xcodebuild -project ClearSkies.xcodeproj -scheme ClearSkies -destination 'platform=iOS Simulator,name=iPhone 17' build
# Run tests
xcodebuild test -project ClearSkies.xcodeproj -scheme ClearSkies -destination 'platform=iOS Simulator,name=iPhone 17'
```
In Xcode: pick **iPhone 17** at the top, press Cmd+R to run, Cmd+U to test.

To see the offline messages with sample data, start the app with the argument `-rehearseOffline` (Xcode: Product > Scheme > Edit Scheme > Run > Arguments).

## Design system in the current code (from Figma "Clear Sky Project", file key Hlcs7bfqxONwuCEKjefy4y)
- Brand system page `4:54`, Orangi page `0:1`, Orangi poses `22:511`, country flags `12:331`.
- Colours live in `Assets.xcassets` as colour sets named after Figma variables (`SemanticPrimary`, `PaletteSky400`...). Use `.csPrimary`, `.csInk`, `CSPalette.sky400`. **Dark values are proposals** (Figma has light only). Red sky `#C0392B` is a proposal.
- Type: SF Pro Rounded via text styles (`.csHeadline`, `.csBody`...) so Dynamic Type works. The only other face is the typewriter one for letters: `.csLetter` (Special Elite, Apache 2.0, registered at launch by `LetterFont`). Page titles use `.roundedTitle(...)`, because iOS draws `.navigationTitle` in plain SF Pro.
- Shapes: pill for anything you tap, 28 for cards, 16 for inputs.
- Buttons: `CSButtonStyle` (primary, secondary, outline, text, leaf, ember), `CSFloatingButtonStyle` (solid orange, soft shadow, **no gradients**), `CSGlassButtonStyle`, `CSIconButtonStyle`.
- Surfaces: `csGlass` (native Liquid Glass on iOS 26+, material before) and `csFrozen` (icy look). Use sparingly.
- Orangi: `OrangiView(pose:mood:height:)`. Poses come from the Figma sheet and are used **as drawn**. Never redraw, recolour, crop or replace Orangi. Emotions come from animation only (sway, bounce, cough shake, hands up and down).
- Flags: `CountryFlag(code:)` uses `flag-xx` SVGs from the Figma flag page; emoji only if missing. Palestine is `PS`.

## Globe performance notes
- A theme change swaps the texture on the same ball. Never rebuild the 3D view (no `.id(theme)`): quick rebuilds once left the globe blank until a restart.
- Zoom: +/− buttons in the corner, pinch (0.6–3.5×). Tapping a bubble of several places zooms in two gentle steps, then opens the map. Keep decoration views (shading, shadow) from changing the globe's layout size: an oversized child once pushed the whole ball off-centre.
- Pins live in their own view (`PinsLayer`) so the ~30 updates a second only redraw pins, not the 3D view. No endless pin animations. Gestures sit on the whole globe (a drag that starts on a pin still turns it). Judge smoothness in a **Release** build or on a real phone: Debug builds (Xcode's default Run) are much slower.

## Rules from the brief
- **Accessibility:** VoiceOver labels everywhere, Dynamic Type, 44pt minimum tap targets, WCAG AA contrast, Reduce Motion respected (no auto-spin, no big transitions), globe has an accessible list alternative.
- **Motion:** springy, short, purposeful. Subtle haptics (`sensoryFeedback`) on key taps.
- **Privacy:** CITY LEVEL ONLY. Store the city centre, never an address. Device location is used ONLY after a tap on "Use my location" (weather pill or Post city step): one lookup, snapped on device to the nearest bundled city (`CityLocator`), coordinates thrown away. The remembered `homeCity` is a city, not a position. Open-Meteo receives only that city's centre point (rounded). Photos are resized (max 1600px long side) and re-encoded on device so EXIF/GPS is removed. No faces or personal info.
- **Security:** Row Level Security on every table. Public reads only approved rows. Signed-in (anonymous) users insert skies only as `pending` with their own `author_id`, and insert reports. No updates or deletes from the app. Never put the service-role key in the app. Rate limits in the database.
- **App Review 1.2 (user-generated content):** posts reviewed before they appear; Report and Block on every post (blocked ids stored on device); terms accepted on first post; support email in About; report handling documented in MODERATION.md.
- **Content:** do not invent statistics, quotes, URLs or medical claims. Plain language from well-known public-health advice, a Sources section per article, `TODO` markers where the owner must verify. List every TODO in `TODO.md`. Sensitive topics (government, companies, named people): factual and sourced, no accusations.
- **Credits:** circle-flags (MIT), Natural Earth (public domain), GeoNames (CC BY 4.0), Special Elite font (Apache 2.0), app built by Mayya, Orangi artwork by Lulu (Orangi's illustrator). The Haze Frame credit to Anies Baswedan is HIDDEN for now (commented out in AboutView); do not show it until Mayya says so, and never use his picture or artwork.
- Put all user-facing text in the String Catalog (`Localizable.xcstrings`) so Bahasa Indonesia is easy later.
- Do not build (backlog): petitions, live fire hotspots, Bahasa Indonesia, "official source" posts, accounts/reactions/comments/push/widget, iPad/Android/web.

## Order of work
1 plan, 2 design system, 3 app shell + config + migration + mock mode, 4 Post your sky, 5 Globe, 6 Report/Block/terms/MODERATION.md, 7 Learn + Themes, 8 Haze Frame, 9 polish. Pause for review after steps 2, 5 and 7.

## Secrets
`ClearSkies/Resources/Config.plist` (git-ignored) holds `SupabaseURL` and `SupabaseAnonKey` (public anon key only). Copy from `Config.example.plist`.
