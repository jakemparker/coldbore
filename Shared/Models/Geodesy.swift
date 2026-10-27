import Foundation

/// A latitude/longitude pair in degrees (WGS84).
nonisolated struct GeoPoint: Codable, Equatable, Sendable {
    var latitude: Double
    var longitude: Double
}

/// Great-circle math on a spherical Earth. At hunting distances (under a few
/// miles) the error versus an ellipsoid is a few centimeters, far below GPS noise.
nonisolated enum Geodesy {
    static let earthRadiusM = 6_371_008.8
    static let metersPerYard = 0.9144

    /// The point `distanceM` meters from `start` along the true bearing `bearingDeg`.
    static func destination(from start: GeoPoint, bearingDeg: Double, distanceM: Double) -> GeoPoint {
        let φ1 = start.latitude * .pi / 180
        let λ1 = start.longitude * .pi / 180
        let θ = bearingDeg * .pi / 180
        let δ = distanceM / earthRadiusM

        let φ2 = asin(sin(φ1) * cos(δ) + cos(φ1) * sin(δ) * cos(θ))
        let λ2 = λ1 + atan2(sin(θ) * sin(δ) * cos(φ1), cos(δ) - sin(φ1) * sin(φ2))
        let lon = (λ2 * 180 / .pi + 540).truncatingRemainder(dividingBy: 360) - 180
        return GeoPoint(latitude: φ2 * 180 / .pi, longitude: lon)
    }

    /// Distance in meters between two points (haversine).
    static func distance(from a: GeoPoint, to b: GeoPoint) -> Double {
        let φ1 = a.latitude * .pi / 180, φ2 = b.latitude * .pi / 180
        let Δφ = φ2 - φ1
        let Δλ = (b.longitude - a.longitude) * .pi / 180
        let h = sin(Δφ / 2) * sin(Δφ / 2) + cos(φ1) * cos(φ2) * sin(Δλ / 2) * sin(Δλ / 2)
        return 2 * earthRadiusM * atan2(sqrt(h), sqrt(1 - h))
    }

    /// Initial true bearing in degrees (0–360) from `a` toward `b`.
    static func bearing(from a: GeoPoint, to b: GeoPoint) -> Double {
        let φ1 = a.latitude * .pi / 180, φ2 = b.latitude * .pi / 180
        let Δλ = (b.longitude - a.longitude) * .pi / 180
        let y = sin(Δλ) * cos(φ2)
        let x = cos(φ1) * sin(φ2) - sin(φ1) * cos(φ2) * cos(Δλ)
        return (atan2(y, x) * 180 / .pi).normalizedDegrees
    }

    /// Ground distance for a shot: a rangefinder reads line of sight, and an
    /// uphill or downhill animal stands closer on the map than that.
    static func horizontalDistance(lineOfSight: Double, lookAngleDeg: Double) -> Double {
        lineOfSight * cos(lookAngleDeg * .pi / 180)
    }

    /// Radius (m) to search around a pin: GPS error combined with the sideways
    /// error a compass inaccuracy produces at that distance. Never below 5 m.
    static func searchRadius(distanceM: Double, headingAccuracyDeg: Double, gpsAccuracyM: Double) -> Double {
        let lateral = distanceM * sin(min(max(headingAccuracyDeg, 0), 45) * .pi / 180)
        let gps = max(gpsAccuracyM, 0)
        return max(5, (lateral * lateral + gps * gps).squareRoot())
    }
}
