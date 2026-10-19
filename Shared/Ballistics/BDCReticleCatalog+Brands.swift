import Foundation

/// Inches-at-100-yards → MOA, for manufacturers that publish holds in inches.
nonisolated private func moa(inchesAt100 v: Double) -> Double { (v / 1.047).rounded(toPlaces: 2) }

nonisolated extension BDCReticle {
    static var otherBrands: [BDCReticle] {
        [burrisBallisticPlexE1, burrisBallisticPlex, nikonBDCFFP, bushnellDOAQBR, sigBDC1,
         trijiconHunterHolds308, trijiconHunterHolds223, trijiconMOAPrecisionHunter]
    }

    // MARK: Burris

    /// Fullfield E1 (2-7x35, 3-9x40, 3-9x50, 4.5-14x42). SFP, true at highest power.
    static let burrisBallisticPlexE1 = BDCReticle(
        rawValue: "burrisBallisticPlexE1", displayName: "Burris Ballistic Plex E1", unit: .moa, firstFocalPlane: false,
        elevationMarks: [
            Mark(name: "Crosshair", value: 0),
            Mark(name: "1st hold line", value: 1.6, size: 1.2),
            Mark(name: "2nd hold line", value: 4.3, size: 1.5),
            Mark(name: "3rd hold line", value: 7.2, size: 1.8),
            Mark(name: "4th hold line", value: 10.5, size: 2.1),
        ],
        windageMarks: [Mark(name: "Crosshair", value: 0)],
        source: "https://www.burrisoptics.com/sites/default/files/content/files/2022-07/ffe1_userguide.pdf"
    )

    /// Original Ballistic Plex (Fullfield II etc.). Published as inches of drop at 200–500 yd; converted to MOA.
    static let burrisBallisticPlex = BDCReticle(
        rawValue: "burrisBallisticPlex", displayName: "Burris Ballistic Plex", unit: .moa, firstFocalPlane: false,
        elevationMarks: [
            Mark(name: "Crosshair", value: 0),
            Mark(name: "1st hold line", value: 1.48, size: 1.2),
            Mark(name: "2nd hold line", value: 4.30, size: 1.5),
            Mark(name: "3rd hold line", value: 7.19, size: 1.8),
            Mark(name: "4th hold line", value: 10.56, size: 2.1),
        ],
        windageMarks: [Mark(name: "Crosshair", value: 0)],
        source: "Burris Ballistic Plex guide (MidwayUSA-hosted): 3.1/13.5/30.1/55.3 in at 200/300/400/500 yd"
    )

    // MARK: Nikon

    /// ProStaff 5 FFP and Monarch 3 FFP models. Circles at 2/4.5/7/11 in at 100 yd, post at 15 in.
    static let nikonBDCFFP = BDCReticle(
        rawValue: "nikonBDCFFP", displayName: "Nikon BDC (FFP models)", unit: .moa, firstFocalPlane: true,
        elevationMarks: [
            Mark(name: "Crosshair", value: 0),
            Mark(name: "1st circle", value: moa(inchesAt100: 2.0), style: .circle, size: moa(inchesAt100: 0.75)),
            Mark(name: "2nd circle", value: moa(inchesAt100: 4.5), style: .circle, size: moa(inchesAt100: 0.75)),
            Mark(name: "3rd circle", value: moa(inchesAt100: 7.0), style: .circle, size: moa(inchesAt100: 0.75)),
            Mark(name: "4th circle", value: moa(inchesAt100: 11.0), style: .circle, size: moa(inchesAt100: 0.75)),
        ],
        windageMarks: [Mark(name: "Crosshair", value: 0)],
        bottomPost: moa(inchesAt100: 15.0),
        source: "https://cdn-1.nikon-cdn.com/pdf/sportoptics/riflescopes/PROSTAFF%205%20First%20Focal%20Plane.pdf"
    )

    // MARK: Bushnell

    /// R3 4-12x40 / 6-18x50. SFP, true at 9x on both models.
    static let bushnellDOAQBR = BDCReticle(
        rawValue: "bushnellDOAQBR", displayName: "Bushnell DOA-QBR", unit: .moa, firstFocalPlane: false,
        elevationMarks: [
            Mark(name: "Crosshair", value: 0),
            Mark(name: "1st dot", value: 1.4, style: .dot, size: 0.5),
            Mark(name: "2nd dot", value: 3.4, style: .dot, size: 0.5),
            Mark(name: "3rd dot", value: 6.2, style: .dot, size: 0.5),
            Mark(name: "4th dot", value: 9.6, style: .dot, size: 0.5),
            Mark(name: "Top of bottom post", value: 13.92),
        ],
        windageMarks: [Mark(name: "Crosshair", value: 0)],
        bottomPost: 13.92, sidePost: 3.47, topPost: 3.47,
        source: "Bushnell R3 DOA-QBR manual (p.6)",
        calibratedPower: 9
    )

    // MARK: Sig Sauer

    /// Whiskey4 SFP BDC1 models. SFP, true at max power.
    static let sigBDC1 = BDCReticle(
        rawValue: "sigBDC1", displayName: "SIG BDC1 (Whiskey4)", unit: .moa, firstFocalPlane: false,
        elevationMarks: [
            Mark(name: "Crosshair", value: 0),
            Mark(name: "1st hashmark", value: 1.5),
            Mark(name: "2nd hashmark", value: 3.75),
            Mark(name: "3rd hashmark", value: 6.5),
            Mark(name: "4th hashmark", value: 9.5),
            Mark(name: "Top of bottom post", value: 14.5),
        ],
        windageMarks: [
            Mark(name: "Crosshair", value: 0),
            Mark(name: "1st hash", value: 2, size: 0.7),
            Mark(name: "2nd hash", value: 4, size: 0.7),
            Mark(name: "3rd hash", value: 6, size: 0.7),
            Mark(name: "4th hash", value: 8, size: 0.7),
            Mark(name: "Heavy bar edge", value: 10),
        ],
        bottomPost: 14.5, sidePost: 10, topPost: 10,
        source: "https://www.sigsauer.com/media/sigsauer/resources/OPERATORS_MANUAL_WHISKEY4_7404528-01_REV01_WEB_FILE.pdf"
    )

    // MARK: Trijicon

    /// Credo HX 1-6x24 BDC Hunter Holds (.308). SFP, true at 6x.
    static let trijiconHunterHolds308 = BDCReticle(
        rawValue: "trijiconHunterHolds308", displayName: "Trijicon BDC Hunter Holds (.308)", unit: .moa, firstFocalPlane: false,
        elevationMarks: [Mark(name: "Crosshair", value: 0)] + [3.2, 7.1, 11.8, 17.6, 24.7, 33.3, 43.5].enumerated().map {
            Mark(name: "Hold \($0.offset + 1)", value: $0.element, size: 2.5)
        },
        windageMarks: [
            Mark(name: "Crosshair", value: 0),
            Mark(name: "5 MOA hash", value: 5, size: 1.5),
            Mark(name: "10 MOA hash", value: 10, size: 1.5),
            Mark(name: "Heavy bar edge", value: 15),
        ],
        bottomPost: 55.3, sidePost: 15,
        source: "https://www.trijicon.com/uploads/product-uploads/product-downloads/CredoHX_BDC_Hunter_Holds_-_LED_Dot_.308_Reticle_2900019_2900017_.pdf"
    )

    /// Credo HX 1-6x24 BDC Hunter Holds (.223). SFP, true at 6x.
    static let trijiconHunterHolds223 = BDCReticle(
        rawValue: "trijiconHunterHolds223", displayName: "Trijicon BDC Hunter Holds (.223)", unit: .moa, firstFocalPlane: false,
        elevationMarks: [Mark(name: "Crosshair", value: 0)] + [2.8, 6.7, 11.7, 18.2, 27.0].enumerated().map {
            Mark(name: "Hold \($0.offset + 1)", value: $0.element, size: 2.5)
        },
        windageMarks: [
            Mark(name: "Crosshair", value: 0),
            Mark(name: "5 MOA hash", value: 5, size: 1.5),
            Mark(name: "10 MOA hash", value: 10, size: 1.5),
            Mark(name: "Heavy bar edge", value: 15),
        ],
        bottomPost: 37.9, sidePost: 15,
        source: "Trijicon Credo HX reticle measurements (.223 Hunter Holds)"
    )

    /// Credo 3-9x40 MOA Precision Hunter. SFP, true at 9x. Hashes every 2 MOA.
    static let trijiconMOAPrecisionHunter = BDCReticle(
        rawValue: "trijiconMOAPrecisionHunter", displayName: "Trijicon MOA Precision Hunter", unit: .moa, firstFocalPlane: false,
        elevationMarks: graduated(every: 2, through: 38, unit: .moa, size: 0.8, majorEvery: 10, majorSize: 1.6),
        windageMarks: graduated(every: 2, through: 18, unit: .moa, size: 0.6, majorEvery: 10, majorSize: 1.2),
        bottomPost: 40, sidePost: 20,
        source: "https://www.trijicon.com/uploads/product-uploads/product-downloads/Credo_MOA_Precision_Hunter_Reticle_2900039_2900040.pdf"
    )
}
