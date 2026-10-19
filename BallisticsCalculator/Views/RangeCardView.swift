import SwiftUI
import UIKit

/// Full dope table for the active profile under current conditions.
struct RangeCardView: View {
    @Environment(SessionModel.self) private var session
    @Environment(\.dismiss) private var dismiss
    @AppStorage("rangeUnit") private var rangeUnit: RangeUnit = .yards
    @AppStorage("maxRangeYd") private var maxRangeYd = 1500.0
    @State private var stepDisplay = 50.0
    @State private var shareItem: ShareItem?

    let profile: ShootingProfile

    private var card: RangeCardData {
        let maxDisplay = rangeUnit.display(MaxRange.clamped(maxRangeYd))
        let ranges = stride(from: stepDisplay, through: maxDisplay, by: stepDisplay).map { rangeUnit.toYards($0) }
        return RangeCardData(profile: profile, conditions: session.conditions, rangeUnit: rangeUnit,
                             points: session.solution(for: profile, ranges: ranges)?.points ?? [])
    }

    var body: some View {
        let card = card

        NavigationStack {
            VStack(spacing: 0) {
                VStack(alignment: .leading, spacing: 8) {
                    Picker("Step", selection: $stepDisplay) {
                        Text("25").tag(25.0)
                        Text("50").tag(50.0)
                        Text("100").tag(100.0)
                    }
                    .pickerStyle(.segmented)
                    Text(card.conditionsSummary)
                        .font(.caption).foregroundStyle(.secondary)
                }
                .padding(.horizontal)
                .padding(.bottom, 8)

                ScrollView {
                    // Pinned section header keeps the column titles visible while scrolling.
                    LazyVStack(spacing: 0, pinnedViews: [.sectionHeaders]) {
                        Section {
                            ForEach(Array(card.points.enumerated()), id: \.element.id) { index, pt in
                                RangeCardRow(card: card, point: pt)
                                    .padding(.horizontal)
                                    .padding(.vertical, 8)
                                    .background(index.isMultiple(of: 2) ? Color.clear : Color(.secondarySystemBackground))
                            }
                        } header: {
                            RangeCardHeader(card: card)
                                .padding(.horizontal)
                                .padding(.vertical, 8)
                                .background(.bar)
                                .overlay(alignment: .bottom) { Divider() }
                        }
                    }
                }
            }
            .navigationTitle("Range Card")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Menu {
                        Button("Share as Image", systemImage: "photo") {
                            shareItem = RangeCardExporter.image(card).map(ShareItem.init)
                        }
                        Button("Share as PDF", systemImage: "doc.richtext") {
                            shareItem = RangeCardExporter.pdf(card).map(ShareItem.init)
                        }
                        Button("Share as Text", systemImage: "text.alignleft") {
                            shareItem = ShareItem(RangeCardExporter.text(card))
                        }
                    } label: {
                        Label("Share", systemImage: "square.and.arrow.up")
                    }
                    .disabled(card.points.isEmpty)
                }
                ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } }
            }
            .sheet(item: $shareItem) { item in
                ActivityView(items: [item.payload])
                    .presentationDetents([.medium, .large])
                    .ignoresSafeArea()
            }
        }
    }
}

// MARK: - Shared table pieces (screen + export)

/// Everything a range card needs, captured once so the screen and exports agree.
struct RangeCardData {
    let profile: ShootingProfile
    let conditions: ShootingConditions
    let rangeUnit: RangeUnit
    let points: [TrajectoryPoint]
    var createdAt = Date()

    var unit: AngularUnit { profile.scope?.adjustmentUnit ?? .mrad }
    var click: Double { profile.scope?.clickStep ?? 0.1 }
    var digits: Int { unit == .mrad ? 1 : 2 }

    var conditionsSummary: String {
        let atm = conditions.atmosphere
        return "\(profile.displayName) · \(atm.temperatureF.fmt(0))°F · DA \(atm.densityAltitudeFt.fmt(0)) ft · "
            + "wind \(conditions.windSpeedMph.fmt(0)) mph from \(conditions.windFromRelativeDeg.clockPosition)"
    }

    func clicks(_ value: Double) -> Int { Int((abs(value) / click).rounded()) }

    /// "40 clicks ↑" — negative elevation (inside the zero) means dial down.
    func elevationClicks(_ value: Double) -> String {
        let n = clicks(value)
        return n == 0 ? "0 clicks" : "\(n) click\(n == 1 ? "" : "s") \(value >= 0 ? "↑" : "↓")"
    }

    func windClicks(_ value: Double) -> String {
        let n = clicks(value)
        return "\(n) click\(n == 1 ? "" : "s")"
    }
}

struct RangeCardHeader: View {
    let card: RangeCardData

    var body: some View {
        HStack {
            Text(card.rangeUnit.abbreviation).frame(width: 52, alignment: .leading)
            Text("Elev \(card.unit.shortLabel)").frame(maxWidth: .infinity, alignment: .trailing)
            Text("Wind \(card.unit.shortLabel)").frame(maxWidth: .infinity, alignment: .trailing)
            Text("fps").frame(maxWidth: .infinity, alignment: .trailing)
            Text("ft·lb").frame(maxWidth: .infinity, alignment: .trailing)
        }
        .font(.caption.weight(.semibold))
        .foregroundStyle(.secondary)
    }
}

struct RangeCardRow: View {
    let card: RangeCardData
    let point: TrajectoryPoint

    var body: some View {
        let elev = point.elevation(card.unit)
        let wind = point.windage(card.unit)
        HStack {
            Text(card.rangeUnit.display(point.rangeYd).fmt(0)).bold().frame(width: 52, alignment: .leading)
            VStack(alignment: .trailing, spacing: 0) {
                Text(elev.fmt(card.digits))
                Text(card.elevationClicks(elev)).font(.caption2).foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, alignment: .trailing)
            VStack(alignment: .trailing, spacing: 0) {
                Text("\(wind >= 0 ? "R" : "L") \(abs(wind).fmt(card.digits))")
                Text(card.windClicks(wind)).font(.caption2).foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, alignment: .trailing)
            Text(point.velocityFps.fmt(0))
                .frame(maxWidth: .infinity, alignment: .trailing)
                .foregroundStyle(point.mach < 1.1 ? Brand.accent : Color.primary)
            Text(point.energyFtLb.fmt(0)).frame(maxWidth: .infinity, alignment: .trailing)
        }
        .font(.callout.monospacedDigit())
    }
}

// MARK: - Export

/// Printable, light-mode version of the card used for image and PDF exports.
struct RangeCardExportView: View {
    let card: RangeCardData

    var body: some View {
        let p = card.profile
        let c = card.conditions
        let atm = c.atmosphere

        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .firstTextBaseline) {
                Text("Range Card").font(.title.bold())
                Spacer()
                Text("Elite Ballistics").font(.subheadline.weight(.semibold)).foregroundStyle(Brand.accent)
            }

            VStack(alignment: .leading, spacing: 3) {
                Text(p.displayName).font(.headline)
                if let r = p.rifle { Text("Rifle: \(r.displayName) — \(r.specSummary)") }
                if let s = p.scope { Text("Scope: \(s.displayName) — \(s.specSummary)") }
                if let a = p.cartridge { Text("Ammo: \(a.displayName) — \(a.specSummary)") }
                Text("Zero: \(card.rangeUnit.display(p.zeroRangeYd).fmt(0)) \(card.rangeUnit.abbreviation)"
                     + (p.measuredMuzzleVelocityFps.map { " · measured MV \($0.fmt(0)) fps" } ?? ""))
            }
            .font(.caption)

            VStack(alignment: .leading, spacing: 3) {
                Text("Conditions").font(.caption.weight(.semibold))
                Text("\(atm.temperatureF.fmt(0))°F · \(atm.stationPressureInHg.fmt(2)) inHg station · \(atm.humidityPercent.fmt(0))% RH · DA \(atm.densityAltitudeFt.fmt(0)) ft")
                Text("Wind \(c.windSpeedMph.fmt(1)) mph from \(Int(c.windFromDeg.rounded()) % 360)° (\(c.windFromRelativeDeg.clockPosition) o'clock) · shot bearing \(Int(c.shotAzimuthDeg.rounded()) % 360)° \(c.shotAzimuthDeg.compassPoint)"
                     + (abs(c.lookAngleDeg) > 0.5 ? " · incline \(c.lookAngleDeg.fmt(0))°" : ""))
                Text(card.createdAt.formatted(date: .abbreviated, time: .shortened))
            }
            .font(.caption)
            .foregroundStyle(.secondary)

            VStack(spacing: 0) {
                RangeCardHeader(card: card)
                    .padding(.horizontal, 10).padding(.vertical, 6)
                    .background(Color(white: 0.9))
                ForEach(Array(card.points.enumerated()), id: \.element.id) { index, pt in
                    RangeCardRow(card: card, point: pt)
                        .padding(.horizontal, 10).padding(.vertical, 5)
                        .background(index.isMultiple(of: 2) ? Color.white : Color(white: 0.96))
                }
            }
            .overlay(RoundedRectangle(cornerRadius: 6).stroke(Color(white: 0.8)))
            .clipShape(RoundedRectangle(cornerRadius: 6))

            Text("Clicks at \(card.click.formatted()) \(card.unit.shortLabel) per click. ↑/↓ is the elevation dial direction; L/R is the windage dial direction. Verify on paper before shooting game.")
                .font(.caption2).foregroundStyle(.secondary)
        }
        .padding(28)
        .frame(width: 612)
        .background(Color.white)
        .environment(\.colorScheme, .light)
    }
}

enum RangeCardExporter {
    private static func fileURL(_ card: RangeCardData, ext: String) -> URL {
        let date = card.createdAt.formatted(.iso8601.year().month().day())
        let name = "Range Card - \(card.profile.displayName) - \(date)"
            .replacingOccurrences(of: "/", with: "-")
            .replacingOccurrences(of: "″", with: "in")
            .replacingOccurrences(of: "\"", with: "in")
        return FileManager.default.temporaryDirectory.appendingPathComponent(name).appendingPathExtension(ext)
    }

    static func image(_ card: RangeCardData) -> URL? {
        let renderer = ImageRenderer(content: RangeCardExportView(card: card))
        renderer.scale = 3
        guard let data = renderer.uiImage?.pngData() else { return nil }
        let url = fileURL(card, ext: "png")
        return (try? data.write(to: url)) != nil ? url : nil
    }

    static func pdf(_ card: RangeCardData) -> URL? {
        let url = fileURL(card, ext: "pdf")
        let renderer = ImageRenderer(content: RangeCardExportView(card: card))
        var ok = false
        renderer.render { size, draw in
            var box = CGRect(origin: .zero, size: size)
            guard let ctx = CGContext(url as CFURL, mediaBox: &box, nil) else { return }
            ctx.beginPDFPage(nil)
            draw(ctx)
            ctx.endPDFPage()
            ctx.closePDF()
            ok = true
        }
        return ok ? url : nil
    }

    static func text(_ card: RangeCardData) -> String {
        let p = card.profile
        let u = card.unit.shortLabel
        func pad(_ s: String, _ n: Int) -> String { String(repeating: " ", count: max(0, n - s.count)) + s }

        var lines = ["RANGE CARD — \(p.displayName)"]
        if let r = p.rifle { lines.append("Rifle: \(r.displayName) (\(r.specSummary))") }
        if let s = p.scope { lines.append("Scope: \(s.displayName) (\(s.specSummary))") }
        if let a = p.cartridge { lines.append("Ammo: \(a.displayName) (\(a.specSummary))") }
        lines.append("Zero: \(card.rangeUnit.display(p.zeroRangeYd).fmt(0)) \(card.rangeUnit.abbreviation)")
        lines.append(card.conditionsSummary)
        lines.append(card.createdAt.formatted(date: .abbreviated, time: .shortened))
        lines.append("")
        lines.append(pad(card.rangeUnit.abbreviation, 5) + pad("Elev \(u)", 22) + pad("Wind \(u)", 20) + pad("fps", 7) + pad("ft·lb", 7))
        for pt in card.points {
            let e = pt.elevation(card.unit), w = pt.windage(card.unit)
            lines.append(
                pad(card.rangeUnit.display(pt.rangeYd).fmt(0), 5)
                + pad("\(e.fmt(card.digits)) (\(card.elevationClicks(e)))", 22)
                + pad("\(w >= 0 ? "R" : "L") \(abs(w).fmt(card.digits)) (\(card.windClicks(w)))", 20)
                + pad(pt.velocityFps.fmt(0), 7)
                + pad(pt.energyFtLb.fmt(0), 7)
            )
        }
        lines.append("")
        lines.append("Sent from Elite Ballistics")
        return lines.joined(separator: "\n")
    }
}

// MARK: - Share sheet

struct ShareItem: Identifiable {
    let id = UUID()
    let payload: Any
    init(_ payload: Any) { self.payload = payload }
}

/// UIKit share sheet: AirDrop, Messages, Mail, Files, print, and more.
struct ActivityView: UIViewControllerRepresentable {
    let items: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }

    func updateUIViewController(_ controller: UIActivityViewController, context: Context) {}
}
