import Foundation
import simd

/// Which part of the iPhone the compass bearing follows.
nonisolated enum HeadingSource: Equatable, Sendable {
    /// Phone held roughly flat: the bearing is where the top edge points.
    case topEdge
    /// Phone held upright: the bearing is where the back camera points.
    case backCamera
}

/// Compass math that doesn't depend on Core Location, so it can be unit-tested.
nonisolated enum CompassMath {
    /// Core Location heading accuracy (±degrees) above which we tell the user to recalibrate.
    static let poorAccuracyDeg = 15.0

    /// Tilt from flat (degrees) past which the phone switches to following the back camera,
    /// and the tilt below which it switches back. The gap keeps it from flickering in between.
    static let uprightAboveDeg = 55.0
    static let flatBelowDeg = 45.0

    static func isPoor(accuracyDeg: Double?) -> Bool {
        guard let accuracyDeg else { return false }
        return accuracyDeg > poorAccuracyDeg
    }

    /// Picks what the bearing should follow, given gravity's component along the screen's
    /// normal (device z, in g) and what it follows now.
    static func source(gravityZ: Double, current: HeadingSource) -> HeadingSource {
        let tilt = acos(min(abs(gravityZ), 1)) * 180 / .pi
        switch current {
        case .topEdge: return tilt > uprightAboveDeg ? .backCamera : .topEdge
        case .backCamera: return tilt < flatBelowDeg ? .topEdge : .backCamera
        }
    }

    /// Device-frame direction for a heading source (x right, y toward the top edge, z out of the screen).
    static func direction(for source: HeadingSource) -> SIMD3<Double> {
        source == .topEdge ? SIMD3(0, 1, 0) : SIMD3(0, 0, -1)
    }

    /// Magnetic heading (0–360°, clockwise from magnetic north) of a direction fixed to the device.
    /// `gravity` and `field` are in device coordinates, as Core Motion reports them; gravity points down.
    /// Returns nil when the inputs are degenerate or the direction is too close to vertical to have a heading.
    static func magneticHeading(of direction: SIMD3<Double>, gravity: SIMD3<Double>, field: SIMD3<Double>) -> Double? {
        let gLen = simd_length(gravity)
        guard gLen > 0.1 else { return nil }
        let down = gravity / gLen
        // The field's horizontal part points to magnetic north; its vertical (dip) part is discarded.
        let horizontal = field - simd_dot(field, down) * down
        let hLen = simd_length(horizontal)
        guard hLen > 1e-6 else { return nil }
        let north = horizontal / hLen
        let east = simd_cross(down, north)
        let n = simd_dot(direction, north)
        let e = simd_dot(direction, east)
        // Under ~11° from horizontal the projection is too short to trust.
        guard (n * n + e * e).squareRoot() > 0.2 else { return nil }
        return (atan2(e, n) * 180 / .pi).normalizedDegrees
    }

    /// Local magnetic declination (true − magnetic), in −180…180°.
    static func declination(trueHeading: Double, magneticHeading: Double) -> Double {
        let d = (trueHeading - magneticHeading).normalizedDegrees
        return d > 180 ? d - 360 : d
    }

    /// Smallest angle between two bearings (0…180°).
    static func angleBetween(_ a: Double, _ b: Double) -> Double {
        let d = (a - b).normalizedDegrees
        return min(d, 360 - d)
    }
}
