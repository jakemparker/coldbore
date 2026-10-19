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
    private(set) var heading: Double?
    private(set) var location: CLLocation?
    private(set) var weather: WeatherSnapshot?
    private(set) var weatherError: String?
    private(set) var loadingWeather = false
    private(set) var authorization: CLAuthorizationStatus

    let headingAvailable = CLLocationManager.headingAvailable()
    private let manager = CLLocationManager()

    override init() {
        authorization = manager.authorizationStatus
        super.init()
        let saved = UserDefaults.standard.double(forKey: "watchTargetRange")
        if saved > 0 { targetRangeYd = saved }
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyHundredMeters
        manager.headingFilter = 2
    }

    func start() {
        if authorization == .notDetermined { manager.requestWhenInUseAuthorization() }
        manager.requestLocation()
        if headingAvailable { manager.startUpdatingHeading() }
    }

    func stopHeading() { manager.stopUpdatingHeading() }

    func lockDirection() {
        if let heading { conditions.shotAzimuthDeg = heading }
        directionLocked = true
    }

    func unlockDirection() {
        directionLocked = false
        if let heading { conditions.shotAzimuthDeg = heading }
    }

    func refreshWeather() async {
        guard let loc = location else {
            weatherError = authorization == .denied ? "Location is off" : "Waiting for GPS…"
            manager.requestLocation()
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
        let valid = newHeading.headingAccuracy >= 0
        Task { @MainActor in
            guard valid else { return }
            heading = value
            if !directionLocked { conditions.shotAzimuthDeg = value }
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        Task { @MainActor in
            if location == nil { weatherError = "No GPS fix" }
        }
    }
}
