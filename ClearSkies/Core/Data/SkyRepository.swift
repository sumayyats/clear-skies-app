import Foundation

// The one doorway between the screens and the data. Screens only talk to this protocol,
// so they never care whether the data is fake (Mock) or real (Supabase).
//
// A "protocol" is a list of things a type promises it can do.

protocol SkyRepository {
    /// Approved skies only, newest first, with blocked authors already hidden.
    func listApproved() async throws -> [Sky]

    /// Send a new sky. It starts as "pending" and appears only after you approve it.
    func create(_ draft: NewSky) async throws

    /// Report a post to the moderator (you).
    func report(skyID: UUID, reason: String) async throws

    /// Hide everything by this author on this device.
    func block(authorID: UUID) async

    /// Where to load a sky's photo from (nil when there is no photo, e.g. sample pins).
    func photoURL(for sky: Sky) -> URL?

    /// The small copy of the photo, for bubbles and lists. The full photo when there is no small one.
    func thumbURL(for sky: Sky) -> URL?
}

extension SkyRepository {
    func photoURL(for sky: Sky) -> URL? { nil }
    func thumbURL(for sky: Sky) -> URL? { photoURL(for: sky) }
}

enum SkyRepositoryError: LocalizedError {
    case notImplementedYet(String)
    case badResponse(Int)
    case server(String)

    var errorDescription: String? {
        switch self {
        case .notImplementedYet(let what): "\(what) is not built yet."
        case .badResponse(let code): "Something went wrong (code \(code)). Please try again."
        case .server(let message): message
        }
    }
}
