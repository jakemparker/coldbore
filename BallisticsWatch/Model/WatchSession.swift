import CoreLocation
import Foundation
import Observation

/// Live shot state on the watch: GPS, compass heading, weather, range.
@Observable
final class WatchSession: NSObject, CLLocationManagerDelegate {
    var conditions = ShootingConditions()
    var targetRangeYd: Double = 300 {
        didSet { UserDefaults.standard.set(targetRangeYd, forKey: "watchTargetRange") }
    }
    var directionLocked = false
    /// True once the Crown has set the bearing by hand (no compass, or locked and adjusted).
    var manualBearingSet = false
    private(set) var heading: Double?
    private(set) var headingIsTrue = true
    private(set) var headingAccuracyDeg: Double?
    /// Compass state captured when the direction was locked.
    private(set) var lockedBearingIsTrue = true
    private(set) var lockedHeadingAccuracyDeg: Double?
    private(set) var location: CLLocation?
    private(set) var weather: WeatherSnapshot?
    private(set) var weatherError: String?
    private(set) var loadingWeather = false
    private(set) var authorization: CLAuthorizationStatus

    let headingAvailable = CLLocationManager.headingAvailable()
    /// Between shots, only report moves of this many meters, to save battery.
    private static let idleDistanceFilterM: CLLocationDistance = 25
    private let manager = CLLocationManager()

    override init() {
        authorization = manager.authorizationStatus
        super.init()
        let saved = UserDefaults.standard.double(forKey: "watchTargetRange")
        if saved > 0 { targetRangeYd = saved }
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyHundredMeters
        manager.distanceFilter = Self.idleDistanceFilterM
        manager.headingFilter = 2
    }

    /// Starts GPS and the compass. Location keeps running (coarse, to save battery) while the
    /// app is open because Core Location only reports a true-north heading while location
    /// updates are on; a one-off fix leaves the compass on magnetic north.
    func start() {
        if authorization == .notDetermined { manager.requestWhenInUseAuthorization() }
        if headingAvailable { manager.startUpdatingHeading() }
        // Authorization callbacks call start() again once location is allowed.
        if authorization == .authorizedWhenInUse || authorization == .authorizedAlways { manager.startUpdatingLocation() }
    }

    /// Stops GPS and the compass while the app isn't on screen.
    func stop() {
        manager.stopUpdatingLocation()
        manager.stopUpdatingHeading()
    }

    /// True when the compass reading is too rough to trust and needs a recalibration.
    var headingAccuracyIsPoor: Bool { CompassMath.isPoor(accuracyDeg: headingAccuracyDeg) }

    func lockDirection() {
        if let heading { conditions.shotAzimuthDeg = heading }
        lockedBearingIsTrue = headingIsTrue
        lockedHeadingAccuracyDeg = headingAccuracyDeg
        manualBearingSet = false
        directionLocked = true
    }

    func unlockDirection() {
        directionLocked = false
        manualBearingSet = false
        if let heading { conditions.shotAzimuthDeg = heading }
    }

    /// Why a shot can't be recorded right now, or nil when it can.
    var recordShotBlocker: String? {
        if authorization == .denied || authorization == .restricted { return "Location is off" }
        if !directionLocked && !manualBearingSet {
            return headingAvailable && heading != nil ? "Lock the bearing on the compass page first"
                                                      : "Set the bearing on the compass page first"
        }
        return nil
    }

    /// Captures the shot for the iPhone's log, or returns why it couldn't.
    func captureShot(profileName: String) async -> Result<ShotDraft, ShotCaptureError> {
        if let blocker = recordShotBlocker { return .failure(ShotCaptureError(message: blocker)) }
        guard let loc = await currentFix() else { return .failure(ShotCaptureError(message: "No GPS fix yet")) }
        let typed = manualBearingSet
        return .success(ShotDraft(
            shooter: GeoPoint(latitude: loc.coordinate.latitude, longitude: loc.coordinate.longitude),
            gpsAccuracyM: max(loc.horizontalAccuracy, 0),
            rangeYd: targetRangeYd,
            lookAngleDeg: conditions.lookAngleDeg,
            bearingDeg: conditions.shotAzimuthDeg.normalizedDegrees,
            bearingIsTrue: typed ? true : lockedBearingIsTrue,
            headingAccuracyDeg: typed ? nil : lockedHeadingAccuracyDeg,
            profileName: profileName
        ))
    }

    /// A recent, reasonably tight fix. The weather fix is coarse and may be old,
    /// so ask for a precise one and wait a few seconds for it.
    private func currentFix() async -> CLLocation? {
        func good(_ loc: CLLocation?, maxAge: TimeInterval, maxError: Double) -> Bool {
            guard let loc, loc.horizontalAccuracy >= 0 else { return false }
            return -loc.timestamp.timeIntervalSinceNow <= maxAge && loc.horizontalAccuracy <= maxError
        }
        if good(location, maxAge: 60, maxError: 30) { return location }
        // Location updates are already running; raising the accuracy makes the next fixes precise.
        // Drop the distance filter too, or standing still would deliver no new fix.
        manager.desiredAccuracy = kCLLocationAccuracyBest
        manager.distanceFilter = kCLDistanceFilterNone
        defer {
            manager.desiredAccuracy = kCLLocationAccuracyHundredMeters
            manager.distanceFilter = Self.idleDistanceFilterM
        }
        for _ in 0..<20 {
            try? await Task.sleep(for: .milliseconds(500))
            if good(location, maxAge: 15, maxError: 30) { break }
        }
        // Settle for whatever came back, as long as it's from this spot and time.
        return good(location, maxAge: 5 * 60, maxError: 200) ? location : nil
    }

    func refreshWeather() async {
        guard let loc = location else {
            weatherError = authorization == .denied ? "Location is off" : "Waiting for GPS…"
            return
        }
        loadingWeather = true
        weatherError = nil
        defer { loadingWeather = false }
        do {
            let w = try await WeatherService.fetch(latitude: loc.coordinate.latitude, longitude: loc.coordinate.longitude)
            weather = w
            conditions.atmosphere = Atmosphere(temperatureF: w.temperatureF, stationPressureInHg: w.stationPressureInHg,
                                               humidityPercent: w.humidityPercent)
            conditions.windSpeedMph = w.windSpeedMph
            conditions.windFromDeg = w.windFromDeg
        } catch {
            weatherError = "Weather unavailable"
        }
    }

    // MARK: CLLocationManagerDelegate

    nonisolated func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        let status = manager.authorizationStatus
        Task { @MainActor in
            authorization = status
            if status == .authorizedWhenInUse || status == .authorizedAlways { start() }
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let latest = locations.last else { return }
        Task { @MainActor in
            let first = location == nil
            location = latest
            conditions.latitude = latest.coordinate.latitude
            if first || weather == nil { await refreshWeather() }
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateHeading newHeading: CLHeading) {
        let value = newHeading.trueHeading >= 0 ? newHeading.trueHeading : newHeading.magneticHeading
        let isTrue = newHeading.trueHeading >= 0
        let accuracy = newHeading.headingAccuracy
        Task { @MainActor in
            guard accuracy >= 0 else { return }
            heading = value
            headingIsTrue = isTrue
            headingAccuracyDeg = accuracy
            if !directionLocked { conditions.shotAzimuthDeg = value }
        }
    }

    /// Lets watchOS show its calibration prompt when the compass needs it.
    nonisolated func locationManagerShouldDisplayHeadingCalibration(_ manager: CLLocationManager) -> Bool { true }

    nonisolated func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        Task { @MainActor in
            if location == nil { weatherError = "No GPS fix" }
        }
    }
}

struct ShotCaptureError: Error {
    let message: String
}
