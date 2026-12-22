import Testing
import Foundation
@testable import ClearSkies

// Tests for stories: Report and Block stay on the sky you tapped "..." on, and going back works.

@MainActor
struct StoryTests {
    private func sky(_ city: String) -> Sky {
        Sky(id: UUID(), createdAt: Date(), authorId: UUID(), city: city, region: nil, countryCode: "GB",
            lat: 51.5, lng: -0.1, photoPath: "x", condition: .cloudy, note: nil, aqi: nil, tags: [], status: .approved)
    }

    @Test func reportAndBlockStayOnTheSkyThatWasTapped() {
        for choice in [SafetyFlow.Step.report, .block] {
            let skies = [sky("Singapore"), sky("Edinburgh")]
            var story = StoryPosition(count: skies.count, start: 0)
            var flow = SafetyFlow()
            flow.open(skies[story.index])
            #expect(flow.isBusy)                          // the story pauses from the first tap

            let moved = story.next()                      // even if the story behind had moved on
            #expect(moved)
            #expect(skies[story.index].city == "Edinburgh")
            flow.leaveMenu(for: flow.sky!)
            flow.close(.menu)                             // iOS reports the menu gone after the choice
            #expect(flow.isBusy)
            flow.show(choice)
            #expect(flow.step == choice)
            #expect(flow.sky?.authorId == skies[0].authorId)

            flow.close(choice)
            #expect(!flow.isBusy)
        }
    }

    @Test func theChoiceSurvivesWhenTheMenuClosesFirst() {
        let tapped = sky("Singapore")
        var flow = SafetyFlow()
        flow.open(tapped)
        flow.close(.menu)                                 // iOS may also report it gone before the choice
        flow.leaveMenu(for: tapped)
        flow.show(.block)
        #expect(flow.step == .block)
        #expect(flow.sky?.id == tapped.id)
    }

    @Test func cancellingTheMenuLetsTheStoryPlayOn() {
        var flow = SafetyFlow()
        flow.open(sky("Singapore"))
        flow.close(.menu)
        #expect(!flow.isBusy)
        flow.show(.block)                                 // nothing was chosen, so nothing opens
        #expect(flow.step == nil)
    }

    @Test func goingBackRestartsTheSkyOrShowsTheOneBefore() {
        var story = StoryPosition(count: 3, start: 1)
        let halfWay = story.play(for: 2)
        #expect(!halfWay)
        story.back(autoplays: true)                       // half way: start this one again
        #expect(story.index == 1)
        #expect(story.progress == 0)
        story.back(autoplays: true)                       // just started: the one before
        #expect(story.index == 0)
        story.back(autoplays: true)                       // nothing before the first
        #expect(story.index == 0)
    }

    @Test func withReduceMotionBackAlwaysGoesBack() {
        var story = StoryPosition(count: 2, start: 1)
        _ = story.play(for: StoryPosition.secondsPerSky)      // a full bar doesn't mean "start again" here
        story.back(autoplays: false)
        #expect(story.index == 0)
    }

    @Test func aStoryEndsAfterItsLastSky() {
        var story = StoryPosition(count: 2, start: 9)     // too far: starts on the last one
        #expect(story.index == 1)
        let finished = story.play(for: 5)
        let hasMore = story.next()
        #expect(finished)
        #expect(!hasMore)
    }
}
