import CoreLocation
import CoreMotion
import Observation
import simd

/// GPS position (for weather + Coriolis) and compass heading (for shot direction).
///
/// Held flat, the heading is where the top edge points (Core Location's own heading).
/// Held upright, it's where the back camera points, worked out from Core Motion's gravity
/// and calibrated magnetic field, the way Apple's Compass app switches when you raise the phone.
@Observable
final class LocationService: NSObject, CLLocationManagerDelegate {
    private(set) var location: CLLocation?
    /// True heading in degrees, falling back to magnetic if true north is unavailable.
    private(set) var heading: Double?
    private(set) var headingAccuracy: Double?
    private(set) var isTrueNorth = false
    /// What the heading follows right now: the top edge (flat) or the back camera (upright).
    private(set) var headingSource: HeadingSource = .topEdge
    /// True when `heading` currently comes from the back camera (upright and Core Motion has a
    /// calibrated reading); false when it's Core Location's top-edge heading.
    private(set) var usingCameraHeading = false
    private(set) var authorization: CLAuthorizationStatus

    let headingAvailable = CLLocationManager.headingAvailable()

    var headingAccuracyIsPoor: Bool { CompassMath.isPoor(accuracyDeg: headingAccuracy) }

    private let manager = CLLocationManager()
    private let motion = CMMotionManager()
    /// Latest Core Location heading, kept so the flat case and declination can use it.
    private var coreHeading: (value: Double, isTrue: Bool)?
    /// True − magnetic at this spot, learned from Core Location once it knows true north.
    private var declinationDeg: Double?
    /// Latest heading worked out from Core Motion while the phone is upright.
    private var cameraMagneticHeading: Double?

    override init() {
        authorization = manager.authorizationStatus
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyNearestTenMeters
        manager.headingFilter = 1
        manager.headingOrientation = .portrait
    }

    var isDenied: Bool { authorization == .denied || authorization == .restricted }

    func start() {
        if authorization == .notDetermined {
            manager.requestWhenInUseAuthorization()
        }
        manager.startUpdatingLocation()
        if headingAvailable {
            manager.startUpdatingHeading()
            startMotion()
        }
    }

    func stop() {
        manager.stopUpdatingLocation()
        manager.stopUpdatingHeading()
        motion.stopDeviceMotionUpdates()
    }

    // MARK: Upright (back camera) heading

    private func startMotion() {
        guard motion.isDeviceMotionAvailable, !motion.isDeviceMotionActive,
              CMMotionManager.availableAttitudeReferenceFrames().contains(.xMagneticNorthZVertical) else { return }
        motion.deviceMotionUpdateInterval = 0.1
        // A magnetometer-based frame is what makes Core Motion report a calibrated field.
        motion.startDeviceMotionUpdates(using: .xMagneticNorthZVertical, to: .main) { [weak self] data, _ in
            guard let data else { return }
            let g = SIMD3(data.gravity.x, data.gravity.y, data.gravity.z)
            let f = data.magneticField
            let field = SIMD3(f.field.x, f.field.y, f.field.z)
            let calibrated = f.accuracy != .uncalibrated
            MainActor.assumeIsolated { self?.motionUpdated(gravity: g, field: field, fieldCalibrated: calibrated) }
        }
    }

    private func motionUpdated(gravity: SIMD3<Double>, field: SIMD3<Double>, fieldCalibrated: Bool) {
        headingSource = CompassMath.source(gravityZ: gravity.z, current: headingSource)
        cameraMagneticHeading = headingSource == .backCamera && fieldCalibrated
            ? CompassMath.magneticHeading(of: CompassMath.direction(for: .backCamera), gravity: gravity, field: field)
            : nil
        publishHeading()
    }

    /// Picks the heading to show: back camera when upright and Core Motion has one,
    /// otherwise Core Location's top-edge heading.
    private func publishHeading() {
        let next: (value: Double, isTrue: Bool)?
        if let mag = cameraMagneticHeading {
            next = declinationDeg.map { ((mag + $0).normalizedDegrees, true) } ?? (mag, false)
        } else {
            next = coreHeading
        }
        guard let next else { return }
        usingCameraHeading = cameraMagneticHeading != nil
        // Same 1° filter Core Location applies, so the number doesn't flicker; but a switch
        // between true and magnetic always goes through, since the session copies both together.
        if let heading, next.isTrue == isTrueNorth, CompassMath.angleBetween(heading, next.value) < 1 { return }
        isTrueNorth = next.isTrue
        heading = next.value
    }

    // MARK: CLLocationManagerDelegate

    nonisolated func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        let status = manager.authorizationStatus
        MainActor.assumeIsolated {
            authorization = status
            if status == .authorizedWhenInUse || status == .authorizedAlways { start() }
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let latest = locations.last else { return }
        MainActor.assumeIsolated { location = latest }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateHeading newHeading: CLHeading) {
        let trueHeading = newHeading.trueHeading
        let magnetic = newHeading.magneticHeading
        let accuracy = newHeading.headingAccuracy
        MainActor.assumeIsolated {
            guard accuracy >= 0 else { return }
            headingAccuracy = accuracy
            if trueHeading >= 0 {
                declinationDeg = CompassMath.declination(trueHeading: trueHeading, magneticHeading: magnetic)
            }
            // Upright, the back-camera heading takes over when Core Motion has one; this
            // top-edge heading is the fallback (the app's behavior before it followed the camera).
            coreHeading = (trueHeading >= 0 ? trueHeading : magnetic, trueHeading >= 0)
            publishHeading()
        }
    }

    /// Lets iOS show its figure-8 calibration prompt when the compass needs it.
    nonisolated func locationManagerShouldDisplayHeadingCalibration(_ manager: CLLocationManager) -> Bool { true }

    nonisolated func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {}
}
