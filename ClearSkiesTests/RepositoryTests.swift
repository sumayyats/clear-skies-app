import Testing
import Foundation
@testable import ClearSkies

// Tests for the data layer. They run against the in-memory mock, so they need no internet.
// Run them in Xcode with Cmd+U.

@MainActor
struct RepositoryTests {
    // A throwaway place to store the block list so tests never touch real settings.
    private func makeBlocks() -> BlockList {
        let suite = "tests.\(UUID().uuidString)"
        return BlockList(defaults: UserDefaults(suiteName: suite)!)
    }

    private func sky(status: SkyStatus, author: UUID = UUID(), minutesAgo: Double = 0) -> Sky {
        Sky(id: UUID(), createdAt: Date().addingTimeInterval(-minutesAgo * 60), authorId: author,
            city: "Pekanbaru", region: "Riau", countryCode: "ID", lat: 0.51, lng: 101.45,
            photoPath: "x.jpg", condition: .haze, note: nil, aqi: nil, tags: [], status: status)
    }

    @Test func listApprovedHidesPendingAndRejected() async throws {
        let repo = MockSkyRepository(
            skies: [sky(status: .approved), sky(status: .pending), sky(status: .rejected), sky(status: .archived)],
            blocks: makeBlocks())
        let result = try await repo.listApproved()
        #expect(result.count == 1)
        #expect(result.allSatisfy { $0.status == .approved })
    }

    @Test func listApprovedIsNewestFirst() async throws {
        let old = sky(status: .approved, minutesAgo: 60)
        let new = sky(status: .approved, minutesAgo: 1)
        let repo = MockSkyRepository(skies: [old, new], blocks: makeBlocks())
        let result = try await repo.listApproved()
        #expect(result.first?.id == new.id)
    }

    @Test func newPostStartsPendingAndIsNotListed() async throws {
        let repo = MockSkyRepository(blocks: makeBlocks())
        let city = City(name: "Kuching", region: "Sarawak", countryCode: "MY", lat: 1.55, lng: 110.34)
        try await repo.create(NewSky(city: city, condition: .clear, photoJPEG: Data([1, 2, 3])))
        #expect(repo.skies.count == 1)
        #expect(repo.skies[0].status == .pending)
        #expect(try await repo.listApproved().isEmpty)
    }

    @Test func autoApproveMakesNewPostVisible() async throws {
        let repo = MockSkyRepository(blocks: makeBlocks(), autoApprove: true)
        let city = City(name: "Kuching", region: nil, countryCode: "MY", lat: 1.55, lng: 110.34)
        try await repo.create(NewSky(city: city, condition: .fire, photoJPEG: Data()))
        #expect(try await repo.listApproved().count == 1)
    }

    @Test func blockingHidesThatAuthorsPosts() async throws {
        let bad = UUID()
        let repo = MockSkyRepository(
            skies: [sky(status: .approved, author: bad), sky(status: .approved)],
            blocks: makeBlocks())
        #expect(try await repo.listApproved().count == 2)
        await repo.block(authorID: bad)
        let after = try await repo.listApproved()
        #expect(after.count == 1)
        #expect(after.allSatisfy { $0.authorId != bad })
    }

    @Test func blockedPeopleShowTheirCityUntilUnblocked() {
        let blocks = makeBlocks()
        let someone = UUID(), older = UUID()
        blocks.add(older)                                   // blocked before the app remembered cities
        blocks.remember(city: "London", for: someone)
        blocks.add(someone)
        #expect(blocks.people == [.init(id: older, city: nil), .init(id: someone, city: "London")])

        blocks.remove(someone)
        #expect(blocks.people == [.init(id: older, city: nil)])
        blocks.add(someone)
        #expect(blocks.people.allSatisfy { $0.city == nil })   // the city was forgotten too
    }

    @Test func reportsAreRecorded() async throws {
        let repo = MockSkyRepository(blocks: makeBlocks())
        let id = UUID()
        try await repo.report(skyID: id, reason: "Shows a face")
        #expect(repo.reports.count == 1)
        #expect(repo.reports[0].skyID == id)
    }

    @Test func blockListRemembersAndForgets() {
        let blocks = makeBlocks()
        let id = UUID()
        #expect(!blocks.contains(id))
        blocks.add(id)
        #expect(blocks.contains(id))
        blocks.remove(id)
        #expect(!blocks.contains(id))
    }
}
