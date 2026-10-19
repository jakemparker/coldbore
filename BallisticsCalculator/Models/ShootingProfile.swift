import Foundation
import SwiftData

/// A saved rifle + scope + cartridge combination with its zero.
@Model
final class ShootingProfile {
    var id: UUID = UUID()
    var name: String = ""
    var rifle: Rifle?
    var scope: Scope?
    var cartridge: Cartridge?

    var zeroRangeYd: Double = 100
    var zeroTempF: Double = 59
    var zeroPressureInHg: Double = 29.92
    var zeroHumidityPercent: Double = 0
    /// Chronographed velocity from *this* rifle; overrides the cartridge's box value.
    var measuredMuzzleVelocityFps: Double? = nil
    var notes: String = ""
    var createdAt: Date = Date()
    var lastUsedAt: Date? = nil

    init(name: String = "", rifle: Rifle? = nil, scope: Scope? = nil, cartridge: Cartridge? = nil,
         zeroRangeYd: Double = 100) {
        self.name = name
        self.rifle = rifle
        self.scope = scope
        self.cartridge = cartridge
        self.zeroRangeYd = zeroRangeYd
    }

    var isComplete: Bool { rifle != nil && scope != nil && cartridge != nil }

    var displayName: String {
        if !name.isEmpty { return name }
        return [rifle?.displayName, cartridge?.caliber].compactMap { $0 }.filter { !$0.isEmpty }.joined(separator: " · ")
    }

    var zeroAtmosphere: Atmosphere {
        Atmosphere(temperatureF: zeroTempF, stationPressureInHg: zeroPressureInHg, humidityPercent: zeroHumidityPercent)
    }

    /// Muzzle velocity corrected for powder temperature sensitivity.
    func muzzleVelocity(atTemperatureF temp: Double) -> Double {
        guard let cartridge else { return 0 }
        let base = measuredMuzzleVelocityFps ?? cartridge.muzzleVelocityFps
        return base + cartridge.mvTempSensitivity * (temp - cartridge.mvReferenceTempF)
    }

    /// Builds solver input from this profile plus live session conditions.
    func shotParameters(conditions: ShootingConditions) -> ShotParameters? {
        guard let rifle, let scope, let cartridge else { return nil }
        return ShotParameters(
            muzzleVelocityFps: muzzleVelocity(atTemperatureF: conditions.atmosphere.temperatureF),
            ballisticCoefficient: cartridge.ballisticCoefficient,
            dragModel: cartridge.dragModel,
            bulletWeightGr: cartridge.bulletWeightGr,
            bulletDiameterIn: cartridge.bulletDiameterIn,
            bulletLengthIn: cartridge.bulletLengthIn,
            twistRateIn: rifle.twistRateIn,
            twistRightHand: rifle.twistRightHand,
            sightHeightIn: scope.sightHeightIn,
            zeroRangeYd: max(zeroRangeYd, 10),
            zeroAtmosphere: zeroAtmosphere,
            atmosphere: conditions.atmosphere,
            windSpeedMph: conditions.windSpeedMph,
            windFromRelativeDeg: conditions.windFromRelativeDeg,
            lookAngleDeg: conditions.lookAngleDeg,
            latitudeDeg: conditions.applyCoriolis ? conditions.latitude : nil,
            azimuthDeg: conditions.applyCoriolis ? conditions.shotAzimuthDeg : nil
        )
    }
}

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
