import CoreLocation
import Foundation
import Observation

/// State for an active shooting session: live weather, compass direction,
/// target range, and the resulting firing solution.
@Observable
final class SessionModel {
    var conditions = ShootingConditions()
    var targetRangeYd: Double = 500
    var weather: WeatherSnapshot?
    var weatherError: String?
    var isLoadingWeather = false
    /// True once the user hand-edits conditions; cleared when live weather is applied.
    var conditionsEditedManually = false
    var directionLocked = false
    /// Scope power for BDC holds; nil = the reticle's calibrated power.
    var bdcMagnification: Double?

    let location = LocationService()

    func start() {
        location.start()
    }

    /// Captures the current compass heading as the line of fire.
    func lockShotDirection() {
        guard let heading = location.heading else { return }
        conditions.shotAzimuthDeg = heading
        directionLocked = true
    }

    /// Follows the compass continuously until the direction is locked.
    func trackHeadingIfUnlocked() {
        guard !directionLocked, let heading = location.heading else { return }
        conditions.shotAzimuthDeg = heading
    }

    func refreshWeather() async {
        guard let loc = location.location else {
            weatherError = location.isDenied
                ? "Location access is off. Enable it in Settings or enter conditions manually."
                : "Waiting for a GPS fix…"
            return
        }
        isLoadingWeather = true
        weatherError = nil
        defer { isLoadingWeather = false }

        do {
            let snapshot = try await WeatherService.fetch(
                latitude: loc.coordinate.latitude, longitude: loc.coordinate.longitude
            )
            weather = snapshot
            apply(snapshot, at: loc)
        } catch {
            weatherError = error.localizedDescription
        }
    }

    func apply(_ snapshot: WeatherSnapshot, at loc: CLLocation) {
        conditions.atmosphere = Atmosphere(
            temperatureF: snapshot.temperatureF,
            stationPressureInHg: snapshot.stationPressureInHg,
            humidityPercent: snapshot.humidityPercent
        )
        conditions.windSpeedMph = snapshot.windSpeedMph
        conditions.windFromDeg = snapshot.windFromDeg
        conditions.latitude = loc.coordinate.latitude
        conditionsEditedManually = false
    }

    func updateLatitudeFromGPS() {
        if let lat = location.location?.coordinate.latitude { conditions.latitude = lat }
    }

    func solution(for profile: ShootingProfile, ranges: [Double]) -> BallisticSolution? {
        guard let params = profile.shotParameters(conditions: conditions) else { return nil }
        return BallisticSolver.solve(params, ranges: ranges)
    }
}

/// Bounds for the user's max-range setting. Values outside these (e.g. a
/// half-typed "1") previously made the range slider's bounds invalid and crashed.
enum MaxRange {
    static let presets: [Double] = [300, 500, 600, 800, 1000, 1200, 1500, 2000, 2500]
    static func clamped(_ yards: Double) -> Double {
        yards.isFinite ? min(max(yards, 300), 2500) : 1500
    }
}

enum RangeUnit: String, CaseIterable, Identifiable {
    case yards, meters
    var id: String { rawValue }
    var abbreviation: String { self == .yards ? "yd" : "m" }
    func display(_ yards: Double) -> Double { self == .yards ? yards : yards * 0.9144 }
    func toYards(_ value: Double) -> Double { self == .yards ? value : value / 0.9144 }
}
