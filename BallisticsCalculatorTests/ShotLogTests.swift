import Foundation
import SwiftData
import Testing
@testable import BallisticsCalculator

@MainActor
struct ShotLogTests {
    private func context() throws -> ModelContext {
        let schema = Schema([Hunt.self, RecordedShot.self])
        let container = try ModelContainer(for: schema, configurations: ModelConfiguration(isStoredInMemoryOnly: true))
        return ModelContext(container)
    }

    private func draft(range: Double = 400, bearing: Double = 342, look: Double = 0) -> ShotDraft {
        ShotDraft(shooter: GeoPoint(latitude: 33.75, longitude: -84.39), gpsAccuracyM: 5,
                  rangeYd: range, lookAngleDeg: look, bearingDeg: bearing, bearingIsTrue: true,
                  headingAccuracyDeg: 3, profileName: "6.5 CM Vanguard")
    }

    @Test func pinLandsAtRangeAndBearing() {
        let d = draft()
        let distance = Geodesy.distance(from: d.shooter, to: d.target)
        #expect(abs(distance - 400 * Geodesy.metersPerYard) < 0.01)
        #expect(abs(Geodesy.bearing(from: d.shooter, to: d.target) - 342) < 0.01)
    }

    @Test func steepShotUsesGroundDistance() {
        let d = draft(look: -25)
        let distance = Geodesy.distance(from: d.shooter, to: d.target)
        #expect(abs(distance - 400 * cos(25 * Double.pi / 180) * Geodesy.metersPerYard) < 0.01)
    }

    @Test func shotsWithinTwelveHoursShareAHunt() throws {
        let ctx = try context()
        let start = Date(timeIntervalSince1970: 1_800_000_000)
        let a = ShotLog.record(draft(), outcome: .hit, notes: "", in: ctx, at: start)
        let b = ShotLog.record(draft(range: 250), outcome: .miss, notes: "", in: ctx, at: start.addingTimeInterval(3 * 3600))
        #expect(a.hunt?.id == b.hunt?.id)
        #expect(a.hunt?.sortedShots.count == 2)

        let c = ShotLog.record(draft(), outcome: .unsure, notes: "", in: ctx, at: start.addingTimeInterval(16 * 3600))
        #expect(c.hunt?.id != a.hunt?.id)
        #expect(try ctx.fetchCount(FetchDescriptor<Hunt>()) == 2)
    }

    @Test func deletingAHuntDeletesItsShots() throws {
        let ctx = try context()
        let shot = ShotLog.record(draft(), outcome: .hit, notes: "", in: ctx)
        try ctx.save()
        ctx.delete(try #require(shot.hunt))
        try ctx.save()
        #expect(try ctx.fetchCount(FetchDescriptor<RecordedShot>()) == 0)
    }
}
