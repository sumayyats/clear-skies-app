import Testing
@testable import ClearSkies

// Tests for the suggestion on the back of the photo.

struct WeatherTipTests {
    private func tip(_ condition: SkyCondition, _ temperature: Double? = nil, aqi: Int? = nil) -> String {
        WeatherTip.text(condition, temperatureC: temperature, aqi: aqi)
    }

    @Test func aWalkIsOnlySuggestedWhenItIsSafe() {
        #expect(tip(.clear, 20, aqi: 40).contains("walk"))
        #expect(tip(.clear).contains("walk"))                       // no figures saved: goes by the sky
        #expect(!tip(.clear, 20, aqi: 101).contains("walk"))        // unhealthy air
        #expect(!tip(.clear, 32, aqi: 40).contains("walk"))         // very hot
        #expect(!tip(.clear, 0, aqi: 40).contains("walk"))          // very cold
        for condition in [SkyCondition.haze, .smokeOrAsh, .fire, .flood, .heavyRain] {
            #expect(!tip(condition, 20, aqi: 10).contains("walk"))
        }
    }

    @Test func dangerComesBeforeTheTemperature() {
        #expect(tip(.flood, -5, aqi: 300) == tip(.flood))
        #expect(tip(.fire, 40, aqi: 300) == tip(.fire))
        #expect(tip(.haze, 40) == tip(.haze))
    }

    @Test func coldAndRainGetTheRightClothes() {
        #expect(tip(.clear, -10).contains("gloves"))
        #expect(tip(.clear, 8).contains("warm coat"))
        #expect(tip(.rain, 18).contains("umbrella"))
        #expect(tip(.rain, 3).contains("warm, waterproof"))
    }
}
