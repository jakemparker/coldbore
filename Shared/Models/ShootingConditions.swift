import Foundation

/// The environment for the current shot, combining weather and compass data.
nonisolated struct ShootingConditions: Equatable {
    var atmosphere: Atmosphere = .standard
    var windSpeedMph: Double = 0
    var windFromDeg: Double = 0          // true bearing the wind blows from
    var shotAzimuthDeg: Double = 0       // true bearing of the line of fire
    var lookAngleDeg: Double = 0
    var latitude: Double? = nil
    var applyCoriolis: Bool = true

    var windFromRelativeDeg: Double {
        (windFromDeg - shotAzimuthDeg).normalizedDegrees
    }
}

nonisolated extension Double {
    var normalizedDegrees: Double {
        let r = truncatingRemainder(dividingBy: 360)
        return r < 0 ? r + 360 : r
    }

    /// 12 o'clock = straight downrange; 3 o'clock = from the right.
    var clockPosition: String {
        let hours = (normalizedDegrees / 30)
        var whole = Int(hours.rounded(.down))
        let half = hours - Double(whole) >= 0.25 && hours - Double(whole) < 0.75
        if hours - Double(whole) >= 0.75 { whole += 1 }
        let h = whole % 12 == 0 ? 12 : whole % 12
        return half ? "\(h):30" : "\(h):00"
    }

    var compassPoint: String {
        let points = ["N", "NNE", "NE", "ENE", "E", "ESE", "SE", "SSE", "S", "SSW", "SW", "WSW", "W", "WNW", "NW", "NNW"]
        return points[Int((normalizedDegrees / 22.5).rounded()) % 16]
    }
}
