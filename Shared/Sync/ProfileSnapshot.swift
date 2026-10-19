import Foundation

/// Everything the watch needs to solve a profile, flattened from the iPhone's
/// SwiftData rifle/scope/cartridge models so it can travel over WatchConnectivity.
nonisolated struct ProfileSnapshot: Codable, Identifiable, Hashable, Sendable {
    var id: UUID
    var name: String
    var rifleName: String
    var scopeName: String
    var cartridgeName: String

    // Cartridge
    var muzzleVelocityFps: Double        // measured MV if set, else box velocity
    var mvReferenceTempF: Double
    var mvTempSensitivity: Double
    var ballisticCoefficient: Double
    var dragModelRaw: String
    var bulletWeightGr: Double
    var bulletDiameterIn: Double
    var bulletLengthIn: Double

    // Rifle
    var twistRateIn: Double
    var twistRightHand: Bool

    // Scope
    var sightHeightIn: Double
    var adjustmentUnitRaw: String
    var clickValue: Double
    var maxElevation: Double
    var bdcReticleRaw: String
    var bdcCalibratedPower: Double
    var magnificationMin: Double
    var magnificationMax: Double

    // Zero
    var zeroRangeYd: Double
    var zeroTempF: Double
    var zeroPressureInHg: Double
    var zeroHumidityPercent: Double

    var dragModel: DragModel { DragModel(rawValue: dragModelRaw) ?? .g1 }
    var adjustmentUnit: AngularUnit { AngularUnit(rawValue: adjustmentUnitRaw) ?? .moa }
    var bdcReticle: BDCReticle { BDCReticle(rawValue: bdcReticleRaw) ?? .none }
    var clickStep: Double { clickValue > 0 ? clickValue : (adjustmentUnit == .mrad ? 0.1 : 0.25) }

    func muzzleVelocity(atTemperatureF temp: Double) -> Double {
        muzzleVelocityFps + mvTempSensitivity * (temp - mvReferenceTempF)
    }

    func shotParameters(conditions: ShootingConditions) -> ShotParameters {
        ShotParameters(
            muzzleVelocityFps: muzzleVelocity(atTemperatureF: conditions.atmosphere.temperatureF),
            ballisticCoefficient: ballisticCoefficient,
            dragModel: dragModel,
            bulletWeightGr: bulletWeightGr,
            bulletDiameterIn: bulletDiameterIn,
            bulletLengthIn: bulletLengthIn,
            twistRateIn: twistRateIn,
            twistRightHand: twistRightHand,
            sightHeightIn: sightHeightIn,
            zeroRangeYd: max(zeroRangeYd, 10),
            zeroAtmosphere: Atmosphere(temperatureF: zeroTempF, stationPressureInHg: zeroPressureInHg,
                                       humidityPercent: zeroHumidityPercent),
            atmosphere: conditions.atmosphere,
            windSpeedMph: conditions.windSpeedMph,
            windFromRelativeDeg: conditions.windFromRelativeDeg,
            lookAngleDeg: conditions.lookAngleDeg,
            latitudeDeg: conditions.applyCoriolis ? conditions.latitude : nil,
            azimuthDeg: conditions.applyCoriolis ? conditions.shotAzimuthDeg : nil
        )
    }
}

/// The whole message from iPhone to watch (sent as application context).
nonisolated struct WatchPayload: Codable, Equatable, Sendable {
    var profiles: [ProfileSnapshot]
    var activeProfileID: UUID?
    var rangeUnitRaw: String         // "yards" | "meters"
    var maxRangeYd: Double

    static let contextKey = "payload"

    func encoded() throws -> [String: Any] {
        [Self.contextKey: try JSONEncoder().encode(self)]
    }

    static func decode(_ context: [String: Any]) -> WatchPayload? {
        guard let data = context[contextKey] as? Data else { return nil }
        return try? JSONDecoder().decode(WatchPayload.self, from: data)
    }
}
