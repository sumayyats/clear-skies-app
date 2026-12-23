# Clear Skies

Clear Skies is an iPhone weather diary: share a photo of your sky with a short letter, and see what it looks like where others are. Post a photo from your city, explore skies from around the world on an interactive globe, and tap a place to see its skies as photo stories.

From everyday weather to wildfire haze, Clear Skies invites you to notice how skies change and see the world through someone else's eyes. The project began with a focus on raising awareness of forest fires and haze in Indonesia. Orangi the orangutan is the app's mascot.

> Part of the Clear Skies Project. The sister project, the card game "Orangi's Clear Skies", lives in a separate repository.

## Design

The app is built around polaroids and letters. The design to build from is in [Figma](https://www.figma.com/design/Hlcs7bfqxONwuCEKjefy4y/Clear-Sky-Project?node-id=133-1030). Details are in [CLAUDE.md](CLAUDE.md).

## Features in the current build

- **Globe home screen.** A painted 3D globe (RealityKit) with photo bubbles. A number shows skies you haven't watched yet. Zoom in close and it becomes a map.
- **Post your sky.** Take or pick a photo, choose one of ten skies, and write an optional letter of up to 400 characters. Posts are checked before they appear.
- **Letters.** Open the envelope, read the letter, and turn the photo over to see the weather that day. Save a place to find its letters in Your letters.
- **Place page and stories.** Tap a bubble to see a place and its weather, then watch its skies full screen. Report and Block are on every post.
- **Themes.** Clear Day, Haze, Night and Golden Hour.
- **Local weather pill.** From Open-Meteo, shown at the top of the globe.
- **List view** as an accessible alternative to the globe.
- **Hidden until ready:** Learn and Haze Frame.

## Tech

- Swift and SwiftUI, iPhone only, portrait only, minimum iOS 18
- RealityKit for the globe, small MVVM with `@Observable`
- Supabase (Postgres, Storage, anonymous sign-in). A **mock mode** with sample data runs when no config file is present.
- Swift Testing for unit tests
- No analytics, ads or tracking SDKs

## Run it

1. Open `ClearSkies.xcodeproj` in Xcode.
2. Pick an iPhone simulator at the top (for example iPhone 17).
3. Press **Cmd+R** to run, or **Cmd+U** to run the tests.

Without any setup the app runs in mock mode, so you can try it straight away.

Or from the command line:

```bash
xcodebuild -project ClearSkies.xcodeproj -scheme ClearSkies \
  -destination 'platform=iOS Simulator,name=iPhone 17' build
```

For smoothness, judge the globe in a **Release** build or on a real phone. Debug builds are much slower.

## Connect the real backend (optional)

1. Create a Supabase project and run `supabase/migration.sql`, `supabase/migration_003_lock_rate_limit_functions.sql`, then `supabase/migration_004_letters_and_conditions.sql` (see `supabase/README.md`).
2. Copy `ClearSkies/Resources/Config.example.plist` to `ClearSkies/Resources/Config.plist`.
3. Fill in `SupabaseURL` and `SupabaseAnonKey`. Use the public anon key only, never the service-role key.

`Config.plist` is git-ignored and must never be committed.

## Project structure

```
ClearSkies/
  App/          App entry point and root view
  Features/     Globe, Post, Learn, Frame, Themes, Settings
  Core/         Data (repositories), Models, DesignSystem, Utilities
  Resources/    Config example, String Catalog
  Assets.xcassets
ClearSkiesTests/
Tools/          Scripts that painted the globe textures
supabase/       Database migrations and setup notes
```

More detail for contributors and Claude Code is in [CLAUDE.md](CLAUDE.md).

## Privacy and safety

- **City level only.** The app stores a city centre, never an address or GPS position.
- Photos are resized and re-saved on the phone, which removes EXIF and location data.
- Row Level Security: the public can only read approved posts, and the app can only add pending posts and reports.
- Posts are reviewed before they appear. See [MODERATION.md](MODERATION.md) for the routine.

## Open items

See [TODO.md](TODO.md) for things the owner still needs to verify, such as guidance text and sources.

## Credits

- Built by Mayya
- Orangi artwork by Lulu
- Country flags: [circle-flags](https://github.com/HatScripts/circle-flags) (MIT)
- Land shapes: [Natural Earth](https://www.naturalearthdata.com/) (public domain)
- Cities: [GeoNames](https://www.geonames.org/) (CC BY 4.0)
- Letter font: [Special Elite](https://github.com/google/fonts/tree/main/apache/specialelite) by Astigmatic (Apache License 2.0)
- Weather: [Open-Meteo](https://open-meteo.com/) (CC BY 4.0)
