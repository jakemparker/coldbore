import Foundation

/// Everything needed to place a pin, captured at the moment the shooter taps Record.
/// Shared so the watch can capture a shot and hand it to the iPhone's shot log.
nonisolated struct ShotDraft: Codable, Equatable, Sendable {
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
}

/// A shot recorded on the watch, sent to the iPhone with `transferUserInfo`.
/// The id lets the phone ignore a transfer it has already saved.
nonisolated struct WatchShot: Codable, Equatable, Sendable {
    var id = UUID()
    var takenAt: Date
    var draft: ShotDraft

    static let userInfoKey = "recordedShot"

    func userInfo() throws -> [String: Any] {
        [Self.userInfoKey: try JSONEncoder().encode(self)]
    }

    static func decode(_ userInfo: [String: Any]) -> WatchShot? {
        guard let data = userInfo[userInfoKey] as? Data else { return nil }
        return try? JSONDecoder().decode(WatchShot.self, from: data)
    }
}
