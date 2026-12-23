import Foundation
import Testing
@testable import DangerMouseCore

@Test func trackpadsAreRecognised() {
    #expect(TrackpadAcceleration.isTrackpad(usagePage: 13, usage: 12))
}

@Test(arguments: [(1, 2), (1, 1), (1, 6), (12, 1), (13, 2), (13, 1), (1, 12), (65280, 11), (nil, nil), (13, nil), (nil, 12)] as [(Int?, Int?)])
func miceAndEverythingElseAreLeftAlone(page: Int?, usage: Int?) {
    #expect(!TrackpadAcceleration.isTrackpad(usagePage: page, usage: usage))
}

@Test func theOnlySettingItKnowsBelongsToTrackpads() {
    #expect(TrackpadAcceleration.key == "HIDTrackpadAcceleration")
}

@Test func offIsMinusOneOnApplesScale() {
    #expect(TrackpadAcceleration.off == -65536)
}

@Test func turningItBackOnRestoresTheTrackingSpeed() {
    #expect(TrackpadAcceleration.value(forTrackingSpeed: AppleSettings.trackingSpeed(from: nil)) == 45056) // what macOS uses if the slider was never moved
    #expect(TrackpadAcceleration.value(forTrackingSpeed: AppleSettings.trackingSpeed(from: 1.5)) == 98304)
    #expect(TrackpadAcceleration.value(forTrackingSpeed: AppleSettings.trackingSpeed(from: 0)) == 0)
    #expect(TrackpadAcceleration.value(forTrackingSpeed: AppleSettings.trackingSpeed(from: 3)) == 196608)
}

@Test(arguments: [Double.nan, .infinity, -.infinity, 1e300, -5, 40])
func nonsenseTrackingSpeedsFallBackToTheDefault(_ stored: Double) {
    #expect(AppleSettings.trackingSpeed(from: stored) == 0.6875)
}

@Test func aTrackingSpeedThatIsNotANumberFallsBackToTheDefault() {
    #expect(AppleSettings.trackingSpeed(from: "fast") == 0.6875)
}
