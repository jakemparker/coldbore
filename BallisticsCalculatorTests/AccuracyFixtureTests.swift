import Foundation
import Testing
@testable import BallisticsCalculator

/// Checks the Swift solver against `fixtures/solver-accuracy.json`: expected values from named,
/// published sources, each cited in the file. The web suite (`web/src/ballistics/accuracy.test.ts`)
/// reads the same file. Spin drift and aerodynamic jump are off (bullet length 0) because the
/// sources don't model them the same way.
struct AccuracyFixtureTests {
    struct Params: Codable {
        var drag: String
        var bc, wt, dia, mv, sh, zero: Double
        var temp, press, rhum, zeroTemp, zeroPress: Double
        var wind, windRel, look: Double
    }

    struct Tolerance: Codable {
        var dropIn, velocityFps: Double
        var windIn, timeOfFlightS: Double?
        var why: String
    }

    struct Point: Codable {
        var r, drop, v: Double
        var wind, tof: Double?
    }

    struct Case: Codable {
        var name, source: String
        var params: Params
        var tolerance: Tolerance
        var points: [Point]
    }

    struct File: Codable { var cases: [Case] }

    static let fixtureURL = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent().deletingLastPathComponent()
        .appendingPathComponent("fixtures/solver-accuracy.json")

    @Test func everyCaseCitesASource() throws {
        let cases = try JSONDecoder().decode(File.self, from: Data(contentsOf: Self.fixtureURL)).cases
        #expect(!cases.isEmpty)
        for c in cases {
            #expect(c.source.count > 20, "\(c.name) needs a source")
            #expect(!c.tolerance.why.isEmpty, "\(c.name) needs a reason for its tolerance")
        }
    }

    @Test func swiftSolverMatchesPublishedReferences() throws {
        for c in try JSONDecoder().decode(File.self, from: Data(contentsOf: Self.fixtureURL)).cases {
            let q = c.params
            var p = ShotParameters(
                muzzleVelocityFps: q.mv, ballisticCoefficient: q.bc, dragModel: q.drag == "G1" ? .g1 : .g7,
                bulletWeightGr: q.wt, bulletDiameterIn: q.dia, bulletLengthIn: 0,
                twistRateIn: 0, twistRightHand: true, sightHeightIn: q.sh, zeroRangeYd: q.zero)
            p.zeroAtmosphere = Atmosphere(temperatureF: q.zeroTemp, stationPressureInHg: q.zeroPress, humidityPercent: 0)
            p.atmosphere = Atmosphere(temperatureF: q.temp, stationPressureInHg: q.press, humidityPercent: q.rhum)
            p.windSpeedMph = q.wind
            p.windFromRelativeDeg = q.windRel
            p.lookAngleDeg = q.look

            let t = c.tolerance
            let s = BallisticSolver.solve(p, ranges: c.points.map(\.r))
            #expect(s.points.count == c.points.count, "\(c.name)")
            for (pt, ref) in zip(s.points, c.points) {
                let at = "\(c.name) @ \(Int(ref.r)) yd"
                #expect(abs(pt.dropIn - ref.drop) <= t.dropIn, "\(at): drop \(pt.dropIn) vs \(ref.drop)")
                #expect(abs(pt.velocityFps - ref.v) <= t.velocityFps, "\(at): velocity \(pt.velocityFps) vs \(ref.v)")
                if let w = ref.wind, let tol = t.windIn {
                    #expect(abs(pt.windageIn - w) <= tol, "\(at): wind \(pt.windageIn) vs \(w)")
                }
                if let tof = ref.tof, let tol = t.timeOfFlightS {
                    #expect(abs(pt.timeOfFlight - tof) <= tol, "\(at): time of flight")
                }
            }
        }
    }
}
