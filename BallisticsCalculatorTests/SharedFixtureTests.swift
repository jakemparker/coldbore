import Foundation
import Testing
@testable import BallisticsCalculator

/// Checks the Swift solver against `fixtures/solver-reference.json`, the same file the web
/// tests (`web/src/ballistics/solver.test.ts`) read. A solver change in one language without
/// the matching change in the other fails one of the two suites.
///
/// The fixture is our own solver's output (a regression baseline), not a published reference.
/// When an output change is intended, regenerate it (see `fixtures/README.md`) and say in the PR
/// how much the numbers moved.
struct SharedFixtureTests {
    // MARK: Fixture format (keys match the web test)

    struct Params: Codable {
        var mv, bc, wt, dia, len, twist, sh, zero: Double
        var drag: String
        var rh: Bool
        var temp, press, rhum: Double
        var wind, windRel, look: Double
        var lat, az: Double?
    }

    struct Point: Codable {
        var r, drop, wind, v, tof: Double
    }

    struct Case: Codable {
        var name: String
        var params: Params
        var ranges: [Double]
        var points: [Point]
        var sg: Double?
    }

    /// The simulator runs on the Mac, so the test can read the repo file directly; no copy in the bundle.
    static let fixtureURL = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent().deletingLastPathComponent()
        .appendingPathComponent("fixtures/solver-reference.json")

    static func loadCases() throws -> [Case] {
        try JSONDecoder().decode([Case].self, from: Data(contentsOf: fixtureURL))
    }

    static func shot(_ q: Params) -> ShotParameters {
        var p = ShotParameters(
            muzzleVelocityFps: q.mv, ballisticCoefficient: q.bc,
            dragModel: q.drag == "G1" ? .g1 : .g7,
            bulletWeightGr: q.wt, bulletDiameterIn: q.dia, bulletLengthIn: q.len,
            twistRateIn: q.twist, twistRightHand: q.rh, sightHeightIn: q.sh, zeroRangeYd: q.zero)
        p.atmosphere = Atmosphere(temperatureF: q.temp, stationPressureInHg: q.press, humidityPercent: q.rhum)
        p.windSpeedMph = q.wind
        p.windFromRelativeDeg = q.windRel
        p.lookAngleDeg = q.look
        p.latitudeDeg = q.lat
        p.azimuthDeg = q.az
        return p
    }

    // MARK: Tests

    @Test func fixtureIsReadableAndNotEmpty() throws {
        let cases = try Self.loadCases()
        #expect(!cases.isEmpty)
        for c in cases {
            #expect(c.params.drag == "G1" || c.params.drag == "G7", "unknown drag model in \(c.name)")
            #expect(c.points.count == c.ranges.count, "\(c.name): points don't match ranges; regenerate the fixture")
        }
    }

    /// Same quantities as the web test. Tolerances are tighter than the web's because this is the
    /// solver that produced the fixture; they only allow for floating-point differences between Macs.
    @Test func swiftSolverMatchesSharedFixture() throws {
        for c in try Self.loadCases() {
            let s = BallisticSolver.solve(Self.shot(c.params), ranges: c.ranges)
            #expect(s.points.count == c.points.count, "\(c.name)")
            if let sg = c.sg {
                #expect(abs((s.stabilityFactor ?? .nan) - sg) < 1e-6, "\(c.name): stability")
            }
            for (pt, ref) in zip(s.points, c.points) {
                let at = "\(c.name) @ \(Int(ref.r)) yd"
                #expect(abs(pt.rangeYd - ref.r) < 1e-9, "\(at): range")
                #expect(abs(pt.dropIn - ref.drop) < 1e-4, "\(at): drop \(pt.dropIn) vs \(ref.drop)")
                #expect(abs(pt.windageIn - ref.wind) < 1e-4, "\(at): wind \(pt.windageIn) vs \(ref.wind)")
                #expect(abs(pt.velocityFps - ref.v) < 1e-3, "\(at): velocity \(pt.velocityFps) vs \(ref.v)")
                #expect(abs(pt.timeOfFlight - ref.tof) < 1e-6, "\(at): time of flight")
            }
        }
    }

    /// Rewrites the fixture's points from the current Swift solver. Skipped unless asked for:
    /// `TEST_RUNNER_REGENERATE_REFERENCE=1 xcodebuild test … -only-testing:BallisticsCalculatorTests/SharedFixtureTests`
    /// To add a case, append an entry with `params`, `ranges` and empty `points`, then regenerate.
    @Test(.enabled(if: ProcessInfo.processInfo.environment["REGENERATE_REFERENCE"] == "1"))
    func regenerateFixture() throws {
        var cases = try Self.loadCases()
        for i in cases.indices {
            let s = BallisticSolver.solve(Self.shot(cases[i].params), ranges: cases[i].ranges)
            cases[i].points = s.points.map {
                Point(r: $0.rangeYd, drop: $0.dropIn, wind: $0.windageIn, v: $0.velocityFps, tof: $0.timeOfFlight)
            }
            cases[i].sg = s.stabilityFactor
        }
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        var data = try encoder.encode(cases)
        data.append(0x0A)
        try data.write(to: Self.fixtureURL)
    }
}
