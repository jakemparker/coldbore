import Foundation
import SwiftData

/// A group of recorded shots, usually one outing. Shots taken within
/// `Hunt.continuation` of the previous one join the same hunt.
@Model
final class Hunt {
    var id: UUID = UUID()
    var name: String = ""
    var startedAt: Date = Date()
    @Relationship(deleteRule: .cascade, inverse: \RecordedShot.hunt)
    var shots: [RecordedShot]? = []

    init(name: String = "", startedAt: Date = .now) {
        self.name = name
        self.startedAt = startedAt
    }

    /// A gap longer than this starts a new hunt.
    static let continuation: TimeInterval = 12 * 60 * 60

    var sortedShots: [RecordedShot] { (shots ?? []).sorted { $0.takenAt < $1.takenAt } }
    var lastShotAt: Date { sortedShots.last?.takenAt ?? startedAt }

    var displayName: String {
        name.isEmpty ? startedAt.formatted(.dateTime.weekday(.wide).month(.abbreviated).day()) : name
    }
}

enum ShotOutcome: String, CaseIterable, Identifiable, Codable {
    case unsure, hit, miss, recovered
    var id: String { rawValue }

    var label: String {
        switch self {
        case .unsure: "Not sure"
        case .hit: "Hit"
        case .miss: "Miss"
        case .recovered: "Recovered"
        }
    }

    var systemImage: String {
        switch self {
        case .unsure: "questionmark.circle"
        case .hit: "scope"
        case .miss: "xmark.circle"
        case .recovered: "checkmark.seal"
        }
    }
}

/// One shot: where the shooter stood, which way and how far, and the pin
/// computed from that. Coordinates are stored rather than recomputed so a
/// later formula change never moves a pin someone is walking to.
@Model
final class RecordedShot {
    var id: UUID = UUID()
    var takenAt: Date = Date()
    var hunt: Hunt?

    var shooterLatitude: Double = 0
    var shooterLongitude: Double = 0
    /// GPS horizontal accuracy in meters at the moment of recording.
    var gpsAccuracyM: Double = 0

    var rangeYd: Double = 0
    var lookAngleDeg: Double = 0
    var bearingDeg: Double = 0
    /// False when only a magnetic heading was available, so the pin may be off by the local declination.
    var bearingIsTrue: Bool = true
    /// Compass accuracy in degrees; nil when the bearing was typed in.
    var headingAccuracyDeg: Double?

    var targetLatitude: Double = 0
    var targetLongitude: Double = 0
    var searchRadiusM: Double = 5

    var profileName: String = ""
    var outcomeRaw: String = ShotOutcome.unsure.rawValue
    var notes: String = ""

    init() {}

    var outcome: ShotOutcome {
        get { ShotOutcome(rawValue: outcomeRaw) ?? .unsure }
        set { outcomeRaw = newValue.rawValue }
    }

    var shooter: GeoPoint { GeoPoint(latitude: shooterLatitude, longitude: shooterLongitude) }
    var target: GeoPoint { GeoPoint(latitude: targetLatitude, longitude: targetLongitude) }
    var groundDistanceYd: Double { Geodesy.horizontalDistance(lineOfSight: rangeYd, lookAngleDeg: lookAngleDeg) }
}

/// Everything needed to place a pin, captured at the moment the shooter taps Record.
struct ShotDraft {
    var shooter: GeoPoint
    var gpsAccuracyM: Double
    var rangeYd: Double
    var lookAngleDeg: Double
    var bearingDeg: Double
    var bearingIsTrue: Bool
    var headingAccuracyDeg: Double?
    var profileName: String

    /// Typed-in bearings are assumed good to about 3°.
    static let manualBearingAccuracyDeg = 3.0

    var groundDistanceM: Double {
        Geodesy.horizontalDistance(lineOfSight: rangeYd, lookAngleDeg: lookAngleDeg) * Geodesy.metersPerYard
    }

    var target: GeoPoint { Geodesy.destination(from: shooter, bearingDeg: bearingDeg, distanceM: groundDistanceM) }

    var searchRadiusM: Double {
        Geodesy.searchRadius(distanceM: groundDistanceM,
                             headingAccuracyDeg: headingAccuracyDeg ?? Self.manualBearingAccuracyDeg,
                             gpsAccuracyM: gpsAccuracyM)
    }

    func makeShot(outcome: ShotOutcome, notes: String, at date: Date = .now) -> RecordedShot {
        let shot = RecordedShot()
        shot.takenAt = date
        shot.shooterLatitude = shooter.latitude
        shot.shooterLongitude = shooter.longitude
        shot.gpsAccuracyM = gpsAccuracyM
        shot.rangeYd = rangeYd
        shot.lookAngleDeg = lookAngleDeg
        shot.bearingDeg = bearingDeg.normalizedDegrees
        shot.bearingIsTrue = bearingIsTrue
        shot.headingAccuracyDeg = headingAccuracyDeg
        let t = target
        shot.targetLatitude = t.latitude
        shot.targetLongitude = t.longitude
        shot.searchRadiusM = searchRadiusM
        shot.profileName = profileName
        shot.outcome = outcome
        shot.notes = notes
        return shot
    }
}

enum ShotLog {
    /// The hunt a new shot belongs to: the latest one if it's recent, else a new hunt.
    static func huntForNewShot(in context: ModelContext, at date: Date = .now) -> Hunt {
        var descriptor = FetchDescriptor<Hunt>(sortBy: [SortDescriptor(\.startedAt, order: .reverse)])
        descriptor.fetchLimit = 1
        if let latest = try? context.fetch(descriptor).first,
           date.timeIntervalSince(latest.lastShotAt) < Hunt.continuation {
            return latest
        }
        let hunt = Hunt(startedAt: date)
        context.insert(hunt)
        return hunt
    }

    @discardableResult
    static func record(_ draft: ShotDraft, outcome: ShotOutcome, notes: String,
                       in context: ModelContext, at date: Date = .now) -> RecordedShot {
        let hunt = huntForNewShot(in: context, at: date)
        let shot = draft.makeShot(outcome: outcome, notes: notes, at: date)
        context.insert(shot)
        shot.hunt = hunt
        return shot
    }
}
