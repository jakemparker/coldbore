import Foundation

/// A holdover reticle described by its published subtensions. Each entry is
/// data — unit, focal plane, mark positions and posts — so adding a reticle
/// doesn't need new drawing or hold code.
nonisolated struct BDCReticle: Hashable, Identifiable, Sendable {
    enum MarkStyle: Hashable, Sendable { case hash, dot, circle }

    struct Mark: Hashable, Sendable {
        let name: String
        /// Distance from center in the reticle's unit.
        let value: Double
        var style: MarkStyle = .hash
        /// Drawn half-width (hashes) or radius (dots/circles), in reticle units.
        var size: Double = 1
    }

    /// Stored identifier (persisted on scopes and synced to the watch).
    let rawValue: String
    let displayName: String
    let unit: AngularUnit
    /// First focal plane marks are true at every power; SFP marks only at the calibrated power.
    let firstFocalPlane: Bool
    /// Marks below center, starting with the crosshair at 0.
    let elevationMarks: [Mark]
    /// Marks to each side of center, starting with the crosshair at 0.
    let windageMarks: [Mark]
    /// Where the heavy posts begin, in reticle units (nil = none).
    var bottomPost: Double? = nil
    var sidePost: Double? = nil
    var topPost: Double? = nil
    /// Where the subtensions were published.
    var source: String = ""
    /// SFP power at which the marks are true when it isn't the scope's maximum (e.g. Bushnell R3 = 9x).
    var calibratedPower: Double? = nil

    var id: String { rawValue }

    init?(rawValue: String) {
        guard let match = BDCReticle.allCases.first(where: { $0.rawValue == rawValue }) else { return nil }
        self = match
    }

    init(rawValue: String, displayName: String, unit: AngularUnit, firstFocalPlane: Bool,
                 elevationMarks: [Mark], windageMarks: [Mark], bottomPost: Double? = nil,
                 sidePost: Double? = nil, topPost: Double? = nil, source: String = "", calibratedPower: Double? = nil) {
        self.rawValue = rawValue
        self.displayName = displayName
        self.unit = unit
        self.firstFocalPlane = firstFocalPlane
        self.elevationMarks = elevationMarks
        self.windageMarks = windageMarks
        self.bottomPost = bottomPost
        self.sidePost = sidePost
        self.topPost = topPost
        self.source = source
        self.calibratedPower = calibratedPower
    }

    static func == (a: BDCReticle, b: BDCReticle) -> Bool { a.rawValue == b.rawValue }
    func hash(into h: inout Hasher) { h.combine(rawValue) }

    /// Extent of the drawn reticle, in reticle units from center.
    var drawingExtent: Double {
        let marks = (elevationMarks + windageMarks).map(\.value)
        return ([bottomPost, sidePost, topPost].compactMap { $0 } + marks).max().map { $0 + 2 } ?? 10
    }

    // MARK: - Catalog

    static let none = BDCReticle(rawValue: "", displayName: "None (dial only)", unit: .moa, firstFocalPlane: false,
                                 elevationMarks: [], windageMarks: [])

    /// Vortex Dead-Hold BDC (MOA), SFP — Crossfire II, Diamondback, Viper HS BDC models.
    static let deadHoldMOA = BDCReticle(
        rawValue: "deadHoldBDC", displayName: "Vortex Dead-Hold BDC (MOA)", unit: .moa, firstFocalPlane: false,
        elevationMarks: [
            Mark(name: "Crosshair", value: 0),
            Mark(name: "1st hashmark", value: 1.5),
            Mark(name: "2nd hashmark", value: 4.5),
            Mark(name: "3rd hashmark", value: 7.5),
            Mark(name: "Top of bottom post", value: 11),
        ],
        windageMarks: [
            Mark(name: "Crosshair", value: 0),
            Mark(name: "1st hash", value: 2, size: 0.7),
            Mark(name: "2nd hash", value: 4, size: 0.7),
            Mark(name: "3rd hash", value: 6, size: 0.7),
            Mark(name: "Heavy bar edge", value: 8),
        ],
        bottomPost: 11, sidePost: 8, topPost: 8,
        source: "Vortex Dead-Hold BDC reticle manual"
    )

    static var allCases: [BDCReticle] { [.none, .deadHoldMOA] + additional }
}

/// Which reticle mark to put on the target for a given correction.
nonisolated struct BDCHold: Sendable {
    let markName: String
    /// Where the required correction falls on the reticle, in reticle units
    /// (what you'd read at the calibrated power). Used to draw the hold dot.
    let reticlePosition: Double
    /// Miss distance at the target if you hold exactly on the mark, in inches.
    /// Positive = impact high (or toward the wind for windage).
    let missInches: Double
    /// True when the correction is past the last mark on the reticle.
    let beyondReticle: Bool

    /// - Parameters:
    ///   - correction: true-angle correction needed in `unit` (positive = hold up / into the wind).
    ///   - scale: calibrated power ÷ current power (1 for FFP). Marks subtend `value × scale` at the current power.
    static func compute(correction: Double, unit: AngularUnit, marks: [BDCReticle.Mark], scale: Double, rangeYd: Double) -> BDCHold? {
        guard let last = marks.last else { return nil }
        let inchesPerUnit = (unit == .moa ? 1.047 : 3.6) * rangeYd / 100
        let slack = unit == .moa ? 1.5 : 0.45       // how far past the last mark we still hold it
        let needed = max(correction, 0)
        let position = needed / scale

        if position > last.value + slack {
            return BDCHold(markName: last.name, reticlePosition: position,
                           missInches: (last.value * scale - needed) * inchesPerUnit, beyondReticle: true)
        }
        // Hold center when that's within 1.5″ — a hunter won't use a hashmark for less.
        let nearest = abs(correction) * inchesPerUnit <= 1.5
            ? marks[0]
            : marks.min { abs($0.value - position) < abs($1.value - position) }!
        // Holding on a mark that subtends less than needed → impact lands below (negative).
        let miss = (nearest.value * scale - correction) * inchesPerUnit
        return BDCHold(markName: nearest.name, reticlePosition: position, missInches: miss, beyondReticle: false)
    }

    /// MOA convenience used by tests and older call sites.
    static func compute(correctionMOA: Double, marks: [BDCReticle.Mark], scale: Double, rangeYd: Double) -> BDCHold? {
        compute(correction: correctionMOA, unit: .moa, marks: marks, scale: scale, rangeYd: rangeYd)
    }
}

/// Parses "4-12x40" → (4, 12); "10x42" → (10, 10).
nonisolated func parseMagnification(_ text: String) -> (min: Double, max: Double)? {
    let power = text.lowercased().split(separator: "x").first.map(String.init) ?? ""
    let parts = power.split(separator: "-").compactMap { Double($0.trimmingCharacters(in: .whitespaces)) }
    guard let first = parts.first else { return nil }
    return (first, parts.last ?? first)
}
