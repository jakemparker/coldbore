import SwiftUI

struct ConditionsCard: View {
    @Environment(SessionModel.self) private var session
    @Binding var showEditor: Bool

    var body: some View {
        let c = session.conditions
        let atm = c.atmosphere

        Card {
            HStack {
                Text("CONDITIONS").font(.caption2.weight(.semibold)).foregroundStyle(.secondary)
                Spacer()
                if session.isLoadingWeather {
                    ProgressView().controlSize(.small)
                } else {
                    Button("Refresh", systemImage: "arrow.clockwise") {
                        Task { await session.refreshWeather() }
                    }
                    .labelStyle(.iconOnly)
                }
                Button("Edit", systemImage: "slider.horizontal.3") { showEditor = true }
                    .labelStyle(.iconOnly)
            }

            Grid(alignment: .leading, horizontalSpacing: 12, verticalSpacing: 12) {
                GridRow {
                    StatTile(title: "Temp", value: "\(atm.temperatureF.fmt(0))°F")
                    StatTile(title: "Pressure", value: "\(atm.stationPressureInHg.fmt(2))", detail: "inHg station")
                    StatTile(title: "Humidity", value: "\(atm.humidityPercent.fmt(0))%")
                }
                GridRow {
                    StatTile(title: "Wind", value: "\(c.windSpeedMph.fmt(1)) mph",
                             detail: session.weather.map { "gust \($0.windGustMph.fmt(0))" })
                    StatTile(title: "From", value: "\(Int(c.windFromDeg.rounded()) % 360)° \(c.windFromDeg.compassPoint)")
                    StatTile(title: "Density Alt", value: "\(atm.densityAltitudeFt.fmt(0)) ft")
                }
                GridRow {
                    StatTile(title: "Incline", value: "\(c.lookAngleDeg.fmt(0))°")
                    StatTile(title: "Coriolis", value: c.applyCoriolis && c.latitude != nil ? "On" : "Off",
                             detail: c.latitude.map { "lat \($0.fmt(2))°" })
                    Color.clear.gridCellUnsizedAxes([.horizontal, .vertical])
                }
            }

            Group {
                if let error = session.weatherError {
                    Label(error, systemImage: "exclamationmark.triangle").foregroundStyle(.orange)
                } else if session.conditionsEditedManually {
                    Label("Manual conditions", systemImage: "hand.raised")
                } else if let w = session.weather {
                    Label("Live weather · \(w.fetchedAt.formatted(date: .omitted, time: .shortened))", systemImage: "cloud.sun")
                } else {
                    Label("Standard atmosphere — waiting for location", systemImage: "location.slash")
                }
            }
            .font(.caption)
            .foregroundStyle(.secondary)
        }
    }
}

struct ConditionsEditor: View {
    @Environment(SessionModel.self) private var session
    @Environment(\.dismiss) private var dismiss
    @State private var draft = ShootingConditions()

    var body: some View {
        NavigationStack {
            Form {
                Section("Atmosphere") {
                    NumberField(label: "Temperature", value: $draft.atmosphere.temperatureF, unit: "°F", precision: 1)
                    NumberField(label: "Station pressure", value: $draft.atmosphere.stationPressureInHg, unit: "inHg", precision: 2)
                    NumberField(label: "Humidity", value: $draft.atmosphere.humidityPercent, unit: "%", precision: 0)
                    LabeledContent("Density altitude", value: "\(draft.atmosphere.densityAltitudeFt.fmt(0)) ft")
                }
                Section {
                    NumberField(label: "Wind speed", value: $draft.windSpeedMph, unit: "mph", precision: 1)
                    NumberField(label: "Wind from (true)", value: $draft.windFromDeg, unit: "°", precision: 0)
                    Slider(value: $draft.windFromDeg, in: 0...359, step: 5)
                    LabeledContent("Relative to shot", value: "\(draft.windFromRelativeDeg.clockPosition) o'clock")
                } header: {
                    Text("Wind")
                } footer: {
                    Text("Forecast wind is measured 10 m above ground. Wind at your position and along the bullet's path is often lighter — adjust to what you observe.")
                }
                Section {
                    NumberField(label: "Incline angle", value: $draft.lookAngleDeg, unit: "°", precision: 0)
                    Toggle("Apply Coriolis effect", isOn: $draft.applyCoriolis)
                    OptionalNumberField(label: "Latitude", value: $draft.latitude, unit: "°")
                } header: {
                    Text("Shot")
                } footer: {
                    Text("Incline: positive for uphill, negative for downhill. Coriolis uses your latitude and the shot bearing.")
                }
                if session.weather != nil {
                    Section {
                        Button("Reset to Live Weather") {
                            if let w = session.weather, let loc = session.location.location {
                                session.apply(w, at: loc)
                                draft = session.conditions
                            }
                        }
                    }
                }
            }
            .keyboardDoneButton()
            .navigationTitle("Conditions")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Apply") {
                        if draft != session.conditions {
                            // Keep the live compass bearing; this sheet doesn't edit it.
                            draft.shotAzimuthDeg = session.conditions.shotAzimuthDeg
                            session.conditions = draft
                            session.conditionsEditedManually = true
                        }
                        dismiss()
                    }
                }
            }
            .onAppear { draft = session.conditions }
        }
    }
}
