import SwiftUI

/// Full dope table for the active profile under current conditions.
struct RangeCardView: View {
    @Environment(SessionModel.self) private var session
    @Environment(\.dismiss) private var dismiss
    @AppStorage("rangeUnit") private var rangeUnit: RangeUnit = .yards
    @AppStorage("maxRangeYd") private var maxRangeYd = 1500.0
    @State private var stepDisplay = 50.0

    let profile: ShootingProfile

    var body: some View {
        let unit = profile.scope?.adjustmentUnit ?? .mrad
        let click = profile.scope?.clickValue ?? 0.1
        let maxDisplay = rangeUnit.display(maxRangeYd)
        let ranges = stride(from: stepDisplay, through: maxDisplay, by: stepDisplay).map { rangeUnit.toYards($0) }
        let solution = session.solution(for: profile, ranges: ranges)

        NavigationStack {
            List {
                Section {
                    Picker("Step", selection: $stepDisplay) {
                        Text("25").tag(25.0)
                        Text("50").tag(50.0)
                        Text("100").tag(100.0)
                    }
                    .pickerStyle(.segmented)
                } footer: {
                    Text("\(profile.displayName) · \(session.conditions.atmosphere.temperatureF.fmt(0))°F · DA \(session.conditions.atmosphere.densityAltitudeFt.fmt(0)) ft · wind \(session.conditions.windSpeedMph.fmt(0)) mph from \(session.conditions.windFromRelativeDeg.clockPosition)")
                }

                Section {
                    header(unit: unit)
                    ForEach(solution?.points ?? []) { pt in
                        let elev = pt.elevation(unit)
                        let wind = pt.windage(unit)
                        VStack(alignment: .leading, spacing: 4) {
                            HStack {
                                Text(rangeUnit.display(pt.rangeYd).fmt(0)).bold().frame(width: 52, alignment: .leading)
                                VStack(alignment: .trailing, spacing: 0) {
                                    Text(elev.fmt(unit == .mrad ? 1 : 2))
                                    Text("\(Int((elev / click).rounded()))c").font(.caption2).foregroundStyle(.secondary)
                                }.frame(maxWidth: .infinity, alignment: .trailing)
                                VStack(alignment: .trailing, spacing: 0) {
                                    Text("\(wind >= 0 ? "R" : "L") \(abs(wind).fmt(unit == .mrad ? 1 : 2))")
                                    Text("\(Int((abs(wind) / click).rounded()))c").font(.caption2).foregroundStyle(.secondary)
                                }.frame(maxWidth: .infinity, alignment: .trailing)
                                Text(pt.velocityFps.fmt(0)).frame(maxWidth: .infinity, alignment: .trailing)
                                    .foregroundStyle(pt.mach < 1.1 ? .orange : .primary)
                                Text(pt.energyFtLb.fmt(0)).frame(maxWidth: .infinity, alignment: .trailing)
                            }
                            .font(.callout.monospacedDigit())
                            if let scope = profile.scope,
                               let hold = BDCHoldPair(scope: scope, point: pt, power: scope.bdcCalibratedPower) {
                                Label("Hold: \(hold.compact)", systemImage: "scope")
                                    .font(.caption).foregroundStyle(.orange)
                            }
                        }
                    }
                }
            }
            .navigationTitle("Range Card")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } }
            }
        }
    }

    private func header(unit: AngularUnit) -> some View {
        HStack {
            Text(rangeUnit.abbreviation).frame(width: 52, alignment: .leading)
            Text("Elev \(unit.shortLabel)").frame(maxWidth: .infinity, alignment: .trailing)
            Text("Wind \(unit.shortLabel)").frame(maxWidth: .infinity, alignment: .trailing)
            Text("fps").frame(maxWidth: .infinity, alignment: .trailing)
            Text("ft·lb").frame(maxWidth: .infinity, alignment: .trailing)
        }
        .font(.caption.weight(.semibold))
        .foregroundStyle(.secondary)
    }
}
