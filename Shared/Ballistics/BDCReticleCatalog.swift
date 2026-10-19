import Foundation

/// Additional published reticles. Values are read from manufacturer reticle
/// subtension sheets/manuals (URLs in each entry's `source`). Where a sheet
/// doesn't give a value (e.g. absolute wind-dot offsets), it's left out rather
/// than estimated.
nonisolated extension BDCReticle {
    static var additional: [BDCReticle] {
        [arBDC3, arBDC2, ebr2cMOA, ebr2cMRAD, booneCrockett, impact29MOA] + otherBrands
    }

    /// Evenly spaced graduated marks, e.g. every 2 MOA from 2 to 36.
    static func graduated(every step: Double, through end: Double, unit: AngularUnit, size: Double = 0.8,
                          majorEvery: Double? = nil, majorSize: Double? = nil) -> [Mark] {
        let label = unit == .moa ? "MOA" : "mil"
        var marks = [Mark(name: "Crosshair", value: 0)]
        var v = step
        while v <= end + 1e-9 {
            let isMajor = majorEvery.map { (v / $0).rounded() * $0 == v } ?? false
            let text = v == v.rounded() ? String(Int(v)) : String(format: "%.1f", v)
            marks.append(Mark(name: "\(text) \(label) mark", value: v, size: isMajor ? (majorSize ?? size * 1.6) : size))
            v = (v + step).rounded(toPlaces: 3)
        }
        return marks
    }

    // MARK: Vortex

    /// Strike Eagle 1-8x24 / 1-6x24 (SE-1824-2, SE-1624-2). SFP, true at highest power.
    static let arBDC3 = BDCReticle(
        rawValue: "vortexARBDC3", displayName: "Vortex AR-BDC3 (MOA)", unit: .moa, firstFocalPlane: false,
        elevationMarks: [
            Mark(name: "Crosshair", value: 0),
            Mark(name: "1st hold bar", value: 2.4, size: 2.8),
            Mark(name: "2nd hold bar", value: 5.6, size: 2.6),
            Mark(name: "3rd hold bar", value: 9.5, size: 2.4),
            Mark(name: "4th hold bar", value: 14.6, size: 2.2),
            Mark(name: "Bottom of stadia", value: 17.1, size: 0.6),
        ],
        windageMarks: [Mark(name: "Crosshair", value: 0)],
        source: "https://vortexoptics.widen.net/view/pdf/gdifzxajtm/VTX_SE-1824-2_AR-BDC3_MOA_RS_I_RI_ST.pdf"
    )

    /// Previous-generation Strike Eagle 1-8x24 (SE-1824-1). SFP, true at highest power.
    static let arBDC2 = BDCReticle(
        rawValue: "vortexARBDC2", displayName: "Vortex AR-BDC2 (MOA)", unit: .moa, firstFocalPlane: false,
        elevationMarks: [
            Mark(name: "Crosshair", value: 0),
            Mark(name: "1st hold bar", value: 2.4, size: 1.8),
            Mark(name: "2nd hold bar", value: 5.6, size: 2.6),
            Mark(name: "3rd hold bar", value: 9.5, size: 3.5),
            Mark(name: "4th hold bar", value: 14.6, size: 4.5),
            Mark(name: "Top of bottom post", value: 18),
        ],
        windageMarks: [Mark(name: "Crosshair", value: 0)],
        bottomPost: 18,
        source: "Vortex Strike Eagle AR-BDC2 reticle manual"
    )

    /// Viper PST Gen I / Diamondback Tactical FFP. Drop lines every 2 MOA, posts at 37–38.
    static let ebr2cMOA = BDCReticle(
        rawValue: "vortexEBR2CMOA", displayName: "Vortex EBR-2C (MOA, FFP)", unit: .moa, firstFocalPlane: true,
        elevationMarks: graduated(every: 2, through: 36, unit: .moa, size: 1, majorEvery: 4, majorSize: 2),
        windageMarks: graduated(every: 2, through: 32, unit: .moa, size: 0.8, majorEvery: 8, majorSize: 1.4),
        bottomPost: 38, sidePost: 37,
        source: "Vortex Diamondback Tactical EBR-2C MOA reticle manual (M-00209-0)"
    )

    /// Viper PST Gen I FFP. Drop lines every 1 mil to 10, wind hashes every 0.5 mil to 8.5.
    static let ebr2cMRAD = BDCReticle(
        rawValue: "vortexEBR2CMRAD", displayName: "Vortex EBR-2C (MRAD, FFP)", unit: .mrad, firstFocalPlane: true,
        elevationMarks: graduated(every: 1, through: 10, unit: .mrad, size: 0.3),
        windageMarks: graduated(every: 0.5, through: 8.5, unit: .mrad, size: 0.15, majorEvery: 1, majorSize: 0.25),
        bottomPost: 11, sidePost: 9,
        source: "https://vortexoptics.widen.net/view/pdf/8pdbxaivzj/VTX_PST-43128_EBR-2C_MRAD_RS_I_RI_ST.pdf"
    )

    // MARK: Leupold

    /// VX-3HD / VX-5HD / VX-6HD. SFP, true at highest power.
    static let booneCrockett = BDCReticle(
        rawValue: "leupoldBooneCrockett", displayName: "Leupold Boone & Crockett", unit: .moa, firstFocalPlane: false,
        elevationMarks: [
            Mark(name: "Crosshair", value: 0),
            Mark(name: "1st hold bar", value: 2.2, size: 2.2),
            Mark(name: "2nd hold bar", value: 4.8, size: 3.0),
            Mark(name: "3rd hold mark", value: 6.3, size: 0.8),
            Mark(name: "Top of bottom post", value: 7.8),
        ],
        windageMarks: [Mark(name: "Crosshair", value: 0)],
        bottomPost: 7.8,
        source: "https://www.leupold.com/media/manuals/boone_crockett.pdf"
    )

    /// VX-5HD 3-15x44, VX-3i LRP. 1 MOA hashes to 29 below center, 1 MOA wind hashes to 12.
    static let impact29MOA = BDCReticle(
        rawValue: "leupoldImpact29MOA", displayName: "Leupold Impact-29 MOA", unit: .moa, firstFocalPlane: false,
        elevationMarks: graduated(every: 1, through: 29, unit: .moa, size: 0.5, majorEvery: 4, majorSize: 1),
        windageMarks: graduated(every: 1, through: 12, unit: .moa, size: 0.4, majorEvery: 4, majorSize: 0.8),
        bottomPost: 29,
        source: "https://www.leupold.com/media/manuals/impact_29_moa.pdf"
    )

    /// Has elevation holds the UI can use (vs. wind-only or dial-only reticles).
    var hasWindageMarks: Bool { windageMarks.count > 1 }
}

nonisolated extension Double {
    func rounded(toPlaces p: Int) -> Double {
        let m = pow(10, Double(p))
        return (self * m).rounded() / m
    }
}
