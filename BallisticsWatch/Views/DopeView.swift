import SwiftUI
import WatchKit

/// The main page: range on the Digital Crown, dial and BDC corrections.
struct DopeView: View {
    @Environment(WatchStore.self) private var store
    @Environment(WatchSession.self) private var session
    let profile: ProfileSnapshot
    /// Raw continuous crown position; the accelerator turns its motion into yards.
    @State private var crown: Double = 0
    @State private var accel = CrownAccelerator(value: 300)
    @State private var lastTick = 0.0
    @State private var showKeypad = false
    @State private var recording = false
    @State private var shotMessage: ShotMessage?

    var body: some View {
        let unit = store.rangeUnit
        let minDisplay = 10.0
        let maxDisplay = unit.display(store.maxRangeYd).rounded()
        let solution = BallisticSolver.solve(profile.shotParameters(conditions: session.conditions), ranges: [session.targetRangeYd])

        VStack(spacing: 3) {
            // Tap the range to type it; turn the Crown for 1-yard steps.
            Button { showKeypad = true } label: {
                HStack(alignment: .firstTextBaseline, spacing: 3) {
                    Text(unit.display(session.targetRangeYd).rounded().formatted())
                        .font(.system(size: 30, weight: .bold, design: .rounded).monospacedDigit())
                    Text(unit.abbreviation).font(.footnote.weight(.semibold)).foregroundStyle(.secondary)
                    Spacer()
                    Image(systemName: "number.square").font(.caption).foregroundStyle(.tint)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Target range \(Int(unit.display(session.targetRangeYd).rounded())) \(unit.abbreviation). Tap to enter.")

            if let pt = solution.points.first {
                let u = profile.adjustmentUnit
                let elev = pt.elevation(u), wind = pt.windage(u)
                let digits = u == .mrad ? 1 : 2
                CorrectionRow(label: "Elev", value: abs(elev), digits: digits, unit: u.shortLabel,
                              direction: elev >= 0 ? "Up" : "Down", clicks: Int((abs(elev) / profile.clickStep).rounded()), big: true)
                CorrectionRow(label: "Wind", value: abs(wind), digits: digits, unit: u.shortLabel,
                              direction: abs(wind) < 0.005 ? "" : (wind >= 0 ? "Right" : "Left"),
                              clicks: Int((abs(wind) / profile.clickStep).rounded()), big: false)
            } else {
                Text("Beyond computed range").font(.footnote).foregroundStyle(.secondary)
            }

            RecordShotRow(profile: profile, point: solution.points.first,
                          recording: recording, message: shotMessage, record: recordShot)
        }
        .padding(.horizontal, 4)
        .focusable()
        .digitalCrownRotation($crown, from: 0, through: 1000, sensitivity: .low,
                               isContinuous: true, isHapticFeedbackEnabled: false)
        .onChange(of: crown) { _, raw in
            let now = Date().timeIntervalSinceReferenceDate
            let v = accel.update(raw: raw, time: now, wrapSpan: 1000, range: minDisplay...maxDisplay).rounded()
            let yards = unit.toYards(v)
            guard abs(yards - session.targetRangeYd) > 0.01 else { return }
            session.targetRangeYd = yards
            // One tick per change, throttled so fast spins buzz rather than rattle.
            if now - lastTick > 0.05 { WKInterfaceDevice.current().play(.click); lastTick = now }
        }
        .onAppear { accel.reset(to: min(max(unit.display(session.targetRangeYd).rounded(), minDisplay), maxDisplay)) }
        .sheet(isPresented: $showKeypad) {
            RangeKeypad(unit: unit, minValue: minDisplay, maxValue: maxDisplay) { value in
                accel.reset(to: value)
                session.targetRangeYd = unit.toYards(value)
            }
        }
    }
}

extension DopeView {
    /// Pins the shot on the iPhone map: GPS here, the locked bearing, the dialed range.
    private func recordShot() {
        guard !recording else { return }
        recording = true
        shotMessage = nil
        Task {
            let result = await session.captureShot(profileName: profile.name)
            recording = false
            switch result {
            case .success(let draft):
                store.send(WatchShot(takenAt: .now, draft: draft))
                WKInterfaceDevice.current().play(.success)
                let unit = store.rangeUnit
                let range = Int(unit.display(draft.rangeYd).rounded())
                let bearing = Int(draft.bearingDeg.rounded()) % 360
                show(ShotMessage(text: "Shot saved · \(range) \(unit.abbreviation) at \(bearing)°", saved: true))
            case .failure(let error):
                WKInterfaceDevice.current().play(.failure)
                show(ShotMessage(text: error.message, saved: false))
            }
        }
    }

    private func show(_ message: ShotMessage) {
        shotMessage = message
        Task {
            try? await Task.sleep(for: .seconds(3))
            if shotMessage == message { shotMessage = nil }
        }
    }
}

private struct ShotMessage: Equatable {
    let id = UUID()
    let text: String
    let saved: Bool
}

/// The BDC hold and Record shot share one row so the page fits under the title on 41mm;
/// without a BDC line the button gets the row to itself. After a tap the row briefly
/// shows what happened instead.
private struct RecordShotRow: View {
    let profile: ProfileSnapshot
    let point: TrajectoryPoint?
    let recording: Bool
    let message: ShotMessage?
    let record: () -> Void

    var body: some View {
        if let message {
            HStack(spacing: 4) {
                Image(systemName: message.saved ? "mappin.circle.fill" : "exclamationmark.triangle.fill")
                    .foregroundStyle(message.saved ? .orange : .yellow)
                Text(message.text)
                    .font(.system(size: 12, weight: .semibold))
                    .lineLimit(2).minimumScaleFactor(0.7)
                Spacer(minLength: 0)
            }
            .frame(minHeight: 28)
            .accessibilityElement(children: .combine)
        } else if let point, profile.bdcReticle != .none {
            HStack(spacing: 4) {
                BDCLine(profile: profile, point: point).frame(maxWidth: .infinity, alignment: .leading)
                Button(action: record) {
                    Group {
                        if recording { ProgressView().frame(width: 14, height: 14) }
                        else { Image(systemName: "mappin.and.ellipse") }
                    }
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(.black)
                    .frame(width: 34, height: 34)
                    .background(.orange, in: Capsule())
                    .contentShape(Capsule())
                }
                .buttonStyle(.plain)
                .disabled(recording)
                .accessibilityLabel(recording ? "Getting GPS" : "Record shot")
            }
        } else {
            Button(action: record) {
                HStack(spacing: 4) {
                    if recording {
                        ProgressView().frame(width: 14, height: 14)
                        Text("Getting GPS…")
                    } else {
                        Image(systemName: "mappin.and.ellipse")
                        Text("Record shot")
                    }
                }
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(.black)
                .frame(maxWidth: .infinity, minHeight: 28)
                .background(.orange, in: Capsule())
                .contentShape(Capsule())
            }
            // Plain style: the default prominent button is too tall to fit the Dope page on 41mm.
            .buttonStyle(.plain)
            .disabled(recording)
        }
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
            .foregroundStyle(.tint)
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
        let reticle = profile.bdcReticle
        let hold = BDCHold.compute(correction: point.elevation(reticle.unit), unit: reticle.unit,
                                   marks: reticle.elevationMarks, scale: 1, rangeYd: point.rangeYd)
        if let hold {
            let miss = abs(hold.missInches) < 0.5 ? "" : " \(hold.missInches > 0 ? "↑" : "↓")\(abs(hold.missInches).formatted(.number.precision(.fractionLength(1))))″"
            // "hash" for "hashmark": the iPhone keeps the catalog's full name, the watch needs the room.
            let mark = hold.markName.replacingOccurrences(of: "hashmark", with: "hash")
            HStack(spacing: 4) {
                Image(systemName: "scope").font(.caption).foregroundStyle(.tint)
                Text(hold.beyondReticle ? "Past post — dial" : "\(mark)\(miss)")
                    .font(.system(size: 14, weight: .semibold))
                    .lineLimit(1).minimumScaleFactor(0.5)
                Spacer(minLength: 0)
                Text(reticle.firstFocalPlane ? "FFP" : "\(profile.bdcCalibratedPower.formatted())x")
                    .font(.system(size: 11)).foregroundStyle(.secondary)
            }
            .padding(.horizontal, 6)
            .frame(minHeight: 34)
            .background(.orange.opacity(0.15), in: Capsule())
        }
    }
}

/// Number pad for typing a range on a 41mm screen.
struct RangeKeypad: View {
    let unit: RangeUnitW
    let minValue: Double
    let maxValue: Double
    let onDone: (Double) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var entry = ""

    private var value: Double? { Double(entry) }
    private var valid: Bool { value.map { $0 >= minValue && $0 <= maxValue } ?? false }

    var body: some View {
        VStack(spacing: 2) {
            HStack(alignment: .firstTextBaseline, spacing: 3) {
                Text(entry.isEmpty ? "—" : entry)
                    .font(.system(size: 22, weight: .bold, design: .rounded).monospacedDigit())
                    .foregroundStyle(entry.isEmpty || valid ? .primary : Color.red)
                Text(unit.abbreviation).font(.caption2).foregroundStyle(.secondary)
                if let value, !valid {
                    Text(value > maxValue ? "max \(Int(maxValue))" : "min \(Int(minValue))")
                        .font(.system(size: 11, weight: .semibold)).foregroundStyle(.red)
                }
            }
            .frame(maxWidth: .infinity)
            Grid(horizontalSpacing: 4, verticalSpacing: 3) {
                ForEach([["1", "2", "3"], ["4", "5", "6"], ["7", "8", "9"]], id: \.self) { row in
                    GridRow { ForEach(row, id: \.self) { key($0) } }
                }
                GridRow {
                    Button { if !entry.isEmpty { entry.removeLast() } } label: {
                        Image(systemName: "delete.left").frame(maxWidth: .infinity, minHeight: 30, maxHeight: 30)
                    }
                    .accessibilityLabel("Delete")
                    key("0")
                    Button {
                        if let value, valid { onDone(value); dismiss() }
                    } label: {
                        Image(systemName: "checkmark").fontWeight(.bold).frame(maxWidth: .infinity, minHeight: 30, maxHeight: 30)
                    }
                    .tint(.orange)
                    .disabled(!valid)
                    .accessibilityLabel("Set range")
                }
            }
            .buttonStyle(.bordered)
            .buttonBorderShape(.roundedRectangle(radius: 8))
            .controlSize(.mini)
        }
        .padding(.horizontal, 2)
    }

    private func key(_ digit: String) -> some View {
        Button {
            if entry.count < 4 && !(entry.isEmpty && digit == "0") { entry += digit }
        } label: {
            Text(digit).font(.system(size: 18, weight: .semibold, design: .rounded))
                .frame(maxWidth: .infinity, minHeight: 30, maxHeight: 30)
        }
    }
}
