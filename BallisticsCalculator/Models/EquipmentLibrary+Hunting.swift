import Foundation

/// Popular North American hunting rifles, optics, and factory loads.
/// Published specs where available; twist rates are each caliber's common
/// factory twist, and bullet lengths are estimated from weight and diameter.
extension EquipmentLibrary {
    static let rifles: [RiflePreset] = unique(precisionRifles + huntingRifles)
    static let scopes: [ScopePreset] = unique(precisionScopes + huntingScopes)
    static let cartridges: [CartridgePreset] = unique(precisionCartridges + huntingCartridges)

    private static func unique<T: Identifiable>(_ items: [T]) -> [T] where T.ID == String {
        var seen = Set<String>()
        return items.filter { seen.insert($0.id).inserted }
    }

    // MARK: - Calibers

    /// Calibers a chamber can safely fire, so the ammo list isn't needlessly narrow.
    static func compatibleCalibers(_ caliber: String) -> [String] {
        switch caliber {
        case "5.56 NATO": ["5.56 NATO", ".223 Rem"]
        case ".223 Wylde": [".223 Wylde", "5.56 NATO", ".223 Rem"]
        default: [caliber]
        }
    }

    struct CaliberSpec {
        let twist: Double
        let magnum: Bool
    }

    /// Common factory twist rate per caliber.
    static let caliberSpecs: [String: CaliberSpec] = [
        ".223 Rem": .init(twist: 9, magnum: false),
        ".243 Win": .init(twist: 9.25, magnum: false),
        "6.5 Creedmoor": .init(twist: 8, magnum: false),
        ".25-06 Rem": .init(twist: 10, magnum: false),
        ".270 Win": .init(twist: 10, magnum: false),
        "7mm-08 Rem": .init(twist: 9.5, magnum: false),
        ".308 Win": .init(twist: 10, magnum: false),
        ".30-06 Sprg": .init(twist: 10, magnum: false),
        ".350 Legend": .init(twist: 16, magnum: false),
        ".450 Bushmaster": .init(twist: 24, magnum: false),
        "6.5 PRC": .init(twist: 8, magnum: true),
        "7mm PRC": .init(twist: 8, magnum: true),
        ".300 PRC": .init(twist: 8.5, magnum: true),
        "7mm Rem Mag": .init(twist: 9.5, magnum: true),
        ".300 Win Mag": .init(twist: 10, magnum: true),
        ".270 WSM": .init(twist: 10, magnum: true),
        ".300 WSM": .init(twist: 10, magnum: true),
        ".338 Win Mag": .init(twist: 10, magnum: true),
        ".30-30 Win": .init(twist: 12, magnum: false),
        ".45-70 Govt": .init(twist: 20, magnum: false),
    ]

    // MARK: - Rifles

    private struct Family {
        let manufacturer: String
        let model: String
        let barrel: Double          // standard calibers
        let magnumBarrel: Double    // magnum calibers
        let calibers: [String]
    }

    private static let standard = [".243 Win", "6.5 Creedmoor", ".270 Win", "7mm-08 Rem", ".308 Win", ".30-06 Sprg"]
    private static let classicMags = ["7mm Rem Mag", ".300 Win Mag"]

    private static let families: [Family] = [
        .init(manufacturer: "Remington", model: "700 SPS", barrel: 24, magnumBarrel: 26,
              calibers: [".223 Rem"] + standard + [".25-06 Rem"] + classicMags),
        .init(manufacturer: "Remington", model: "700 BDL", barrel: 22, magnumBarrel: 24,
              calibers: [".243 Win", ".270 Win", ".30-06 Sprg"] + classicMags),
        .init(manufacturer: "Remington", model: "783", barrel: 22, magnumBarrel: 24,
              calibers: [".223 Rem"] + standard + classicMags),
        .init(manufacturer: "Winchester", model: "Model 70 Featherweight", barrel: 22, magnumBarrel: 24,
              calibers: standard + [".25-06 Rem", ".270 WSM", ".300 WSM"] + classicMags),
        .init(manufacturer: "Winchester", model: "XPR", barrel: 22, magnumBarrel: 24,
              calibers: standard + [".350 Legend", "6.5 PRC", ".270 WSM", ".300 WSM", ".338 Win Mag"] + classicMags),
        .init(manufacturer: "Winchester", model: "Model 94", barrel: 20, magnumBarrel: 20, calibers: [".30-30 Win"]),
        .init(manufacturer: "Savage", model: "Axis II", barrel: 22, magnumBarrel: 24,
              calibers: [".223 Rem"] + standard + [".25-06 Rem", ".350 Legend", ".450 Bushmaster"]),
        .init(manufacturer: "Savage", model: "110 Hunter", barrel: 22, magnumBarrel: 24,
              calibers: standard + [".25-06 Rem", "6.5 PRC", ".300 PRC", ".338 Win Mag"] + classicMags),
        .init(manufacturer: "Ruger", model: "American Rifle", barrel: 22, magnumBarrel: 24,
              calibers: [".223 Rem"] + standard + [".350 Legend", ".450 Bushmaster", "6.5 PRC", "7mm PRC", ".300 Win Mag"]),
        .init(manufacturer: "Ruger", model: "M77 Hawkeye", barrel: 22, magnumBarrel: 24,
              calibers: standard + [".338 Win Mag"] + classicMags),
        .init(manufacturer: "Marlin", model: "336", barrel: 20, magnumBarrel: 20, calibers: [".30-30 Win"]),
        .init(manufacturer: "Marlin", model: "1895", barrel: 19.1, magnumBarrel: 19.1, calibers: [".45-70 Govt"]),
        .init(manufacturer: "Henry", model: "Lever Action", barrel: 20, magnumBarrel: 20, calibers: [".30-30 Win", ".45-70 Govt"]),
        .init(manufacturer: "Tikka", model: "T3x Hunter", barrel: 22.4, magnumBarrel: 24.3,
              calibers: [".223 Rem"] + standard + [".25-06 Rem", "6.5 PRC", ".270 WSM", ".300 WSM"] + classicMags),
        .init(manufacturer: "Tikka", model: "T3x Superlite", barrel: 22.4, magnumBarrel: 24.3,
              calibers: standard + ["6.5 PRC"] + classicMags),
        .init(manufacturer: "Browning", model: "X-Bolt Hunter", barrel: 22, magnumBarrel: 26,
              calibers: standard + [".25-06 Rem", "6.5 PRC", "7mm PRC", ".300 PRC", ".270 WSM", ".300 WSM", ".338 Win Mag"] + classicMags),
        .init(manufacturer: "Browning", model: "AB3 Hunter", barrel: 22, magnumBarrel: 26,
              calibers: [".243 Win", "6.5 Creedmoor", ".270 Win", ".308 Win", ".30-06 Sprg"] + classicMags),
        .init(manufacturer: "Weatherby", model: "Vanguard", barrel: 24, magnumBarrel: 24,
              calibers: standard + [".25-06 Rem", "6.5 PRC", ".338 Win Mag"] + classicMags),
        .init(manufacturer: "Weatherby", model: "Mark V Hunter", barrel: 24, magnumBarrel: 26,
              calibers: ["6.5 Creedmoor", ".270 Win", ".308 Win", ".30-06 Sprg", "6.5 PRC", "7mm PRC", ".300 Win Mag"]),
        .init(manufacturer: "Bergara", model: "B-14 Hunter", barrel: 22, magnumBarrel: 24,
              calibers: standard + ["6.5 PRC", "7mm PRC", ".300 PRC"] + classicMags),
        .init(manufacturer: "Mossberg", model: "Patriot", barrel: 22, magnumBarrel: 24,
              calibers: standard + [".25-06 Rem", ".350 Legend", ".450 Bushmaster", "6.5 PRC"] + classicMags),
        .init(manufacturer: "CVA", model: "Cascade", barrel: 22, magnumBarrel: 24,
              calibers: [".243 Win", "6.5 Creedmoor", "7mm-08 Rem", ".308 Win", ".350 Legend", ".450 Bushmaster", "6.5 PRC", "7mm PRC"] + classicMags),
        .init(manufacturer: "Howa", model: "1500 Hunter", barrel: 22, magnumBarrel: 24,
              calibers: [".223 Rem"] + standard + [".25-06 Rem", "6.5 PRC"] + classicMags),
        .init(manufacturer: "Kimber", model: "84M Hunter", barrel: 22, magnumBarrel: 22,
              calibers: [".243 Win", "6.5 Creedmoor", "7mm-08 Rem", ".308 Win"]),
        .init(manufacturer: "Sako", model: "90 Hunter", barrel: 22.4, magnumBarrel: 24.3,
              calibers: standard + ["6.5 PRC", ".300 WSM"] + classicMags),
        .init(manufacturer: "Christensen Arms", model: "Mesa", barrel: 22, magnumBarrel: 24,
              calibers: ["6.5 Creedmoor", ".308 Win", ".30-06 Sprg", "6.5 PRC", "7mm PRC", ".300 PRC"] + classicMags),
        .init(manufacturer: "Springfield", model: "Model 2020 Hunter", barrel: 22, magnumBarrel: 24,
              calibers: ["6.5 Creedmoor", ".270 Win", ".308 Win", ".30-06 Sprg", "6.5 PRC", "7mm PRC", ".300 Win Mag"]),
        .init(manufacturer: "Thompson/Center", model: "Compass II", barrel: 21.6, magnumBarrel: 24,
              calibers: [".223 Rem"] + standard + [".350 Legend", ".300 Win Mag"]),
    ]

    static let huntingRifles: [RiflePreset] = families.flatMap { f in
        f.calibers.compactMap { cal in
            guard let spec = caliberSpecs[cal] else { return nil }
            return RiflePreset(manufacturer: f.manufacturer, model: f.model, caliber: cal,
                               barrelLengthIn: spec.magnum ? f.magnumBarrel : f.barrel, twistRateIn: spec.twist)
        }
    }

    // MARK: - Scopes (all ¼ MOA hunting optics unless noted)

    private static func hunting(_ manufacturer: String, _ model: String, _ mag: String,
                                travel: Double = 0, bdc: BDCReticle = .none,
                                unit: AngularUnit = .moa, click: Double = 0.25) -> ScopePreset {
        ScopePreset(manufacturer: manufacturer, model: model, magnification: mag, unit: unit,
                    clickValue: click, elevationTravel: travel, sightHeightIn: 1.5, bdc: bdc)
    }

    static let huntingScopes: [ScopePreset] = [
        hunting("Vortex", "Crossfire II BDC", "2-7x32", bdc: .deadHoldMOA),
        hunting("Vortex", "Crossfire II BDC", "3-9x40", bdc: .deadHoldMOA),
        hunting("Vortex", "Crossfire II V-Plex", "3-9x40"),
        hunting("Vortex", "Crossfire II BDC", "4-12x44", bdc: .deadHoldMOA),
        hunting("Vortex", "Crossfire II BDC", "6-18x44", bdc: .deadHoldMOA),
        hunting("Vortex", "Diamondback BDC", "3-9x40", bdc: .deadHoldMOA),
        hunting("Vortex", "Diamondback BDC", "3.5-10x50", bdc: .deadHoldMOA),
        hunting("Vortex", "Diamondback Tactical", "4-16x44", bdc: .ebr2cMOA),
        hunting("Vortex", "Viper HS BDC", "4-16x44", bdc: .deadHoldMOA),
        hunting("Vortex", "Viper HS BDC", "2.5-10x44", bdc: .deadHoldMOA),
        hunting("Leupold", "VX-Freedom", "3-9x40"),
        hunting("Leupold", "VX-Freedom", "4-12x40"),
        hunting("Leupold", "VX-Freedom", "3-9x50"),
        hunting("Leupold", "VX-Freedom CDS", "4-12x40"),
        hunting("Leupold", "VX-3HD", "3.5-10x40"),
        hunting("Leupold", "VX-3HD", "4.5-14x50"),
        hunting("Leupold", "VX-5HD", "4-20x52"),
        hunting("Leupold", "VX-6HD", "3-18x44"),
        hunting("Burris", "Fullfield IV", "3-9x40"),
        hunting("Burris", "Fullfield IV", "4-16x50"),
        hunting("Burris", "Fullfield E1", "3-9x40", bdc: .burrisBallisticPlexE1),
        hunting("Burris", "Signature HD", "3-15x44"),
        hunting("Bushnell", "Banner 2", "3-9x40"),
        hunting("Bushnell", "Trophy", "3-9x40"),
        hunting("Bushnell", "Engage", "4-16x44"),
        hunting("Bushnell", "Elite 4500", "4-16x50"),
        hunting("Nikon", "ProStaff P3 BDC", "3-9x40"),
        hunting("Nikon", "Monarch 3", "3-12x42"),
        hunting("Sig Sauer", "Whiskey3", "3-9x40"),
        hunting("Sig Sauer", "Whiskey5", "3-15x44"),
        hunting("Sig Sauer", "Sierra3BDX", "4.5-14x44"),
        hunting("Zeiss", "Conquest V4", "4-16x44"),
        hunting("Zeiss", "Conquest V4", "3-12x56"),
        hunting("Swarovski", "Z3", "3-10x42"),
        hunting("Trijicon", "AccuPoint", "3-9x40"),
        hunting("Maven", "RS.1", "2.5-15x44"),
        hunting("Athlon", "Talos", "4-16x44"),
        hunting("Athlon", "Argos BTR", "6-24x50"),
        hunting("Nightforce", "SHV", "3-10x42"),
    ]

    // MARK: - Factory hunting loads (G1 BC, box velocity)

    /// Bullet length estimated from sectional density; good enough for spin drift.
    /// Blunt/straight-wall bullets (`flatNose`) skip it, since the estimate doesn't fit them.
    private static func load(_ manufacturer: String, _ line: String, _ caliber: String, _ bullet: String,
                             _ weight: Double, _ diameter: Double, bc: Double, fps: Double,
                             flatNose: Bool = false) -> CartridgePreset {
        let sd = weight / 7000 / (diameter * diameter)
        let length = flatNose ? 0 : ((14.6 * sd + 0.1) * diameter * 100).rounded() / 100
        return CartridgePreset(manufacturer: manufacturer, line: line, caliber: caliber, bullet: bullet,
                               weightGr: weight, diameterIn: diameter, lengthIn: length,
                               bc: bc, model: .g1, velocityFps: fps)
    }

    static let huntingCartridges: [CartridgePreset] = [
        // .223 Rem
        load("Hornady", "Varmint Express", ".223 Rem", "V-Max", 55, 0.224, bc: 0.255, fps: 3240),
        load("Federal", "Fusion", ".223 Rem", "Fusion SP", 62, 0.224, bc: 0.290, fps: 3000),
        load("Winchester", "Super-X", ".223 Rem", "Power-Point", 64, 0.224, bc: 0.247, fps: 3020),
        // .243 Win
        load("Hornady", "American Whitetail", ".243 Win", "InterLock", 100, 0.243, bc: 0.405, fps: 2960),
        load("Hornady", "Precision Hunter", ".243 Win", "ELD-X", 90, 0.243, bc: 0.409, fps: 3150),
        load("Federal", "Power-Shok", ".243 Win", "Soft Point", 100, 0.243, bc: 0.358, fps: 2960),
        load("Winchester", "Super-X", ".243 Win", "Power-Point", 100, 0.243, bc: 0.356, fps: 2960),
        load("Winchester", "Deer Season XP", ".243 Win", "Extreme Point", 95, 0.243, bc: 0.379, fps: 3100),
        load("Remington", "Core-Lokt", ".243 Win", "PSP", 100, 0.243, bc: 0.356, fps: 2960),
        // 6.5 Creedmoor
        load("Hornady", "American Whitetail", "6.5 Creedmoor", "InterLock", 129, 0.264, bc: 0.445, fps: 2820),
        load("Hornady", "Superformance", "6.5 Creedmoor", "SST", 129, 0.264, bc: 0.485, fps: 2950),
        load("Federal", "Terminal Ascent", "6.5 Creedmoor", "Terminal Ascent", 130, 0.264, bc: 0.554, fps: 2800),
        load("Remington", "Core-Lokt", "6.5 Creedmoor", "PSP", 140, 0.264, bc: 0.403, fps: 2700),
        load("Winchester", "Deer Season XP", "6.5 Creedmoor", "Extreme Point", 125, 0.264, bc: 0.477, fps: 2850),
        // .25-06 Rem
        load("Hornady", "Superformance", ".25-06 Rem", "SST", 117, 0.257, bc: 0.382, fps: 3110),
        load("Remington", "Core-Lokt", ".25-06 Rem", "PSP", 100, 0.257, bc: 0.323, fps: 3230),
        load("Federal", "Power-Shok", ".25-06 Rem", "Soft Point", 117, 0.257, bc: 0.382, fps: 2990),
        // .270 Win
        load("Hornady", "American Whitetail", ".270 Win", "InterLock", 130, 0.277, bc: 0.409, fps: 3060),
        load("Hornady", "Superformance", ".270 Win", "SST", 130, 0.277, bc: 0.460, fps: 3200),
        load("Federal", "Power-Shok", ".270 Win", "Soft Point", 130, 0.277, bc: 0.393, fps: 3060),
        load("Federal", "Fusion", ".270 Win", "Fusion SP", 130, 0.277, bc: 0.392, fps: 3050),
        load("Federal", "Premium", ".270 Win", "Nosler Partition", 130, 0.277, bc: 0.416, fps: 3060),
        load("Winchester", "Super-X", ".270 Win", "Power-Point", 130, 0.277, bc: 0.372, fps: 3060),
        load("Winchester", "Ballistic Silvertip", ".270 Win", "Ballistic Silvertip", 130, 0.277, bc: 0.433, fps: 3050),
        load("Remington", "Core-Lokt", ".270 Win", "PSP", 130, 0.277, bc: 0.336, fps: 3060),
        load("Remington", "Core-Lokt", ".270 Win", "Soft Point", 150, 0.277, bc: 0.261, fps: 2850),
        // 7mm-08 Rem
        load("Hornady", "American Whitetail", "7mm-08 Rem", "InterLock", 139, 0.284, bc: 0.392, fps: 2750),
        load("Hornady", "Precision Hunter", "7mm-08 Rem", "ELD-X", 150, 0.284, bc: 0.574, fps: 2700),
        load("Federal", "Power-Shok", "7mm-08 Rem", "Soft Point", 150, 0.284, bc: 0.415, fps: 2650),
        load("Remington", "Core-Lokt", "7mm-08 Rem", "PSP", 140, 0.284, bc: 0.390, fps: 2860),
        load("Winchester", "Super-X", "7mm-08 Rem", "Power-Point", 140, 0.284, bc: 0.360, fps: 2800),
        // .308 Win
        load("Hornady", "American Whitetail", ".308 Win", "InterLock", 150, 0.308, bc: 0.338, fps: 2820),
        load("Hornady", "Superformance", ".308 Win", "SST", 150, 0.308, bc: 0.415, fps: 3000),
        load("Federal", "Power-Shok", ".308 Win", "Soft Point", 150, 0.308, bc: 0.387, fps: 2820),
        load("Federal", "Fusion", ".308 Win", "Fusion SP", 150, 0.308, bc: 0.410, fps: 2820),
        load("Federal", "Terminal Ascent", ".308 Win", "Terminal Ascent", 175, 0.308, bc: 0.520, fps: 2600),
        load("Winchester", "Super-X", ".308 Win", "Power-Point", 150, 0.308, bc: 0.294, fps: 2820),
        load("Winchester", "Deer Season XP", ".308 Win", "Extreme Point", 150, 0.308, bc: 0.420, fps: 2820),
        load("Remington", "Core-Lokt", ".308 Win", "PSP", 150, 0.308, bc: 0.314, fps: 2820),
        load("Remington", "Core-Lokt", ".308 Win", "PSP", 180, 0.308, bc: 0.383, fps: 2620),
        // .30-06 Sprg
        load("Hornady", "American Whitetail", ".30-06 Sprg", "InterLock", 150, 0.308, bc: 0.338, fps: 2910),
        load("Hornady", "American Whitetail", ".30-06 Sprg", "InterLock", 180, 0.308, bc: 0.425, fps: 2700),
        load("Hornady", "Superformance", ".30-06 Sprg", "SST", 150, 0.308, bc: 0.415, fps: 3080),
        load("Federal", "Power-Shok", ".30-06 Sprg", "Soft Point", 150, 0.308, bc: 0.387, fps: 2910),
        load("Federal", "Power-Shok", ".30-06 Sprg", "Soft Point", 180, 0.308, bc: 0.382, fps: 2700),
        load("Federal", "Fusion", ".30-06 Sprg", "Fusion SP", 180, 0.308, bc: 0.503, fps: 2700),
        load("Federal", "Terminal Ascent", ".30-06 Sprg", "Terminal Ascent", 175, 0.308, bc: 0.520, fps: 2730),
        load("Winchester", "Super-X", ".30-06 Sprg", "Power-Point", 150, 0.308, bc: 0.294, fps: 2920),
        load("Winchester", "Super-X", ".30-06 Sprg", "Power-Point", 180, 0.308, bc: 0.382, fps: 2700),
        load("Winchester", "Deer Season XP", ".30-06 Sprg", "Extreme Point", 150, 0.308, bc: 0.420, fps: 2920),
        load("Remington", "Core-Lokt", ".30-06 Sprg", "PSP", 150, 0.308, bc: 0.314, fps: 2910),
        load("Remington", "Core-Lokt", ".30-06 Sprg", "PSP", 180, 0.308, bc: 0.383, fps: 2700),
        // .350 Legend / .450 Bushmaster / lever guns
        load("Winchester", "Deer Season XP", ".350 Legend", "Extreme Point", 150, 0.355, bc: 0.223, fps: 2325),
        load("Hornady", "American Whitetail", ".350 Legend", "InterLock", 170, 0.355, bc: 0.215, fps: 2200),
        load("Hornady", "Black", ".450 Bushmaster", "FTX", 250, 0.452, bc: 0.210, fps: 2200, flatNose: true),
        load("Hornady", "LEVERevolution", ".30-30 Win", "FTX", 160, 0.308, bc: 0.330, fps: 2400),
        load("Winchester", "Super-X", ".30-30 Win", "Power-Point", 150, 0.308, bc: 0.218, fps: 2390, flatNose: true),
        load("Winchester", "Super-X", ".30-30 Win", "Power-Point", 170, 0.308, bc: 0.254, fps: 2200, flatNose: true),
        load("Remington", "Core-Lokt", ".30-30 Win", "Soft Point", 170, 0.308, bc: 0.254, fps: 2200, flatNose: true),
        load("Federal", "Power-Shok", ".30-30 Win", "Soft Point", 150, 0.308, bc: 0.268, fps: 2390, flatNose: true),
        load("Hornady", "LEVERevolution", ".45-70 Govt", "FTX", 325, 0.458, bc: 0.230, fps: 2050, flatNose: true),
        load("Remington", "Core-Lokt", ".45-70 Govt", "Soft Point", 405, 0.458, bc: 0.281, fps: 1330, flatNose: true),
        load("Federal", "Power-Shok", ".45-70 Govt", "Soft Point", 300, 0.458, bc: 0.286, fps: 1850, flatNose: true),
        // Magnums
        load("Hornady", "Precision Hunter", "6.5 PRC", "ELD-X", 143, 0.264, bc: 0.625, fps: 2960),
        load("Federal", "Terminal Ascent", "6.5 PRC", "Terminal Ascent", 130, 0.264, bc: 0.554, fps: 2960),
        load("Hornady", "Precision Hunter", ".300 PRC", "ELD-X", 212, 0.308, bc: 0.663, fps: 2860),
        load("Hornady", "American Whitetail", "7mm Rem Mag", "InterLock", 154, 0.284, bc: 0.433, fps: 3035),
        load("Federal", "Power-Shok", "7mm Rem Mag", "Soft Point", 150, 0.284, bc: 0.346, fps: 3110),
        load("Federal", "Terminal Ascent", "7mm Rem Mag", "Terminal Ascent", 155, 0.284, bc: 0.586, fps: 3000),
        load("Winchester", "Super-X", "7mm Rem Mag", "Power-Point", 150, 0.284, bc: 0.346, fps: 3090),
        load("Remington", "Core-Lokt", "7mm Rem Mag", "PSP", 150, 0.284, bc: 0.346, fps: 3110),
        load("Remington", "Core-Lokt", "7mm Rem Mag", "PSP", 175, 0.284, bc: 0.427, fps: 2860),
        load("Nosler", "Trophy Grade", "7mm Rem Mag", "AccuBond", 160, 0.284, bc: 0.531, fps: 2950),
        load("Hornady", "Precision Hunter", ".300 Win Mag", "ELD-X", 178, 0.308, bc: 0.552, fps: 2960),
        load("Hornady", "American Whitetail", ".300 Win Mag", "InterLock", 180, 0.308, bc: 0.425, fps: 2960),
        load("Federal", "Power-Shok", ".300 Win Mag", "Soft Point", 180, 0.308, bc: 0.382, fps: 2960),
        load("Federal", "Fusion", ".300 Win Mag", "Fusion SP", 180, 0.308, bc: 0.503, fps: 2960),
        load("Federal", "Terminal Ascent", ".300 Win Mag", "Terminal Ascent", 200, 0.308, bc: 0.585, fps: 2810),
        load("Winchester", "Super-X", ".300 Win Mag", "Power-Point", 180, 0.308, bc: 0.382, fps: 2960),
        load("Remington", "Core-Lokt", ".300 Win Mag", "PSP", 150, 0.308, bc: 0.294, fps: 3290),
        load("Remington", "Core-Lokt", ".300 Win Mag", "PSP", 180, 0.308, bc: 0.383, fps: 2960),
        load("Nosler", "Trophy Grade", ".300 Win Mag", "AccuBond", 180, 0.308, bc: 0.507, fps: 2950),
        load("Winchester", "Super-X", ".270 WSM", "Power-Point", 130, 0.277, bc: 0.372, fps: 3275),
        load("Winchester", "Ballistic Silvertip", ".270 WSM", "Ballistic Silvertip", 130, 0.277, bc: 0.433, fps: 3275),
        load("Winchester", "Super-X", ".300 WSM", "Power-Point", 150, 0.308, bc: 0.294, fps: 3270),
        load("Winchester", "Ballistic Silvertip", ".300 WSM", "Ballistic Silvertip", 180, 0.308, bc: 0.507, fps: 3010),
        load("Federal", "Fusion", ".338 Win Mag", "Fusion SP", 225, 0.338, bc: 0.467, fps: 2775),
        load("Remington", "Core-Lokt", ".338 Win Mag", "PSP", 225, 0.338, bc: 0.435, fps: 2780),
    ]
}
