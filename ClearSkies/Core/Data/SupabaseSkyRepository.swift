import Foundation

// The real backend (Supabase), talking to its plain web API with only the public anon key.
//  - Reading approved skies needs no sign-in.
//  - Posting: sign in anonymously, upload the photo into "<user id>/<random>.jpg",
//    then add the row. The server fills in id, date, author and status ("pending").
//  - Reporting: add a row to "reports".
//
// Safety: Row Level Security on the database decides what this key may do (see
// supabase/migration.sql). Even if someone copies the key out of the app, it can only read
// approved posts and add pending ones.

final class SupabaseSkyRepository: SkyRepository {
    private let baseURL: URL
    private let anonKey: String
    private let blocks: BlockList
    private let session: URLSession
    private let auth: SupabaseAuth

    init(baseURL: URL, anonKey: String, blocks: BlockList = BlockList(), session: URLSession = .shared) {
        self.baseURL = baseURL
        self.anonKey = anonKey
        self.blocks = blocks
        self.session = session
        self.auth = SupabaseAuth(baseURL: baseURL, anonKey: anonKey, session: session)
    }

    // MARK: Read

    func listApproved() async throws -> [Sky] {
        var comps = URLComponents(url: baseURL.appendingPathComponent("rest/v1/skies"), resolvingAgainstBaseURL: false)!
        comps.queryItems = [
            URLQueryItem(name: "select", value: "*"),
            URLQueryItem(name: "status", value: "eq.approved"),
            URLQueryItem(name: "order", value: "created_at.desc"),
            URLQueryItem(name: "limit", value: "500"),
        ]
        var request = URLRequest(url: comps.url!)
        request.setValue(anonKey, forHTTPHeaderField: "apikey")
        request.setValue("Bearer \(anonKey)", forHTTPHeaderField: "Authorization")

        let (data, response) = try await session.data(for: request)
        try SupabaseHTTP.check(response, data)
        return try Self.decoder.decode([Sky].self, from: data).filter { !blocks.contains($0.authorId) }
    }

    /// Public web address of a stored photo (only approved posts ever reveal their path).
    func photoURL(for sky: Sky) -> URL? {
        sky.isSample ? nil : baseURL.appendingPathComponent("storage/v1/object/public/sky-photos/\(sky.photoPath)")
    }

    func thumbURL(for sky: Sky) -> URL? {
        guard !sky.isSample, let small = sky.thumbPath else { return photoURL(for: sky) }
        return baseURL.appendingPathComponent("storage/v1/object/public/sky-photos/\(small)")
    }

    // MARK: Write

    func create(_ draft: NewSky) async throws {
        let signedIn = try await auth.validSession()

        // 1. Upload the photo into this user's own folder (lower-case id, as the server expects).
        let name = "\(signedIn.userId.uuidString.lowercased())/\(UUID().uuidString.lowercased())"
        let path = "\(name).jpg"
        try await uploadPhoto(draft.photoJPEG, to: path, token: signedIn.accessToken)
        // The small copy is only there for speed: if it fails, the post still goes through without it.
        var thumbPath: String?
        if let thumb = draft.thumbJPEG,
           (try? await uploadPhoto(thumb, to: "\(name)-small.jpg", token: signedIn.accessToken)) != nil {
            thumbPath = "\(name)-small.jpg"
        }

        // 2. Add the row. We don't ask for it back ("return=minimal").
        var body: [String: Any] = [
            "city": draft.city.name,
            "country_code": draft.city.countryCode,
            "lat": draft.city.lat,
            "lng": draft.city.lng,
            "photo_path": path,
            "condition": draft.condition.rawValue,
        ]
        if let region = draft.city.region { body["region"] = region }
        if let note = draft.note, !note.isEmpty { body["note"] = note }
        if let aqi = draft.aqi { body["aqi"] = aqi }
        if let temperature = draft.temperatureC { body["temperature_c"] = temperature }
        if let thumbPath { body["thumb_path"] = thumbPath }

        try await postRow(table: "skies", body: body, token: signedIn.accessToken)
    }

    func report(skyID: UUID, reason: String) async throws {
        let signedIn = try await auth.validSession()
        try await postRow(table: "reports",
                          body: ["sky_id": skyID.uuidString.lowercased(), "reason": reason],
                          token: signedIn.accessToken)
    }

    func block(authorID: UUID) async {
        blocks.add(authorID)
    }

    // MARK: Helpers

    private func uploadPhoto(_ jpeg: Data, to path: String, token: String) async throws {
        var request = URLRequest(url: baseURL.appendingPathComponent("storage/v1/object/sky-photos/\(path)"))
        request.httpMethod = "POST"
        authorize(&request, token: token)
        request.setValue("image/jpeg", forHTTPHeaderField: "Content-Type")
        request.setValue("false", forHTTPHeaderField: "x-upsert")
        let (data, response) = try await session.upload(for: request, from: jpeg)
        try SupabaseHTTP.check(response, data)
    }

    private func postRow(table: String, body: [String: Any], token: String) async throws {
        var request = URLRequest(url: baseURL.appendingPathComponent("rest/v1/\(table)"))
        request.httpMethod = "POST"
        authorize(&request, token: token)
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("return=minimal", forHTTPHeaderField: "Prefer")
        request.httpBody = try JSONSerialization.data(withJSONObject: body)
        let (data, response) = try await session.data(for: request)
        try SupabaseHTTP.check(response, data)
    }

    private func authorize(_ request: inout URLRequest, token: String) {
        request.setValue(anonKey, forHTTPHeaderField: "apikey")
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
    }

    static let decoder: JSONDecoder = {
        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        decoder.dateDecodingStrategy = .custom { decoder in
            let text = try decoder.singleValueContainer().decode(String.self)
            let formatter = ISO8601DateFormatter()
            formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
            if let date = formatter.date(from: text) { return date }
            formatter.formatOptions = [.withInternetDateTime]
            if let date = formatter.date(from: text) { return date }
            throw DecodingError.dataCorrupted(.init(codingPath: [], debugDescription: "Bad date \(text)"))
        }
        return decoder
    }()
}
