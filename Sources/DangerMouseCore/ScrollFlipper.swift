import CoreGraphics

/// Reverses mouse wheel scrolling and leaves trackpad scrolling alone.
///
/// This runs for every scroll event, so it only reads and writes fields of the event itself.
public enum ScrollFlipper {
    /// macOS marks trackpad scrolling as continuous. A notched mouse wheel is not.
    public static func flipIfWheel(_ event: CGEvent) {
        guard event.getIntegerValueField(.scrollWheelEventIsContinuous) == 0 else { return }
        reverse(event, .scrollWheelEventDeltaAxis1, .scrollWheelEventFixedPtDeltaAxis1, .scrollWheelEventPointDeltaAxis1)
        reverse(event, .scrollWheelEventDeltaAxis2, .scrollWheelEventFixedPtDeltaAxis2, .scrollWheelEventPointDeltaAxis2)
        reverse(event, .scrollWheelEventAcceleratedDeltaAxis1)
        reverse(event, .scrollWheelEventAcceleratedDeltaAxis2)
        reverse(event, .scrollWheelEventRawDeltaAxis1)
        reverse(event, .scrollWheelEventRawDeltaAxis2)
    }

    private static func reverse(_ event: CGEvent, _ line: CGEventField, _ fixed: CGEventField, _ point: CGEventField) {
        let lineDelta = event.getIntegerValueField(line)
        let fixedDelta = event.getDoubleValueField(fixed)
        let pointDelta = event.getIntegerValueField(point)
        // Setting the line delta makes macOS recalculate the other two, so it has to go first.
        event.setIntegerValueField(line, value: -lineDelta)
        event.setDoubleValueField(fixed, value: -fixedDelta)
        event.setIntegerValueField(point, value: -pointDelta)
    }

    private static func reverse(_ event: CGEvent, _ field: CGEventField) {
        event.setDoubleValueField(field, value: -event.getDoubleValueField(field))
    }
}
