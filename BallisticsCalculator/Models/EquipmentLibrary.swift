import Foundation

/// Built-in catalog of common factory rifles, optics, and loads. Values are
/// manufacturer-published where available; bullet lengths are approximate.
/// Users should confirm twist, sight height, and muzzle velocity for their own gear.
enum EquipmentLibrary {
    struct RiflePreset: Identifiable {
        let manufacturer: String
        let model: String
        let caliber: String
        let barrelLengthIn: Double
        let twistRateIn: Double
        var id: String { "\(manufacturer) \(model) \(caliber) \(barrelLengthIn)" }

        func make() -> Rifle {
            Rifle(name: "\(manufacturer) \(model)", manufacturer: manufacturer, model: model, caliber: caliber,
                  barrelLengthIn: barrelLengthIn, twistRateIn: twistRateIn, twistRightHand: true)
        }
    }

    struct ScopePreset: Identifiable {
        let manufacturer: String
        let model: String
        let magnification: String
        let unit: AngularUnit
        let clickValue: Double
        let elevationTravel: Double   // 0 = not listed
        let sightHeightIn: Double
        var bdc: BDCReticle = .none
        var id: String { "\(manufacturer) \(model) \(magnification) \(unit.rawValue)" }

        func make() -> Scope {
            let scope = Scope(name: "\(manufacturer) \(model) \(magnification)", manufacturer: manufacturer, model: model,
                              magnification: magnification, adjustmentUnit: unit, clickValue: clickValue,
                              sightHeightIn: sightHeightIn, maxElevation: elevationTravel,
                              reticle: bdc == .none ? "" : bdc.displayName)
            scope.bdcReticle = bdc
            return scope
        }
    }

    struct CartridgePreset: Identifiable {
        let manufacturer: String
        let line: String
        let caliber: String
        let bullet: String
        let weightGr: Double
        let diameterIn: Double
        let lengthIn: Double
        let bc: Double
        let model: DragModel
        let velocityFps: Double
        var id: String { "\(manufacturer) \(caliber) \(weightGr) \(bullet)" }

        func make() -> Cartridge {
            Cartridge(name: "\(manufacturer) \(weightGr.formatted()) gr \(bullet)",
                      manufacturer: manufacturer, caliber: caliber, bulletName: bullet,
                      bulletWeightGr: weightGr, bulletDiameterIn: diameterIn, bulletLengthIn: lengthIn,
                      ballisticCoefficient: bc, dragModel: model, muzzleVelocityFps: velocityFps,
                      mvReferenceTempF: 59, mvTempSensitivity: 0)
        }
    }

    // MARK: - Rifles

    static let precisionRifles: [RiflePreset] = [
        .init(manufacturer: "Tikka", model: "T3x TAC A1", caliber: "6.5 Creedmoor", barrelLengthIn: 24, twistRateIn: 8),
        .init(manufacturer: "Tikka", model: "T3x TAC A1", caliber: ".308 Win", barrelLengthIn: 24, twistRateIn: 11),
        .init(manufacturer: "Tikka", model: "T3x Lite", caliber: "6.5 Creedmoor", barrelLengthIn: 24.3, twistRateIn: 8),
        .init(manufacturer: "Tikka", model: "T3x Lite", caliber: ".308 Win", barrelLengthIn: 22.4, twistRateIn: 11),
        .init(manufacturer: "Tikka", model: "T3x Lite", caliber: ".30-06 Sprg", barrelLengthIn: 22.4, twistRateIn: 11),
        .init(manufacturer: "Tikka", model: "T3x Lite", caliber: ".270 Win", barrelLengthIn: 22.4, twistRateIn: 10),
        .init(manufacturer: "Bergara", model: "B-14 HMR", caliber: "6.5 Creedmoor", barrelLengthIn: 24, twistRateIn: 8),
        .init(manufacturer: "Bergara", model: "B-14 HMR", caliber: ".308 Win", barrelLengthIn: 20, twistRateIn: 10),
        .init(manufacturer: "Bergara", model: "B-14 HMR", caliber: "6.5 PRC", barrelLengthIn: 24, twistRateIn: 8),
        .init(manufacturer: "Bergara", model: "B-14 Ridge", caliber: "7mm PRC", barrelLengthIn: 24, twistRateIn: 8),
        .init(manufacturer: "Bergara", model: "B-14 Ridge", caliber: ".300 Win Mag", barrelLengthIn: 24, twistRateIn: 10),
        .init(manufacturer: "Ruger", model: "Precision Rifle", caliber: "6.5 Creedmoor", barrelLengthIn: 24, twistRateIn: 8),
        .init(manufacturer: "Ruger", model: "Precision Rifle", caliber: ".308 Win", barrelLengthIn: 20, twistRateIn: 10),
        .init(manufacturer: "Ruger", model: "Precision Rifle", caliber: "6mm Creedmoor", barrelLengthIn: 24, twistRateIn: 7.7),
        .init(manufacturer: "Ruger", model: "American Predator", caliber: "6.5 Creedmoor", barrelLengthIn: 22, twistRateIn: 8),
        .init(manufacturer: "Ruger", model: "American Predator", caliber: ".308 Win", barrelLengthIn: 18, twistRateIn: 10),
        .init(manufacturer: "Savage", model: "110 Elite Precision", caliber: "6.5 Creedmoor", barrelLengthIn: 26, twistRateIn: 8),
        .init(manufacturer: "Savage", model: "110 Tactical", caliber: ".308 Win", barrelLengthIn: 24, twistRateIn: 10),
        .init(manufacturer: "Remington", model: "700 SPS Tactical", caliber: ".308 Win", barrelLengthIn: 20, twistRateIn: 10),
        .init(manufacturer: "Remington", model: "700 BDL", caliber: ".30-06 Sprg", barrelLengthIn: 22, twistRateIn: 10),
        .init(manufacturer: "Weatherby", model: "Vanguard", caliber: "6.5 Creedmoor", barrelLengthIn: 24, twistRateIn: 8),
        .init(manufacturer: "Weatherby", model: "Vanguard", caliber: ".308 Win", barrelLengthIn: 24, twistRateIn: 10),
        .init(manufacturer: "Weatherby", model: "Vanguard Sporter", caliber: "6.5 Creedmoor", barrelLengthIn: 22, twistRateIn: 8),
        .init(manufacturer: "Weatherby", model: "Vanguard Sporter", caliber: ".308 Win", barrelLengthIn: 22, twistRateIn: 10),
        .init(manufacturer: "Browning", model: "X-Bolt Hell's Canyon", caliber: "6.5 PRC", barrelLengthIn: 24, twistRateIn: 8),
        .init(manufacturer: "Browning", model: "X-Bolt Hell's Canyon", caliber: ".300 Win Mag", barrelLengthIn: 26, twistRateIn: 10),
        .init(manufacturer: "Christensen Arms", model: "Ridgeline", caliber: "6.5 Creedmoor", barrelLengthIn: 24, twistRateIn: 8),
        .init(manufacturer: "Christensen Arms", model: "MPR", caliber: "6.5 PRC", barrelLengthIn: 26, twistRateIn: 8),
        .init(manufacturer: "Seekins", model: "Havak PH2", caliber: "6.5 PRC", barrelLengthIn: 24, twistRateIn: 8),
        .init(manufacturer: "Springfield", model: "2020 Waypoint", caliber: "6.5 Creedmoor", barrelLengthIn: 22, twistRateIn: 8),
        .init(manufacturer: "Sako", model: "S20 Precision", caliber: "6.5 Creedmoor", barrelLengthIn: 24, twistRateIn: 8),
        .init(manufacturer: "Accuracy International", model: "AT-X", caliber: "6.5 Creedmoor", barrelLengthIn: 26, twistRateIn: 8),
        .init(manufacturer: "Barrett", model: "MRAD", caliber: ".338 Lapua Mag", barrelLengthIn: 26, twistRateIn: 10),
        .init(manufacturer: "Generic", model: "AR-15 16\"", caliber: "5.56 NATO", barrelLengthIn: 16, twistRateIn: 7),
        .init(manufacturer: "Ruger", model: "AR-556", caliber: "5.56 NATO", barrelLengthIn: 16.1, twistRateIn: 8),
        .init(manufacturer: "Ruger", model: "AR-556 MPR", caliber: "5.56 NATO", barrelLengthIn: 18, twistRateIn: 8),
        .init(manufacturer: "Generic", model: "AR-15 18\" SPR", caliber: ".223 Wylde", barrelLengthIn: 18, twistRateIn: 8),
        .init(manufacturer: "Generic", model: "AR-10 18\"", caliber: ".308 Win", barrelLengthIn: 18, twistRateIn: 10),
        .init(manufacturer: "Generic", model: "AR-15 16\"", caliber: "6.5 Grendel", barrelLengthIn: 16, twistRateIn: 8),
    ]

    // MARK: - Scopes

    static let precisionScopes: [ScopePreset] = [
        .init(manufacturer: "Vortex", model: "Razor HD Gen III", magnification: "6-36x56", unit: .mrad, clickValue: 0.1, elevationTravel: 28, sightHeightIn: 1.6),
        .init(manufacturer: "Vortex", model: "Razor HD Gen III", magnification: "1-10x24", unit: .mrad, clickValue: 0.1, elevationTravel: 0, sightHeightIn: 1.6),
        .init(manufacturer: "Vortex", model: "Razor HD Gen II", magnification: "4.5-27x56", unit: .mrad, clickValue: 0.1, elevationTravel: 28, sightHeightIn: 1.6),
        .init(manufacturer: "Vortex", model: "Viper PST Gen II", magnification: "5-25x50", unit: .mrad, clickValue: 0.1, elevationTravel: 20, sightHeightIn: 1.5),
        .init(manufacturer: "Vortex", model: "Viper PST Gen II", magnification: "5-25x50", unit: .moa, clickValue: 0.25, elevationTravel: 65, sightHeightIn: 1.5),
        .init(manufacturer: "Vortex", model: "Venom", magnification: "5-25x56", unit: .mrad, clickValue: 0.1, elevationTravel: 0, sightHeightIn: 1.5),
        .init(manufacturer: "Vortex", model: "Strike Eagle", magnification: "5-25x56", unit: .mrad, clickValue: 0.1, elevationTravel: 0, sightHeightIn: 1.5),
        // AR-15 optics sit higher over the bore (typical cantilever mount ≈ 2.6″).
        .init(manufacturer: "Vortex", model: "Strike Eagle AR-BDC3", magnification: "1-8x24", unit: .moa, clickValue: 0.5, elevationTravel: 140, sightHeightIn: 2.6, bdc: .arBDC3),
        .init(manufacturer: "Vortex", model: "Strike Eagle AR-BDC3", magnification: "1-6x24", unit: .moa, clickValue: 0.5, elevationTravel: 0, sightHeightIn: 2.6, bdc: .arBDC3),
        .init(manufacturer: "Vortex", model: "Diamondback Tactical", magnification: "6-24x50", unit: .moa, clickValue: 0.25, elevationTravel: 65, sightHeightIn: 1.5, bdc: .ebr2cMOA),
        .init(manufacturer: "Vortex", model: "Diamondback BDC", magnification: "4-12x40", unit: .moa, clickValue: 0.25, elevationTravel: 60, sightHeightIn: 1.5, bdc: .deadHoldMOA),
        .init(manufacturer: "Vortex", model: "Crossfire II BDC", magnification: "4-12x40", unit: .moa, clickValue: 0.25, elevationTravel: 50, sightHeightIn: 1.5, bdc: .deadHoldMOA),
        .init(manufacturer: "Leupold", model: "Mark 5HD", magnification: "5-25x56", unit: .mrad, clickValue: 0.1, elevationTravel: 35, sightHeightIn: 1.6),
        .init(manufacturer: "Leupold", model: "Mark 5HD", magnification: "3.6-18x44", unit: .mrad, clickValue: 0.1, elevationTravel: 0, sightHeightIn: 1.6),
        .init(manufacturer: "Leupold", model: "VX-5HD", magnification: "3-15x44", unit: .moa, clickValue: 0.25, elevationTravel: 0, sightHeightIn: 1.5),
        .init(manufacturer: "Leupold", model: "VX-3HD", magnification: "4.5-14x40", unit: .moa, clickValue: 0.25, elevationTravel: 0, sightHeightIn: 1.5),
        .init(manufacturer: "Nightforce", model: "ATACR F1", magnification: "5-25x56", unit: .mrad, clickValue: 0.1, elevationTravel: 35, sightHeightIn: 1.6),
        .init(manufacturer: "Nightforce", model: "ATACR F1", magnification: "7-35x56", unit: .mrad, clickValue: 0.1, elevationTravel: 35, sightHeightIn: 1.6),
        .init(manufacturer: "Nightforce", model: "NX8", magnification: "4-32x50", unit: .mrad, clickValue: 0.1, elevationTravel: 29, sightHeightIn: 1.5),
        .init(manufacturer: "Nightforce", model: "SHV", magnification: "4-14x56", unit: .moa, clickValue: 0.25, elevationTravel: 100, sightHeightIn: 1.6),
        .init(manufacturer: "Zero Compromise", model: "ZC527", magnification: "5-27x56", unit: .mrad, clickValue: 0.1, elevationTravel: 36, sightHeightIn: 1.6),
        .init(manufacturer: "Schmidt & Bender", model: "PM II", magnification: "5-25x56", unit: .mrad, clickValue: 0.1, elevationTravel: 26, sightHeightIn: 1.6),
        .init(manufacturer: "Kahles", model: "K525i", magnification: "5-25x56", unit: .mrad, clickValue: 0.1, elevationTravel: 0, sightHeightIn: 1.6),
        .init(manufacturer: "Tangent Theta", model: "TT525P", magnification: "5-25x56", unit: .mrad, clickValue: 0.1, elevationTravel: 30, sightHeightIn: 1.6),
        .init(manufacturer: "Arken", model: "EP5", magnification: "5-25x56", unit: .mrad, clickValue: 0.1, elevationTravel: 30, sightHeightIn: 1.6),
        .init(manufacturer: "Athlon", model: "Ares ETR", magnification: "4.5-30x56", unit: .mrad, clickValue: 0.1, elevationTravel: 0, sightHeightIn: 1.6),
        .init(manufacturer: "Burris", model: "XTR III", magnification: "5.5-30x56", unit: .mrad, clickValue: 0.1, elevationTravel: 0, sightHeightIn: 1.6),
        .init(manufacturer: "Swarovski", model: "Z5", magnification: "5-25x52", unit: .moa, clickValue: 0.25, elevationTravel: 0, sightHeightIn: 1.5),
    ]

    // MARK: - Cartridges

    static let precisionCartridges: [CartridgePreset] = [
        // 6.5 Creedmoor
        .init(manufacturer: "Hornady", line: "Match", caliber: "6.5 Creedmoor", bullet: "ELD Match", weightGr: 140, diameterIn: 0.264, lengthIn: 1.40, bc: 0.326, model: .g7, velocityFps: 2710),
        .init(manufacturer: "Hornady", line: "Match", caliber: "6.5 Creedmoor", bullet: "ELD Match", weightGr: 147, diameterIn: 0.264, lengthIn: 1.55, bc: 0.351, model: .g7, velocityFps: 2695),
        .init(manufacturer: "Hornady", line: "Precision Hunter", caliber: "6.5 Creedmoor", bullet: "ELD-X", weightGr: 143, diameterIn: 0.264, lengthIn: 1.39, bc: 0.315, model: .g7, velocityFps: 2700),
        .init(manufacturer: "Federal", line: "Gold Medal", caliber: "6.5 Creedmoor", bullet: "Berger Hybrid", weightGr: 130, diameterIn: 0.264, lengthIn: 1.36, bc: 0.290, model: .g7, velocityFps: 2875),
        .init(manufacturer: "Federal", line: "Gold Medal", caliber: "6.5 Creedmoor", bullet: "Sierra MatchKing", weightGr: 140, diameterIn: 0.264, lengthIn: 1.37, bc: 0.535, model: .g1, velocityFps: 2675),
        // 6.5 PRC
        .init(manufacturer: "Hornady", line: "Match", caliber: "6.5 PRC", bullet: "ELD Match", weightGr: 147, diameterIn: 0.264, lengthIn: 1.55, bc: 0.351, model: .g7, velocityFps: 2910),
        .init(manufacturer: "Hornady", line: "Precision Hunter", caliber: "6.5 PRC", bullet: "ELD-X", weightGr: 143, diameterIn: 0.264, lengthIn: 1.39, bc: 0.315, model: .g7, velocityFps: 2960),
        // 6mm
        .init(manufacturer: "Hornady", line: "Match", caliber: "6mm Creedmoor", bullet: "ELD Match", weightGr: 108, diameterIn: 0.243, lengthIn: 1.21, bc: 0.270, model: .g7, velocityFps: 2960),
        .init(manufacturer: "Hornady", line: "Precision Hunter", caliber: ".243 Win", bullet: "ELD-X", weightGr: 103, diameterIn: 0.243, lengthIn: 1.18, bc: 0.258, model: .g7, velocityFps: 2960),
        // .223 / 5.56
        .init(manufacturer: "Federal", line: "Gold Medal", caliber: ".223 Rem", bullet: "Sierra MatchKing", weightGr: 77, diameterIn: 0.224, lengthIn: 0.99, bc: 0.372, model: .g1, velocityFps: 2720),
        .init(manufacturer: "Hornady", line: "Match", caliber: ".223 Rem", bullet: "ELD Match", weightGr: 73, diameterIn: 0.224, lengthIn: 0.99, bc: 0.200, model: .g7, velocityFps: 2790),
        .init(manufacturer: "Federal", line: "American Eagle", caliber: "5.56 NATO", bullet: "FMJ (XM193)", weightGr: 55, diameterIn: 0.224, lengthIn: 0.74, bc: 0.243, model: .g1, velocityFps: 3165),
        .init(manufacturer: "PMC", line: "X-TAC", caliber: "5.56 NATO", bullet: "FMJ-BT", weightGr: 55, diameterIn: 0.224, lengthIn: 0.74, bc: 0.243, model: .g1, velocityFps: 3120),
        // Generic 60 gr pointed soft point (Hornady 60 gr SP bullet data); match velocity to your box.
        .init(manufacturer: "Factory", line: "Soft Point", caliber: "5.56 NATO", bullet: "PSP (soft tip)", weightGr: 60, diameterIn: 0.224, lengthIn: 0.80, bc: 0.264, model: .g1, velocityFps: 3100),
        .init(manufacturer: "Hornady", line: "Black", caliber: "6.5 Grendel", bullet: "ELD Match", weightGr: 123, diameterIn: 0.264, lengthIn: 1.30, bc: 0.257, model: .g7, velocityFps: 2580),
        // .308
        .init(manufacturer: "Federal", line: "Gold Medal", caliber: ".308 Win", bullet: "Sierra MatchKing", weightGr: 175, diameterIn: 0.308, lengthIn: 1.24, bc: 0.505, model: .g1, velocityFps: 2600),
        .init(manufacturer: "Federal", line: "Gold Medal", caliber: ".308 Win", bullet: "Sierra MatchKing", weightGr: 168, diameterIn: 0.308, lengthIn: 1.21, bc: 0.462, model: .g1, velocityFps: 2650),
        .init(manufacturer: "Hornady", line: "Match", caliber: ".308 Win", bullet: "ELD Match", weightGr: 168, diameterIn: 0.308, lengthIn: 1.22, bc: 0.263, model: .g7, velocityFps: 2700),
        .init(manufacturer: "Hornady", line: "Match", caliber: ".308 Win", bullet: "ELD Match", weightGr: 178, diameterIn: 0.308, lengthIn: 1.33, bc: 0.275, model: .g7, velocityFps: 2600),
        .init(manufacturer: "Hornady", line: "Precision Hunter", caliber: ".308 Win", bullet: "ELD-X", weightGr: 178, diameterIn: 0.308, lengthIn: 1.35, bc: 0.278, model: .g7, velocityFps: 2600),
        .init(manufacturer: "Federal", line: "Fusion", caliber: ".308 Win", bullet: "Fusion SP", weightGr: 180, diameterIn: 0.308, lengthIn: 1.21, bc: 0.503, model: .g1, velocityFps: 2600),
        .init(manufacturer: "Federal", line: "Fusion Tipped", caliber: ".308 Win", bullet: "Fusion Tipped", weightGr: 180, diameterIn: 0.308, lengthIn: 1.21, bc: 0.501, model: .g1, velocityFps: 2600),
        // .30-06 / .270
        .init(manufacturer: "Hornady", line: "Precision Hunter", caliber: ".30-06 Sprg", bullet: "ELD-X", weightGr: 178, diameterIn: 0.308, lengthIn: 1.35, bc: 0.278, model: .g7, velocityFps: 2750),
        .init(manufacturer: "Hornady", line: "Precision Hunter", caliber: ".270 Win", bullet: "ELD-X", weightGr: 145, diameterIn: 0.277, lengthIn: 1.34, bc: 0.270, model: .g7, velocityFps: 2970),
        // 7mm
        .init(manufacturer: "Hornady", line: "Precision Hunter", caliber: "7mm PRC", bullet: "ELD-X", weightGr: 175, diameterIn: 0.284, lengthIn: 1.55, bc: 0.347, model: .g7, velocityFps: 3000),
        .init(manufacturer: "Hornady", line: "Match", caliber: "7mm PRC", bullet: "ELD Match", weightGr: 180, diameterIn: 0.284, lengthIn: 1.57, bc: 0.398, model: .g7, velocityFps: 2975),
        .init(manufacturer: "Hornady", line: "Precision Hunter", caliber: "7mm Rem Mag", bullet: "ELD-X", weightGr: 162, diameterIn: 0.284, lengthIn: 1.42, bc: 0.318, model: .g7, velocityFps: 2940),
        // .300
        .init(manufacturer: "Hornady", line: "Precision Hunter", caliber: ".300 Win Mag", bullet: "ELD-X", weightGr: 200, diameterIn: 0.308, lengthIn: 1.53, bc: 0.315, model: .g7, velocityFps: 2850),
        .init(manufacturer: "Federal", line: "Gold Medal", caliber: ".300 Win Mag", bullet: "Sierra MatchKing", weightGr: 190, diameterIn: 0.308, lengthIn: 1.38, bc: 0.533, model: .g1, velocityFps: 2900),
        .init(manufacturer: "Hornady", line: "Match", caliber: ".300 PRC", bullet: "ELD Match", weightGr: 225, diameterIn: 0.308, lengthIn: 1.57, bc: 0.391, model: .g7, velocityFps: 2810),
        // .338
        .init(manufacturer: "Hornady", line: "Match", caliber: ".338 Lapua Mag", bullet: "ELD Match", weightGr: 285, diameterIn: 0.338, lengthIn: 1.79, bc: 0.404, model: .g7, velocityFps: 2745),
    ]
}
