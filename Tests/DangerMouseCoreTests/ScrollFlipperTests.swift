import CoreGraphics
import Testing
@testable import DangerMouseCore

/// Every delta an app can read from a scroll event. Fixed-point values are raw 16.16 integers.
struct Deltas: Equatable {
    var line: [Int64], fixed: [Int64], point: [Int64]

    init(line: [Int64], fixed: [Int64], point: [Int64]) {
        (self.line, self.fixed, self.point) = (line, fixed, point)
    }
    init(_ e: CGEvent) {
        line = [.scrollWheelEventDeltaAxis1, .scrollWheelEventDeltaAxis2].map(e.getIntegerValueField)
        fixed = [.scrollWheelEventFixedPtDeltaAxis1, .scrollWheelEventFixedPtDeltaAxis2].map(e.getIntegerValueField)
        point = [.scrollWheelEventPointDeltaAxis1, .scrollWheelEventPointDeltaAxis2].map(e.getIntegerValueField)
    }
}

func scrollEvent(_ d: Deltas, continuous: Bool = false, phase: Int64 = 0, momentum: Int64 = 0) throws -> CGEvent {
    let e = try #require(CGEvent(scrollWheelEvent2Source: nil, units: .line, wheelCount: 2, wheel1: 0, wheel2: 0, wheel3: 0))
    e.setIntegerValueField(.scrollWheelEventDeltaAxis1, value: d.line[0])
    e.setIntegerValueField(.scrollWheelEventDeltaAxis2, value: d.line[1])
    e.setDoubleValueField(.scrollWheelEventFixedPtDeltaAxis1, value: Double(d.fixed[0]) / 65536)
    e.setDoubleValueField(.scrollWheelEventFixedPtDeltaAxis2, value: Double(d.fixed[1]) / 65536)
    e.setIntegerValueField(.scrollWheelEventPointDeltaAxis1, value: d.point[0])
    e.setIntegerValueField(.scrollWheelEventPointDeltaAxis2, value: d.point[1])
    e.setIntegerValueField(.scrollWheelEventIsContinuous, value: continuous ? 1 : 0)
    e.setIntegerValueField(.scrollWheelEventScrollPhase, value: phase)
    e.setIntegerValueField(.scrollWheelEventMomentumPhase, value: momentum)
    #expect(Deltas(e) == d, "the test event must hold exactly the values asked for")
    return e
}

// Deltas recorded from a real mouse wheel: slow notches, then faster ones.
@Test(arguments: [
    Deltas(line: [-1, 0], fixed: [-6554, 0], point: [-1, 0]),
    Deltas(line: [1, 0], fixed: [27525, 0], point: [5, 0]),
    Deltas(line: [1, 0], fixed: [49649, 0], point: [8, 0]),
])
func recordedWheelScrollIsReversedExactly(_ d: Deltas) throws {
    let e = try scrollEvent(d)
    ScrollFlipper.flipIfWheel(e)
    #expect(Deltas(e) == Deltas(line: d.line.map(-), fixed: d.fixed.map(-), point: d.point.map(-)))
}

@Test func sidewaysWheelScrollIsReversedToo() throws {
    let e = try scrollEvent(Deltas(line: [0, 2], fixed: [0, 98304], point: [0, 15]))
    ScrollFlipper.flipIfWheel(e)
    #expect(Deltas(e) == Deltas(line: [0, -2], fixed: [0, -98304], point: [0, -15]))
}

// (phase, momentum) pairs recorded from trackpads: touch, begin, move, end, cancel, then coasting.
@Test(arguments: [(128, 0), (1, 0), (2, 0), (4, 0), (8, 0), (0, 1), (0, 2), (0, 3)] as [(Int64, Int64)])
func trackpadScrollIsLeftAlone(phase: Int64, momentum: Int64) throws {
    let d = Deltas(line: [-1, 0], fixed: [-39322, 0], point: [-3, 2])
    let e = try scrollEvent(d, continuous: true, phase: phase, momentum: momentum)
    ScrollFlipper.flipIfWheel(e)
    #expect(Deltas(e) == d)
}

// macOS also reports each wheel movement before and after its own scroll acceleration.
// These fields hold fractions: reading them as integers always gives 0.
private let preciseFields: [CGEventField] = [
    .scrollWheelEventAcceleratedDeltaAxis1, .scrollWheelEventAcceleratedDeltaAxis2,
    .scrollWheelEventRawDeltaAxis1, .scrollWheelEventRawDeltaAxis2,
]

@Test(arguments: [(false, -1.0), (true, 1.0)])
func rawAndAcceleratedDeltasFollowTheSameRule(continuous: Bool, expectedSign: Double) throws {
    let values = [1.75, -0.5, 1.0, -0.25]
    let e = try scrollEvent(Deltas(line: [1, 0], fixed: [6554, 0], point: [1, 0]), continuous: continuous)
    for (field, value) in zip(preciseFields, values) { e.setDoubleValueField(field, value: value) }
    ScrollFlipper.flipIfWheel(e)
    #expect(preciseFields.map(e.getDoubleValueField) == values.map { $0 * expectedSign })
}
