import CoreGraphics
import Testing
@testable import DangerMouseCore

@Test func naturalScrollingIsOnUntilTheUserTurnsItOff() {
    #expect(AppleSettings.naturalScrolling(from: nil))
    #expect(AppleSettings.naturalScrolling(from: true))
    #expect(!AppleSettings.naturalScrolling(from: false))
}

@Test func mouseAccelerationIsOnUntilTheUserTurnsItOff() {
    #expect(!AppleSettings.mouseAccelerationIsOff(from: nil))
    #expect(!AppleSettings.mouseAccelerationIsOff(from: 0))
    #expect(AppleSettings.mouseAccelerationIsOff(from: 1))
}

@Test func filterRunsOnlyWhenEverythingAllowsIt() {
    #expect(FilterState.resolve(wanted: true, permitted: true, naturalScrolling: true) == .active)
    #expect(FilterState.resolve(wanted: false, permitted: true, naturalScrolling: true) == .off)
    #expect(FilterState.resolve(wanted: true, permitted: true, naturalScrolling: false) == .needsNaturalScrolling)
}

@Test func missingPermissionIsReportedBeforeNaturalScrolling() {
    #expect(FilterState.resolve(wanted: true, permitted: false, naturalScrolling: false) == .needsPermission)
}

@Test func turningItOffNeverAsksForPermission() {
    #expect(FilterState.resolve(wanted: false, permitted: false, naturalScrolling: false) == .off)
}

@Test func maskCoversScrollEventsAndNothingElse() {
    #expect(TapMask.scrollOnly == 1 << 22) // kCGEventScrollWheel
    #expect(!TapMask.includesMotion(TapMask.scrollOnly))
}

@Test(arguments: [CGEventType.mouseMoved, .leftMouseDragged, .rightMouseDragged, .otherMouseDragged])
func everyKindOfMouseMovementIsRecognised(_ type: CGEventType) {
    #expect(TapMask.includesMotion(1 << type.rawValue))
}

@Test func clicksAreNotMovement() {
    #expect(!TapMask.includesMotion(1 << CGEventType.leftMouseDown.rawValue))
}
