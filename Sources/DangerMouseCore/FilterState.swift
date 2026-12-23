/// Whether the scroll filter should run and, if not, what is stopping it.
public enum FilterState: Equatable, Sendable {
    case active, off, needsPermission, needsNaturalScrolling

    public static func resolve(wanted: Bool, permitted: Bool, naturalScrolling: Bool) -> FilterState {
        guard wanted else { return .off }
        guard permitted else { return .needsPermission }
        // With natural scrolling off, macOS already gives mice the standard direction.
        return naturalScrolling ? .active : .needsNaturalScrolling
    }
}
