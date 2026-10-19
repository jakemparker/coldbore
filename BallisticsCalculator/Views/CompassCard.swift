import SwiftUI

struct CompassCard: View {
    @Environment(SessionModel.self) private var session
    @Binding var showManualEntry: Bool

    var body: some View {
        let c = session.conditions
        let rel = c.windFromRelativeDeg
        let cross = c.windSpeedMph * sin(rel * .pi / 180)
        let head = c.windSpeedMph * cos(rel * .pi / 180)

        Card {
            HStack {
                SectionLabel("Shot Direction")
                Spacer()
                if session.directionLocked {
                    Label("Locked", systemImage: "lock.fill").font(.caption.weight(.semibold)).foregroundStyle(Brand.accent)
                } else if session.location.heading != nil {
                    Label("Live", systemImage: "location.north.line.fill").font(.caption.weight(.semibold)).foregroundStyle(.green)
                }
            }

            HStack(spacing: 20) {
                CompassRose(
                    shotAzimuth: c.shotAzimuthDeg,
                    windFromRelative: rel,
                    windSpeed: c.windSpeedMph,
                    liveHeading: session.directionLocked ? session.location.heading : nil
                )
                .frame(width: 150, height: 150)

                VStack(alignment: .leading, spacing: 8) {
                    VStack(alignment: .leading, spacing: 0) {
                        Text("\(Int(c.shotAzimuthDeg.rounded()) % 360)° \(c.shotAzimuthDeg.compassPoint)")
                            .font(.display(34, .bold, relativeTo: .title)).monospacedDigit()
                        Text(session.location.isTrueNorth || !session.location.headingAvailable ? "true bearing" : "magnetic bearing")
                            .font(.caption2).foregroundStyle(.secondary)
                    }
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Wind from \(rel.clockPosition) o'clock")
                            .font(.subheadline.weight(.semibold))
                        Text("\(abs(cross).fmt(1)) mph \(cross >= 0 ? "from right" : "from left")")
                        Text("\(abs(head).fmt(1)) mph \(head >= 0 ? "headwind" : "tailwind")")
                    }
                    .font(.caption)
                }
                Spacer(minLength: 0)
            }

            HStack {
                if session.location.headingAvailable {
                    Button {
                        if session.directionLocked {
                            session.directionLocked = false
                            session.trackHeadingIfUnlocked()
                        } else {
                            session.lockShotDirection()
                        }
                    } label: {
                        Label(session.directionLocked ? "UNLOCK" : "LOCK TO COMPASS",
                              systemImage: session.directionLocked ? "lock.open" : "location.north.circle")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(Brand.ink)
                    .foregroundStyle(Brand.surface)
                    .buttonBorderShape(.roundedRectangle(radius: 3))
                    .font(.display(18, .semibold, relativeTo: .body))
                    .disabled(session.location.heading == nil && !session.directionLocked)
                }
                Button {
                    showManualEntry = true
                } label: {
                    Label("ENTER BEARING", systemImage: "dial.medium").frame(maxWidth: .infinity)
                }
                .buttonStyle(OutlineButtonStyle())
                .font(.display(18, .semibold, relativeTo: .body))
            }

            if !session.location.headingAvailable {
                Text("Compass isn't available on this device — enter the bearing manually.")
                    .font(.caption).foregroundStyle(.secondary)
            } else if !session.directionLocked {
                Text("Point the top of your phone at the target, then tap Lock.")
                    .font(.caption).foregroundStyle(.secondary)
            }
        }
    }
}

/// Rose rotated so the line of fire points up; wind arrow drawn relative to it.
struct CompassRose: View {
    let shotAzimuth: Double
    let windFromRelative: Double
    let windSpeed: Double
    var liveHeading: Double?

    var body: some View {
        GeometryReader { geo in
            let size = min(geo.size.width, geo.size.height)
            let r = size / 2

            ZStack {
                Circle().fill(.background.tertiary)
                Circle().stroke(.secondary.opacity(0.4), lineWidth: 1)

                // Tick marks + cardinal letters rotate with the world.
                ZStack {
                    ForEach(0..<72, id: \.self) { i in
                        Rectangle()
                            .fill(.secondary.opacity(i % 18 == 0 ? 0.9 : 0.4))
                            .frame(width: 1, height: i % 6 == 0 ? 8 : 4)
                            .offset(y: -r + (i % 6 == 0 ? 4 : 2))
                            .rotationEffect(.degrees(Double(i) * 5))
                    }
                    ForEach(Array(["N", "E", "S", "W"].enumerated()), id: \.offset) { i, letter in
                        Text(letter)
                            .font(.caption2.bold())
                            .foregroundStyle(letter == "N" ? .red : .secondary)
                            .rotationEffect(.degrees(shotAzimuth - Double(i) * 90))
                            .offset(y: -r + 18)
                            .rotationEffect(.degrees(Double(i) * 90))
                    }
                }
                .rotationEffect(.degrees(-shotAzimuth))

                // Live compass heading when direction is locked.
                if let liveHeading {
                    Capsule().fill(.green)
                        .frame(width: 3, height: 12)
                        .offset(y: -r + 6)
                        .rotationEffect(.degrees(liveHeading - shotAzimuth))
                }

                // Line of fire.
                Image(systemName: "arrowtriangle.up.fill")
                    .font(.system(size: 14))
                    .foregroundStyle(Brand.accent)
                    .offset(y: -r * 0.55)
                Rectangle().fill(Brand.accent).frame(width: 2, height: r * 0.5).offset(y: -r * 0.25)
                Circle().fill(Brand.accent).frame(width: 8, height: 8)

                // Wind: arrow starts at the rim on the "from" side, points inward.
                if windSpeed > 0.1 {
                    WindArrow()
                        .stroke(.cyan, style: StrokeStyle(lineWidth: 3, lineCap: .round, lineJoin: .round))
                        .frame(width: 14, height: r * 0.55)
                        .offset(y: -r * 0.55)
                        .rotationEffect(.degrees(windFromRelative))
                }
            }
            .frame(width: size, height: size)
            .frame(width: geo.size.width, height: geo.size.height)
            .animation(.easeOut(duration: 0.2), value: shotAzimuth)
        }
    }
}

/// Arrow pointing downward (toward the center when placed at the top of the rose).
nonisolated private struct WindArrow: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: rect.midX, y: rect.minY))
        p.addLine(to: CGPoint(x: rect.midX, y: rect.maxY))
        p.move(to: CGPoint(x: rect.minX, y: rect.maxY - rect.width * 0.6))
        p.addLine(to: CGPoint(x: rect.midX, y: rect.maxY))
        p.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY - rect.width * 0.6))
        return p
    }
}

struct ManualDirectionSheet: View {
    @Environment(SessionModel.self) private var session
    @Environment(\.dismiss) private var dismiss
    @State private var bearing = 0.0

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    CompassRose(shotAzimuth: bearing,
                                windFromRelative: (session.conditions.windFromDeg - bearing).normalizedDegrees,
                                windSpeed: session.conditions.windSpeedMph)
                        .frame(height: 200)
                        .frame(maxWidth: .infinity)
                        .listRowBackground(Color.clear)
                }
                Section("Bearing to target (true)") {
                    NumberField(label: "Bearing", value: $bearing, unit: "°", precision: 0)
                    Slider(value: $bearing, in: 0...359, step: 1)
                    Picker("Quick set", selection: $bearing) {
                        ForEach([0.0, 45, 90, 135, 180, 225, 270, 315], id: \.self) { deg in
                            Text(deg.compassPoint).tag(deg)
                        }
                    }
                    .pickerStyle(.segmented)
                }
            }
            .keyboardDoneButton()
            .navigationTitle("Shot Direction")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Set") {
                        session.conditions.shotAzimuthDeg = bearing.normalizedDegrees
                        session.directionLocked = true
                        dismiss()
                    }
                }
            }
            .onAppear { bearing = session.conditions.shotAzimuthDeg.rounded() }
        }
        .presentationDetents([.large])
    }
}
