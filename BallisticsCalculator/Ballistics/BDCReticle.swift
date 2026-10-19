import Foundation

/// Holdover reticles with fixed aiming marks. Subtensions are in MOA at the
/// calibrated magnification (second focal plane).
nonisolated enum BDCReticle: String, CaseIterable, Identifiable, Sendable {
    case none = ""
    case deadHoldMOA = "deadHoldBDC"

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .none: "None (dial only)"
        case .deadHoldMOA: "Vortex Dead-Hold BDC (MOA)"
        }
    }

    struct Mark: Sendable {
        let name: String
        let moa: Double
    }

    /// Marks below the crosshair, from the Vortex Dead-Hold BDC reticle manual.
    var elevationMarks: [Mark] {
        switch self {
        case .none: []
        case .deadHoldMOA: [
            Mark(name: "Crosshair", moa: 0),
            Mark(name: "1st hashmark", moa: 1.5),
            Mark(name: "2nd hashmark", moa: 4.5),
            Mark(name: "3rd hashmark", moa: 7.5),
            Mark(name: "Top of bottom post", moa: 11),
        ]
        }
    }

    /// Marks along the horizontal stadia (each side).
    var windageMarks: [Mark] {
        switch self {
        case .none: []
        case .deadHoldMOA: [
            Mark(name: "Crosshair", moa: 0),
            Mark(name: "1st hash", moa: 2),
            Mark(name: "2nd hash", moa: 4),
            Mark(name: "3rd hash", moa: 6),
            Mark(name: "Heavy bar edge", moa: 8),
        ]
        }
    }
}

/// Which reticle mark to put on the target for a given correction.
nonisolated struct BDCHold: Sendable {
    let markName: String
    /// Where the required correction falls on the reticle, in reticle MOA
    /// (what you'd read at the calibrated power). Used to draw the hold dot.
    let reticlePosition: Double
    /// Miss distance at the target if you hold exactly on the mark, in inches.
    /// Positive = impact high (or toward the wind for windage).
    let missInches: Double
    /// True when the correction is past the last mark on the reticle.
    let beyondReticle: Bool

    /// - Parameters:
    ///   - correctionMOA: true-angle correction needed (positive = hold up / into the wind).
    ///   - scale: calibrated power ÷ current power. Marks subtend `moa × scale` at the current power.
    static func compute(correctionMOA: Double, marks: [BDCReticle.Mark], scale: Double, rangeYd: Double) -> BDCHold? {
        guard let last = marks.last else { return nil }
        let inchesPerMOA = 1.047 * rangeYd / 100
        let needed = max(correctionMOA, 0)
        let position = needed / scale

        // Allow holding the last mark when it's only a little short; beyond that, dial.
        if position > last.moa + 1.5 {
            return BDCHold(markName: last.name, reticlePosition: position,
                           missInches: (last.moa * scale - needed) * inchesPerMOA, beyondReticle: true)
        }
        // Hold center when that's within 1.5″ — a hunter won't use a hashmark for less.
        let nearest = abs(correctionMOA) * inchesPerMOA <= 1.5
            ? marks[0]
            : marks.min { abs($0.moa - position) < abs($1.moa - position) }!
        // Holding on a mark that subtends less than needed → impact lands below (negative).
        let miss = (nearest.moa * scale - correctionMOA) * inchesPerMOA
        return BDCHold(markName: nearest.name, reticlePosition: position, missInches: miss, beyondReticle: false)
    }
}

/// Parses "4-12x40" → (4, 12); "10x42" → (10, 10).
nonisolated func parseMagnification(_ text: String) -> (min: Double, max: Double)? {
    let power = text.lowercased().split(separator: "x").first.map(String.init) ?? ""
    let parts = power.split(separator: "-").compactMap { Double($0.trimmingCharacters(in: .whitespaces)) }
    guard let first = parts.first else { return nil }
    return (first, parts.last ?? first)
}
