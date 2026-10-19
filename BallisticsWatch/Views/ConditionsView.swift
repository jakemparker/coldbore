import SwiftUI

struct ConditionsView: View {
    @Environment(WatchSession.self) private var session

    var body: some View {
        let a = session.conditions.atmosphere
        ScrollView {
            VStack(alignment: .leading, spacing: 6) {
                Grid(alignment: .leading, horizontalSpacing: 10, verticalSpacing: 6) {
                    GridRow {
                        Stat("Temp", "\(a.temperatureF.formatted(.number.precision(.fractionLength(0))))°F")
                        Stat("Humidity", "\(a.humidityPercent.formatted(.number.precision(.fractionLength(0))))%")
                    }
                    GridRow {
                        Stat("Pressure", a.stationPressureInHg.formatted(.number.precision(.fractionLength(2))))
                        Stat("Density alt", "\(a.densityAltitudeFt.formatted(.number.precision(.fractionLength(0)))) ft")
                    }
                    GridRow {
                        Stat("Wind", "\(session.conditions.windSpeedMph.formatted(.number.precision(.fractionLength(0)))) mph")
                        Stat("From", "\(Int(session.conditions.windFromDeg.rounded()) % 360)° \(session.conditions.windFromDeg.compassPoint)")
                    }
                }
                Group {
                    if session.loadingWeather {
                        Text("Updating…")
                    } else if let err = session.weatherError {
                        Label(err, systemImage: "exclamationmark.triangle").foregroundStyle(.orange)
                    } else if let w = session.weather {
                        Text("Live · \(w.fetchedAt.formatted(date: .omitted, time: .shortened))")
                    } else {
                        Text("Standard atmosphere")
                    }
                }
                .font(.caption2).foregroundStyle(.secondary)
                Button {
                    Task { await session.refreshWeather() }
                } label: {
                    Label("Refresh", systemImage: "arrow.clockwise").frame(maxWidth: .infinity)
                }
                .controlSize(.small)
                Text("Elite Ballistics \(AppVersion.display)")
                    .font(.system(size: 10)).foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity)
            }
            .padding(.horizontal, 4)
        }
    }
}

private struct Stat: View {
    let title: String
    let value: String
    init(_ title: String, _ value: String) { self.title = title; self.value = value }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(title.uppercased()).font(.system(size: 9, weight: .semibold)).foregroundStyle(.secondary)
            Text(value).font(.system(size: 15, weight: .semibold, design: .rounded).monospacedDigit())
                .lineLimit(1).minimumScaleFactor(0.7)
        }
    }
}
