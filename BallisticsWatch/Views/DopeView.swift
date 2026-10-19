import SwiftUI

/// The main page: range on the Digital Crown, dial and BDC corrections.
struct DopeView: View {
    @Environment(WatchStore.self) private var store
    @Environment(WatchSession.self) private var session
    let profile: ProfileSnapshot
    @State private var crown: Double = 300

    var body: some View {
        let unit = store.rangeUnit
        let step = 25.0
        let maxDisplay = unit.display(store.maxRangeYd).rounded()
        let solution = BallisticSolver.solve(profile.shotParameters(conditions: session.conditions), ranges: [session.targetRangeYd])

        VStack(spacing: 3) {
            HStack(alignment: .firstTextBaseline, spacing: 3) {
                Text(unit.display(session.targetRangeYd).rounded().formatted())
                    .font(.system(size: 30, weight: .bold, design: .rounded).monospacedDigit())
                    .contentTransition(.numericText())
                Text(unit.abbreviation).font(.footnote.weight(.semibold)).foregroundStyle(.secondary)
                Spacer()
                Image(systemName: "digitalcrown.horizontal.arrow.counterclockwise.fill")
                    .font(.caption2).foregroundStyle(.secondary)
            }

            if let pt = solution.points.first {
                let u = profile.adjustmentUnit
                let elev = pt.elevation(u), wind = pt.windage(u)
                let digits = u == .mrad ? 1 : 2
                CorrectionRow(label: "ELEV", value: abs(elev), digits: digits, unit: u.shortLabel,
                              direction: elev >= 0 ? "UP" : "DOWN", clicks: Int((abs(elev) / profile.clickStep).rounded()), big: true)
                CorrectionRow(label: "WIND", value: abs(wind), digits: digits, unit: u.shortLabel,
                              direction: abs(wind) < 0.005 ? "" : (wind >= 0 ? "RIGHT" : "LEFT"),
                              clicks: Int((abs(wind) / profile.clickStep).rounded()), big: false)
                if profile.bdcReticle != .none {
                    BDCLine(profile: profile, point: pt)
                }
            } else {
                Text("Beyond computed range").font(.footnote).foregroundStyle(.secondary)
            }
        }
        .padding(.horizontal, 4)
        .focusable()
        .digitalCrownRotation($crown, from: step, through: maxDisplay, by: step, sensitivity: .medium,
                               isContinuous: false, isHapticFeedbackEnabled: true)
        .onChange(of: crown) { _, v in session.targetRangeYd = unit.toYards(v) }
        .onAppear { crown = min(max(unit.display(session.targetRangeYd).rounded(), step), maxDisplay) }
    }
}

private struct CorrectionRow: View {
    let label: String
    let value: Double
    let digits: Int
    let unit: String
    let direction: String
    let clicks: Int
    let big: Bool

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 4) {
            Text(label).font(.system(size: 10, weight: .semibold)).foregroundStyle(.secondary).frame(width: 30, alignment: .leading)
            Text(value.formatted(.number.precision(.fractionLength(digits))))
                .font(.system(size: big ? 30 : 20, weight: .bold, design: .rounded).monospacedDigit())
                .lineLimit(1).minimumScaleFactor(0.6)
            Text(unit).font(.caption2).foregroundStyle(.secondary)
            Spacer(minLength: 0)
        }
        Text(direction.isEmpty ? "No hold" : "\(direction) · \(clicks) click\(clicks == 1 ? "" : "s")")
            .font(.system(size: big ? 14 : 12, weight: .semibold))
            .foregroundStyle(.orange)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.leading, 34)
            .padding(.top, -4)
    }
}

/// One-line BDC hold at the reticle's calibrated power.
private struct BDCLine: View {
    let profile: ProfileSnapshot
    let point: TrajectoryPoint

    var body: some View {
        let marks = profile.bdcReticle.elevationMarks
        let hold = BDCHold.compute(correctionMOA: point.elevation(.moa), marks: marks, scale: 1, rangeYd: point.rangeYd)
        if let hold {
            let miss = abs(hold.missInches) < 0.5 ? "" : " \(hold.missInches > 0 ? "↑" : "↓")\(abs(hold.missInches).formatted(.number.precision(.fractionLength(1))))″"
            HStack(spacing: 4) {
                Image(systemName: "scope").font(.caption2).foregroundStyle(.orange)
                Text(hold.beyondReticle ? "Past post — dial" : "\(hold.markName)\(miss)")
                    .font(.system(size: 12, weight: .semibold))
                    .lineLimit(1).minimumScaleFactor(0.7)
                Spacer(minLength: 0)
                Text("\(profile.bdcCalibratedPower.formatted())x").font(.system(size: 10)).foregroundStyle(.secondary)
            }
            .padding(.horizontal, 6).padding(.vertical, 3)
            .background(.orange.opacity(0.15), in: Capsule())
        }
    }
}
