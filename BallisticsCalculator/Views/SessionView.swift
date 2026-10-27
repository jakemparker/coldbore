import SwiftData
import SwiftUI

struct SessionView: View {
    @Environment(SessionModel.self) private var session
    @Query(sort: \ShootingProfile.name) private var profiles: [ShootingProfile]
    @AppStorage("activeProfileID") private var activeProfileID = ""
    @AppStorage("rangeUnit") private var rangeUnit: RangeUnit = .yards

    @State private var showConditions = false
    @State private var showRangeCard = false
    @State private var showManualDirection = false

    private var activeProfile: ShootingProfile? {
        profiles.first { $0.id.uuidString == activeProfileID } ?? profiles.first
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    profileCard
                    if let profile = activeProfile, profile.isComplete {
                        SolutionCard(profile: profile)
                        RangeSelector()
                    }
                    CompassCard(showManualEntry: $showManualDirection)
                    RecordShotCard(profileName: activeProfile?.displayName ?? "")
                    ConditionsCard(showEditor: $showConditions)
                }
                .padding()
            }
            .background(Brand.background)
            .keyboardDoneButton()
            .navigationTitle("Shoot")
            .toolbar {
                if activeProfile?.isComplete == true {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button("Range Card", systemImage: "tablecells") { showRangeCard = true }
                    }
                }
            }
            .sheet(isPresented: $showConditions) { ConditionsEditor() }
            .sheet(isPresented: $showManualDirection) { ManualDirectionSheet() }
            .sheet(isPresented: $showRangeCard) {
                if let profile = activeProfile { RangeCardView(profile: profile) }
            }
        }
        .task { session.start() }
        .task(id: session.location.location != nil) {
            if session.location.location != nil, session.weather == nil {
                await session.refreshWeather()
            }
        }
        .onChange(of: session.location.heading) { session.trackHeadingIfUnlocked() }
        .onChange(of: activeProfile?.id) { activeProfile?.lastUsedAt = .now }
    }

    @ViewBuilder
    private var profileCard: some View {
        if profiles.isEmpty {
            Card {
                ContentUnavailableView(
                    "No Profiles",
                    systemImage: "rectangle.stack.badge.plus",
                    description: Text("Add a rifle, scope, and cartridge in Equipment, then combine them in Profiles.")
                )
            }
        } else {
            VStack(alignment: .leading, spacing: 12) {
                Menu {
                    ForEach(profiles) { profile in
                        Button {
                            activeProfileID = profile.id.uuidString
                        } label: {
                            if profile.id == activeProfile?.id {
                                Label(profile.displayName, systemImage: "checkmark")
                            } else {
                                Text(profile.displayName)
                            }
                        }
                    }
                } label: {
                    HStack(alignment: .center) {
                        VStack(alignment: .leading, spacing: 0) {
                            SectionLabel("Active profile", color: Brand.accent)
                            Text(activeProfile?.displayName ?? "Select a profile")
                                .font(.display(34, .bold, relativeTo: .title))
                                .foregroundStyle(Brand.ink)
                                .lineLimit(1).minimumScaleFactor(0.6)
                        }
                        Spacer()
                        Image(systemName: "chevron.up.chevron.down")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.secondary)
                    }
                }
                if let p = activeProfile {
                    Rectangle().fill(Brand.hairline).frame(height: 1)
                    VStack(alignment: .leading, spacing: 8) {
                        equipmentLine("figure.hunting", p.rifle?.displayName, p.rifle?.specSummary)
                        equipmentLine("scope", p.scope?.displayName, p.scope?.specSummary)
                        equipmentLine("circle.circle", p.cartridge?.displayName, p.cartridge?.specSummary)
                    }
                    Text("\(rangeUnit.display(p.zeroRangeYd).fmt(0)) \(rangeUnit.abbreviation) zero")
                        .font(.mono(12, .semibold))
                        .padding(.horizontal, 8).padding(.vertical, 3)
                        .background(Brand.tan, in: RoundedRectangle(cornerRadius: 2))
                        .foregroundStyle(Brand.ink)
                    if !p.isComplete {
                        Label("This profile is missing a rifle, scope, or cartridge.", systemImage: "exclamationmark.triangle")
                            .font(.footnote).foregroundStyle(Brand.accent)
                    }
                }
            }
            .padding(16)
            .padding(.top, 4)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Brand.surface)
            .overlay(alignment: .top) { Rectangle().fill(Brand.ink).frame(height: 5) }
            .clipShape(RoundedRectangle(cornerRadius: Brand.radius, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: Brand.radius, style: .continuous).strokeBorder(Brand.hairline))
        }
    }

    private func equipmentLine(_ icon: String, _ name: String?, _ detail: String?) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 10) {
            Image(systemName: icon).frame(width: 18).foregroundStyle(Brand.accent)
            VStack(alignment: .leading, spacing: 1) {
                Text(name ?? "Not set").font(.subheadline.weight(.medium)).foregroundStyle(Brand.ink)
                if let detail { Text(detail).font(.caption).foregroundStyle(.secondary) }
            }
        }
    }
}

// MARK: - Firing solution

struct SolutionCard: View {
    @Environment(SessionModel.self) private var session
    @AppStorage("rangeUnit") private var rangeUnit: RangeUnit = .yards
    let profile: ShootingProfile

    var body: some View {
        let unit = profile.scope?.adjustmentUnit ?? .mrad
        let click = profile.scope?.clickStep ?? 0.1
        let solution = session.solution(for: profile, ranges: [session.targetRangeYd])

        Card {
            if let solution, let pt = solution.points.first {
                let elev = pt.elevation(unit)
                let wind = pt.windage(unit)

                HStack(alignment: .top) {
                    correction(title: "Elevation", direction: elev >= 0 ? "Up" : "Down",
                               value: abs(elev), unit: unit, clicks: abs(elev) / click)
                    Divider()
                    correction(title: "Windage", direction: abs(wind) < unit.fromRadians(0.00005) ? "" : (wind >= 0 ? "Right" : "Left"),
                               value: abs(wind), unit: unit, clicks: abs(wind) / click)
                }

                if let scope = profile.scope, scope.bdcReticle != .none {
                    Divider()
                    BDCHoldSection(scope: scope, point: pt)
                }

                Divider()

                HStack {
                    StatTile(title: "Drop", value: "\(pt.dropIn.fmt(1))\"")
                    StatTile(title: "Drift", value: "\(pt.windageIn.fmt(1))\"")
                    StatTile(title: "Velocity", value: "\(pt.velocityFps.fmt(0))", detail: "fps")
                    StatTile(title: "Energy", value: "\(pt.energyFtLb.fmt(0))", detail: "ft·lb")
                    StatTile(title: "TOF", value: "\(pt.timeOfFlight.fmt(2))s")
                }

                warnings(solution: solution, point: pt, elevation: elev)
            } else {
                Text("Beyond the computed trajectory for this load.")
                    .foregroundStyle(.secondary)
            }
        }
    }

    private func correction(title: String, direction: String, value: Double, unit: AngularUnit, clicks: Double) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            SectionLabel(title)
            HStack(alignment: .firstTextBaseline, spacing: 5) {
                Text(value.fmt(unit == .mrad ? 1 : 2))
                    .font(.display(64, .bold, relativeTo: .largeTitle)).monospacedDigit()
                    .contentTransition(.numericText())
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
                Text(unit.shortLabel).font(.mono(14, .medium)).foregroundStyle(.secondary)
            }
            .padding(.vertical, -6)
            Text(direction.isEmpty ? "No hold" : "\(direction) \(Int(clicks.rounded())) click\(Int(clicks.rounded()) == 1 ? "" : "s")")
                .font(.mono(14, .semibold))
                .foregroundStyle(Brand.accent)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    @ViewBuilder
    private func warnings(solution: BallisticSolution, point: TrajectoryPoint, elevation: Double) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            if point.mach < 1.2 {
                Label(point.mach < 1 ? "Subsonic — accuracy may degrade" : "Approaching transonic (Mach \(point.mach.fmt(2)))",
                      systemImage: "waveform.path.ecg")
            }
            if let max = profile.scope?.maxElevation, max > 0, elevation > max {
                Label("Exceeds scope elevation travel (\(max.fmt(1)) \(profile.scope?.adjustmentUnit.shortLabel ?? ""))",
                      systemImage: "exclamationmark.triangle")
            }
            if let sg = solution.stabilityFactor, sg < 1.4 {
                Label("Marginal stability (Sg \(sg.fmt(2)))", systemImage: "tornado")
            }
        }
        .font(.caption)
        .foregroundStyle(Brand.accent)
    }
}

struct RangeSelector: View {
    @Environment(SessionModel.self) private var session
    @AppStorage("rangeUnit") private var rangeUnit: RangeUnit = .yards
    @AppStorage("maxRangeYd") private var maxRangeYd = 1500.0
    @FocusState private var editing: Bool
    @State private var typed = ""

    var body: some View {
        @Bindable var session = session
        let display = Binding(
            get: { rangeUnit.display(session.targetRangeYd).rounded() },
            set: { session.targetRangeYd = rangeUnit.toYards($0) }
        )
        let step = 25.0

        Card {
            HStack {
                SectionLabel("Target range")
                Spacer()
            }
            HStack(spacing: 16) {
                Button { display.wrappedValue = max(step, display.wrappedValue - step) } label: {
                    Image(systemName: "minus.square.fill").font(.system(size: 38)).foregroundStyle(Brand.ink)
                }
                Spacer()
                HStack(alignment: .firstTextBaseline, spacing: 4) {
                    // Text-backed so a tap starts from an empty field instead of
                    // inserting digits into the old value.
                    TextField(display.wrappedValue.fmt(0),
                              text: Binding(get: { editing ? typed : display.wrappedValue.fmt(0) },
                                            set: { typed = String($0.filter(\.isNumber).prefix(4)) }))
                        .keyboardType(.numberPad)
                        .focused($editing)
                        .multilineTextAlignment(.center)
                        .font(.display(54, .bold, relativeTo: .largeTitle)).monospacedDigit()
                        .frame(minWidth: 90)
                        .fixedSize()
                        .onChange(of: editing) { _, isEditing in
                            if isEditing {
                                typed = ""
                            } else if let value = Double(typed), value > 0 {
                                display.wrappedValue = value
                            }
                        }
                    Text(rangeUnit.abbreviation).font(.mono(14, .medium)).foregroundStyle(.secondary)
                }
                Spacer()
                Button { display.wrappedValue += step } label: {
                    Image(systemName: "plus.square.fill").font(.system(size: 38)).foregroundStyle(Brand.ink)
                }
            }
            let upper = max(rangeUnit.display(MaxRange.clamped(maxRangeYd)).rounded(), step * 2)
            Slider(value: display, in: step...upper, step: step)
        }
    }
}
