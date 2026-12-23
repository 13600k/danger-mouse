/// Summary of a list of times in milliseconds.
public struct MotionStats: Equatable, Sendable {
    public var count = 0, median = 0.0, p99 = 0.0, longest = 0.0, stalls = 0

    public init(milliseconds samples: [Double], stallThreshold: Double) {
        guard !samples.isEmpty else { return }
        let sorted = samples.sorted()
        count = sorted.count
        median = sorted[(count - 1) / 2]
        p99 = sorted[(count - 1) * 99 / 100]
        longest = sorted[count - 1]
        stalls = sorted.count { $0 > stallThreshold }
    }
}
