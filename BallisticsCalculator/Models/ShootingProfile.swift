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
