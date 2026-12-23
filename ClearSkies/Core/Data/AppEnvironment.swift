import Foundation
import Observation

// The app's shared "toolbox": created once at launch and handed to every screen.
// `@Observable` means SwiftUI redraws any screen that reads a value that changes.

@Observable
final class AppEnvironment {
    let skies: SkyRepository
    let blocks: BlockList
    let themes: ThemeStore        // which globe theme is on
    let terms: TermsAcceptance   // whether you've agreed to the community rules
    let seen: SeenSkies          // skies you've already watched (drives the "new" numbers)
    let saved: SavedPlaces       // places you bookmarked, saved on this phone
    let homeCity: HomeCityStore  // your home city (Settings > Home city), saved on this phone
    let localWeather: LocalWeatherModel  // the weather pill, which shows your home city's weather
    let isMockMode: Bool

    init(skies: SkyRepository, blocks: BlockList, seen: SeenSkies = SeenSkies(), terms: TermsAcceptance = TermsAcceptance(), themes: ThemeStore = ThemeStore(), homeCity: HomeCityStore = HomeCityStore(), saved: SavedPlaces = SavedPlaces(), isMockMode: Bool) {
        self.skies = skies
        self.blocks = blocks
        self.seen = seen
        self.terms = terms
        self.themes = themes
        self.homeCity = homeCity
        self.saved = saved
        self.localWeather = LocalWeatherModel(home: homeCity)
        self.isMockMode = isMockMode
    }

    /// Picks the real backend when Config.plist has keys, otherwise the mock one.
    static func make() -> AppEnvironment {
        let blocks = BlockList()
        if let url = AppConfig.supabaseURL, let key = AppConfig.supabaseAnonKey {
            return AppEnvironment(
                skies: SupabaseSkyRepository(baseURL: url, anonKey: key, blocks: blocks),
                blocks: blocks, isMockMode: false)
        }
        let seed = AppConfig.showSampleSkies ? Sky.samples() : []
        return AppEnvironment(
            skies: MockSkyRepository(skies: seed, blocks: blocks, autoApprove: true),
            blocks: blocks,
            homeCity: HomeCityStore(sample: AppConfig.showSampleSkies ? .sampleHome : nil),
            isMockMode: true)
    }
}
