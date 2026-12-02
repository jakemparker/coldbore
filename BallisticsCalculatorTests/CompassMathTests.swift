import Foundation
import simd
import Testing
@testable import BallisticsCalculator

/// Builds a phone pose in the world (north, east, down) and reports gravity and the
/// magnetic field the way Core Motion would: in the phone's own x/y/z axes.
private struct Pose {
    let x: SIMD3<Double>, y: SIMD3<Double>, z: SIMD3<Double>

    /// Phone that starts flat (screen up, top edge toward `azimuth`) and is then tipped
    /// top-edge-up by `pitch` degrees. At 90° it's upright with the back camera facing `azimuth`.
    init(azimuth: Double, pitch: Double) {
        let a = azimuth * .pi / 180, p = pitch * .pi / 180
        let flatTop = SIMD3(cos(a), sin(a), 0)
        let up = SIMD3<Double>(0, 0, -1)
        y = flatTop * cos(p) + up * sin(p)
        z = up * cos(p) - flatTop * sin(p)
        x = simd_cross(y, z)
    }

    func inDevice(_ world: SIMD3<Double>) -> SIMD3<Double> {
        SIMD3(simd_dot(world, x), simd_dot(world, y), simd_dot(world, z))
    }

    var gravity: SIMD3<Double> { inDevice(SIMD3(0, 0, 1)) }

    /// Earth's field: points to magnetic north and dips downward (65° is typical of the northern US).
    func field(dipDeg: Double = 65, strength: Double = 50) -> SIMD3<Double> {
        let dip = dipDeg * .pi / 180
        return inDevice(SIMD3(cos(dip), 0, sin(dip)) * strength)
    }
}

private func close(_ a: Double?, _ b: Double, within tol: Double = 0.01) -> Bool {
    guard let a else { return false }
    return CompassMath.angleBetween(a, b) < tol
}

struct CompassMathTests {
    private let azimuths = [0.0, 37, 90, 179, 200, 271, 315, 359]

    @Test func flatPhoneFollowsTopEdge() {
        for az in azimuths {
            let pose = Pose(azimuth: az, pitch: 0)
            let h = CompassMath.magneticHeading(of: CompassMath.direction(for: .topEdge),
                                                gravity: pose.gravity, field: pose.field())
            #expect(close(h, az), "azimuth \(az): got \(String(describing: h))")
        }
    }

    @Test func uprightPhoneFollowsBackCamera() {
        for az in azimuths {
            let pose = Pose(azimuth: az, pitch: 90)
            let h = CompassMath.magneticHeading(of: CompassMath.direction(for: .backCamera),
                                                gravity: pose.gravity, field: pose.field())
            #expect(close(h, az), "azimuth \(az): got \(String(describing: h))")
        }
    }

    @Test func tiltedPhoneStillPointsRight() {
        for az in azimuths {
            let tipped = Pose(azimuth: az, pitch: 30)
            #expect(close(CompassMath.magneticHeading(of: CompassMath.direction(for: .topEdge),
                                                      gravity: tipped.gravity, field: tipped.field()), az))
            let raised = Pose(azimuth: az, pitch: 70)
            #expect(close(CompassMath.magneticHeading(of: CompassMath.direction(for: .backCamera),
                                                      gravity: raised.gravity, field: raised.field()), az))
        }
    }

    @Test func fieldDipDoesNotChangeHeading() {
        let pose = Pose(azimuth: 123, pitch: 80)
        for dip in [0.0, 30, 65, 80] {
            #expect(close(CompassMath.magneticHeading(of: CompassMath.direction(for: .backCamera),
                                                      gravity: pose.gravity, field: pose.field(dipDeg: dip)), 123))
        }
    }

    @Test func directionPointingStraightUpOrDownHasNoHeading() {
        let upright = Pose(azimuth: 45, pitch: 90)
        #expect(CompassMath.magneticHeading(of: CompassMath.direction(for: .topEdge),
                                            gravity: upright.gravity, field: upright.field()) == nil)
        let flat = Pose(azimuth: 45, pitch: 0)
        #expect(CompassMath.magneticHeading(of: CompassMath.direction(for: .backCamera),
                                            gravity: flat.gravity, field: flat.field()) == nil)
    }

    @Test func switchesSourceWithGapBetween() {
        func gz(_ tilt: Double) -> Double { -cos(tilt * .pi / 180) }
        #expect(CompassMath.source(gravityZ: gz(20), current: .topEdge) == .topEdge)
        #expect(CompassMath.source(gravityZ: gz(50), current: .topEdge) == .topEdge)
        #expect(CompassMath.source(gravityZ: gz(60), current: .topEdge) == .backCamera)
        #expect(CompassMath.source(gravityZ: gz(50), current: .backCamera) == .backCamera)
        #expect(CompassMath.source(gravityZ: gz(40), current: .backCamera) == .topEdge)
        // Face down counts as flat too.
        #expect(CompassMath.source(gravityZ: 1, current: .backCamera) == .topEdge)
    }

    @Test func declinationWrapsAroundNorth() {
        #expect(abs(CompassMath.declination(trueHeading: 10, magneticHeading: 355) - 15) < 1e-9)
        #expect(abs(CompassMath.declination(trueHeading: 350, magneticHeading: 5) + 15) < 1e-9)
        #expect(abs(CompassMath.declination(trueHeading: 100, magneticHeading: 88) - 12) < 1e-9)
    }

    @Test func poorAccuracyThreshold() {
        #expect(!CompassMath.isPoor(accuracyDeg: nil))
        #expect(!CompassMath.isPoor(accuracyDeg: 10))
        #expect(CompassMath.isPoor(accuracyDeg: 25))
    }
}
