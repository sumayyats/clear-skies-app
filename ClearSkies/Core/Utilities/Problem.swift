import Foundation

// Turns an error into one calm sentence. No internet gets its own, because then it isn't the app's fault
// and there is something you can do.

enum Problem {
    static func isOffline(_ error: Error) -> Bool {
        switch (error as? URLError)?.code {
        case .notConnectedToInternet, .networkConnectionLost, .dataNotAllowed, .internationalRoamingOff, .timedOut: true
        default: false
        }
    }

    static func sentence(for error: Error) -> String {
        isOffline(error)
            ? String(localized: "You’re offline. Check your internet connection and try again.")
            : error.localizedDescription
    }
}
