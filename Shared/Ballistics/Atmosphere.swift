import Foundation

/// Air conditions at the firing point. Pressure is *station* (absolute)
/// pressure — what a Kestrel reads — not the sea-level-corrected value.
nonisolated struct Atmosphere: Equatable, Sendable {
    var temperatureF: Double
    var stationPressureInHg: Double
    var humidityPercent: Double

    /// ICAO standard sea-level conditions, the reference for published BCs.
    static let standard = Atmosphere(temperatureF: 59, stationPressureInHg: 29.92, humidityPercent: 0)

    var temperatureK: Double { (temperatureF - 32) * 5 / 9 + 273.15 }

    /// Moist-air density in kg/m³.
    var airDensity: Double {
        let tc = temperatureK - 273.15
        let pressurePa = stationPressureInHg * 3386.389
        // Buck equation for saturation vapor pressure (Pa).
        let saturation = 611.21 * exp((18.678 - tc / 234.5) * (tc / (257.14 + tc)))
        let vapor = min(max(humidityPercent, 0), 100) / 100 * saturation
        let dry = pressurePa - vapor
        return dry / (287.058 * temperatureK) + vapor / (461.495 * temperatureK)
    }

    /// Speed of sound in m/s.
    var speedOfSound: Double { (1.4 * 287.058 * temperatureK).squareRoot() }

    /// Density altitude in feet, a handy single-number summary of conditions.
    var densityAltitudeFt: Double {
        let ratio = airDensity / Atmosphere.standard.airDensity
        return 145_442.16 * (1 - pow(ratio, 0.234969))
    }
}
