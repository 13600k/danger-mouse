import Testing
@testable import MotionStats

@Test func summarisesSteadyMovementWithOneStall() {
    let s = MotionStats(milliseconds: Array(repeating: 1.0, count: 199) + [30], stallThreshold: 12)
    #expect(s.count == 200)
    #expect(s.median == 1)
    #expect(s.p99 == 1)
    #expect(s.longest == 30)
    #expect(s.stalls == 1)
}

@Test func orderOfSamplesDoesNotMatter() {
    #expect(MotionStats(milliseconds: [9, 1, 5], stallThreshold: 8) == MotionStats(milliseconds: [1, 5, 9], stallThreshold: 8))
    #expect(MotionStats(milliseconds: [9, 1, 5], stallThreshold: 8).median == 5)
}

@Test func noMovementIsAllZeros() {
    let s = MotionStats(milliseconds: [], stallThreshold: 12)
    #expect(s.count == 0 && s.median == 0 && s.p99 == 0 && s.longest == 0 && s.stalls == 0)
}
