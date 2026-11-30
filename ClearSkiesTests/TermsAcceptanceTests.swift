import Testing
import Foundation
import UIKit
@testable import ClearSkies

struct TermsAcceptanceTests {
    /// A throwaway UserDefaults so tests never touch real saved data.
    private func freshDefaults() -> UserDefaults {
        let name = "test-\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: name)!
        defaults.removePersistentDomain(forName: name)
        return defaults
    }

    @Test func startsNotAccepted() {
        #expect(TermsAcceptance(defaults: freshDefaults()).hasAccepted == false)
    }

    @Test func rememberingAcceptance() {
        let defaults = freshDefaults()
        TermsAcceptance(defaults: defaults).accept()
        #expect(TermsAcceptance(defaults: defaults).hasAccepted)     // a new launch still remembers
    }

    @Test func seenSkiesRemembersWatchedIDs() {
        let defaults = freshDefaults()
        let id = UUID()
        let seen = SeenSkies(defaults: defaults)
        #expect(seen.contains(id) == false)
        seen.mark(id)
        #expect(SeenSkies(defaults: defaults).contains(id))
    }
}

struct ThemeStoreTests {
    private func freshDefaults() -> UserDefaults {
        let name = "test-\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: name)!
        defaults.removePersistentDomain(forName: name)
        return defaults
    }

    @Test func followsThePhoneByDefault() {
        let store = ThemeStore(defaults: freshDefaults())
        #expect(store.isAutomatic)
        #expect(store.resolved(systemIsDark: false) == .clearDay)
        #expect(store.resolved(systemIsDark: true) == .night)
    }

    @Test func aChosenThemeWinsOverThePhone() {
        let defaults = freshDefaults()
        ThemeStore(defaults: defaults).select(.goldenHour)
        let store = ThemeStore(defaults: defaults)      // a new launch remembers it
        #expect(store.resolved(systemIsDark: true) == .goldenHour)
        #expect(store.resolved(systemIsDark: false) == .goldenHour)
    }

    @Test func matchMyPhoneClearsTheChoice() {
        let defaults = freshDefaults()
        let store = ThemeStore(defaults: defaults)
        store.select(.night)
        store.useAutomatic()
        #expect(ThemeStore(defaults: defaults).isAutomatic)
    }

    @Test func unknownSavedValueMeansAutomatic() {
        let defaults = freshDefaults()
        defaults.set("not-a-theme", forKey: "globeTheme")
        #expect(ThemeStore(defaults: defaults).isAutomatic)
    }

    @Test func everyThemeHasATextureInTheApp() {
        for theme in GlobeTheme.allCases {
            #expect(UIImage(named: theme.textureName) != nil, "missing texture \(theme.textureName)")
        }
    }
}
