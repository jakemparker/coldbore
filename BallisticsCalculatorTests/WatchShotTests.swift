import Foundation
import SwiftData
import Testing
@testable import BallisticsCalculator

@MainActor
struct WatchShotTests {
    private func context() throws -> ModelContext {
        let schema = Schema([Hunt.self, RecordedShot.self])
        let container = try ModelContainer(for: schema, configurations: ModelConfiguration(isStoredInMemoryOnly: true))
        return ModelContext(container)
    }

    private func watchShot(headingAccuracy: Double? = 4, at date: Date = Date(timeIntervalSince1970: 1_800_000_000)) -> WatchShot {
        WatchShot(takenAt: date, draft: ShotDraft(
            shooter: GeoPoint(latitude: 44.91, longitude: -110.42), gpsAccuracyM: 6,
            rangeYd: 400, lookAngleDeg: -12, bearingDeg: 342, bearingIsTrue: false,
            headingAccuracyDeg: headingAccuracy, profileName: "6.5 PRC Mountain"))
    }

    @Test func roundTripsThroughUserInfo() throws {
        let shot = watchShot()
        let info = try shot.userInfo()
        #expect(info[WatchShot.userInfoKey] is Data)
        #expect(WatchShot.decode(info) == shot)
    }

    @Test func roundTripsAManualBearing() throws {
        let shot = watchShot(headingAccuracy: nil)
        let decoded = try #require(WatchShot.decode(try shot.userInfo()))
        #expect(decoded.draft.headingAccuracyDeg == nil)
        #expect(decoded.draft.searchRadiusM == shot.draft.searchRadiusM)
    }

    @Test func ignoresUnrelatedUserInfo() {
        #expect(WatchShot.decode([:]) == nil)
        #expect(WatchShot.decode([WatchShot.userInfoKey: Data("nope".utf8)]) == nil)
        #expect(WatchShot.decode([WatchShot.userInfoKey: "not data"]) == nil)
    }

    @Test func phoneSavesAWatchShotToTheLog() throws {
        let ctx = try context()
        let sent = watchShot()
        let received = try #require(WatchShot.decode(try sent.userInfo()))

        let saved = try #require(PhoneSync.save(received, in: ctx))
        #expect(saved.id == sent.id)
        #expect(saved.takenAt == sent.takenAt)
        #expect(saved.rangeYd == 400)
        #expect(saved.bearingDeg == 342)
        #expect(saved.lookAngleDeg == -12)
        #expect(saved.bearingIsTrue == false)
        #expect(saved.headingAccuracyDeg == 4)
        #expect(saved.profileName == "6.5 PRC Mountain")
        #expect(saved.outcome == .unsure)
        #expect(saved.target == sent.draft.target)
        #expect(saved.hunt != nil)
        #expect(try ctx.fetchCount(FetchDescriptor<RecordedShot>()) == 1)
    }

    @Test func phoneIgnoresARepeatedTransfer() throws {
        let ctx = try context()
        let shot = watchShot()
        #expect(PhoneSync.save(shot, in: ctx) != nil)
        #expect(PhoneSync.save(shot, in: ctx) == nil)
        #expect(try ctx.fetchCount(FetchDescriptor<RecordedShot>()) == 1)
    }

    @Test func watchShotsJoinTheCurrentHunt() throws {
        let ctx = try context()
        let start = Date(timeIntervalSince1970: 1_800_000_000)
        let phoneShot = ShotLog.record(watchShot().draft, outcome: .hit, notes: "", in: ctx, at: start)
        let fromWatch = try #require(PhoneSync.save(watchShot(at: start.addingTimeInterval(1800)), in: ctx))
        #expect(fromWatch.hunt?.id == phoneShot.hunt?.id)
    }
}
