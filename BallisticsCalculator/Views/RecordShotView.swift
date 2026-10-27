import MapKit
import SwiftData
import SwiftUI

/// Shoot-screen card: one tap captures position, bearing and range for a shot pin.
struct RecordShotCard: View {
    @Environment(SessionModel.self) private var session
    @AppStorage("rangeUnit") private var rangeUnit: RangeUnit = .yards
    @Query(sort: \Hunt.startedAt, order: .reverse) private var hunts: [Hunt]
    let profileName: String

    @State private var draft: ShotDraft?

    private var currentHunt: Hunt? {
        guard let h = hunts.first, Date.now.timeIntervalSince(h.lastShotAt) < Hunt.continuation else { return nil }
        return h
    }

    var body: some View {
        Card {
            HStack {
                SectionLabel("Shot log")
                Spacer()
                if let hunt = currentHunt, let count = hunt.shots?.count, count > 0 {
                    Button {
                        session.selectedTab = .map
                    } label: {
                        Text("\(count) shot\(count == 1 ? "" : "s") this hunt")
                            .font(.caption.weight(.semibold))
                    }
                    .tint(Brand.accent)
                }
            }

            Button {
                draft = session.shotDraft(profileName: profileName)
            } label: {
                HStack(spacing: 10) {
                    Image(systemName: "mappin.and.ellipse").font(.system(size: 22, weight: .medium))
                    Text("Record shot").font(.display(19, .semibold, relativeTo: .body))
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 6)
            }
            .buttonStyle(.borderedProminent)
            .tint(Brand.accent)
            .buttonBorderShape(.roundedRectangle(radius: 3))
            .disabled(session.recordShotBlocker != nil)

            Text(session.recordShotBlocker ?? caption)
                .font(.caption).foregroundStyle(.secondary)
        }
        .sheet(item: $draft) { draft in
            RecordShotSheet(draft: draft)
        }
    }

    private var caption: String {
        let range = "\(rangeUnit.display(session.targetRangeYd).fmt(0)) \(rangeUnit.abbreviation)"
        let bearing = session.conditions.shotAzimuthDeg
        return "Drops a pin \(range) away at \(Int(bearing.rounded()) % 360)° \(bearing.compassPoint) from where you're standing."
    }
}

extension ShotDraft: Identifiable {
    var id: String { "\(shooter.latitude),\(shooter.longitude),\(bearingDeg),\(rangeYd)" }
}

/// Confirms a shot before saving: map preview, outcome and notes.
struct RecordShotSheet: View {
    @Environment(SessionModel.self) private var session
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @AppStorage("rangeUnit") private var rangeUnit: RangeUnit = .yards
    let draft: ShotDraft

    @State private var outcome: ShotOutcome = .unsure
    @State private var notes = ""

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Map(initialPosition: .rect(ShotGeometry.rect(shooter: draft.shooter, target: draft.target,
                                                                 radiusM: draft.searchRadiusM))) {
                        ShotOverlay(shooter: draft.shooter, target: draft.target,
                                    radiusM: draft.searchRadiusM, highlighted: true)
                    }
                    .mapStyle(.hybrid)
                    .frame(height: 220)
                    .listRowInsets(EdgeInsets())
                }

                Section {
                    LabeledContent("Distance", value: distanceText)
                    LabeledContent("Bearing", value: "\(Int(draft.bearingDeg.rounded()) % 360)° \(draft.bearingDeg.compassPoint)")
                    LabeledContent("Search radius", value: "about \(yards(draft.searchRadiusM))")
                    if !draft.bearingIsTrue {
                        Label("Compass is on magnetic north, so the pin may be off by your area's declination.",
                              systemImage: "exclamationmark.triangle")
                            .font(.footnote).foregroundStyle(Brand.accent)
                    }
                }

                Section("Result") {
                    Picker("Result", selection: $outcome) {
                        ForEach([ShotOutcome.unsure, .hit, .miss]) { Text($0.label).tag($0) }
                    }
                    .pickerStyle(.segmented)
                    TextField("Notes (e.g. buck quartering away, hair at the stand)", text: $notes, axis: .vertical)
                        .lineLimit(2...4)
                }
            }
            .navigationTitle("Record shot")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { save() }.fontWeight(.semibold)
                }
            }
        }
        .presentationDetents([.large])
    }

    private var distanceText: String {
        let los = "\(rangeUnit.display(draft.rangeYd).fmt(0)) \(rangeUnit.abbreviation)"
        guard abs(draft.lookAngleDeg) >= 1 else { return los }
        let ground = rangeUnit.display(draft.groundDistanceM / Geodesy.metersPerYard).fmt(0)
        let slope = draft.lookAngleDeg > 0 ? "uphill" : "downhill"
        return "\(los) (\(ground) on the ground, \(Int(abs(draft.lookAngleDeg).rounded()))° \(slope))"
    }

    private func yards(_ meters: Double) -> String {
        "\(rangeUnit.display(meters / Geodesy.metersPerYard).fmt(0)) \(rangeUnit.abbreviation)"
    }

    private func save() {
        let shot = ShotLog.record(draft, outcome: outcome, notes: notes.trimmingCharacters(in: .whitespacesAndNewlines),
                                  in: context)
        try? context.save()
        UINotificationFeedbackGenerator().notificationOccurred(.success)
        session.focusedShotID = shot.id
        session.selectedTab = .map
        dismiss()
    }
}

/// Shooter dot, line of fire, search circle and pin for one shot.
struct ShotOverlay: MapContent {
    let shooter: GeoPoint
    let target: GeoPoint
    let radiusM: Double
    var highlighted = false
    var label = ""
    /// Map selection tag for the pin.
    var tagID = UUID()

    var body: some MapContent {
        MapPolyline(coordinates: [shooter.coordinate, target.coordinate])
            .stroke(Brand.accent.opacity(highlighted ? 0.9 : 0.5),
                    style: StrokeStyle(lineWidth: highlighted ? 2.5 : 1.5, dash: [6, 4]))
        MapCircle(center: target.coordinate, radius: radiusM)
            .foregroundStyle(Brand.accent.opacity(highlighted ? 0.22 : 0.12))
            .stroke(Brand.accent.opacity(highlighted ? 0.9 : 0.5), lineWidth: 1.5)
        Annotation("Shooter", coordinate: shooter.coordinate, anchor: .center) {
            Circle().fill(.white).frame(width: 12, height: 12)
                .overlay(Circle().strokeBorder(Brand.ink, lineWidth: 3))
        }
        .annotationTitles(.hidden)
        // Centered crosshair rather than a balloon marker, so the exact spot
        // and the search circle around it stay visible.
        Annotation(label, coordinate: target.coordinate, anchor: .center) {
            Image(systemName: "scope")
                .font(.system(size: highlighted ? 14 : 11, weight: .bold))
                .foregroundStyle(.white)
                .padding(3)
                .background(highlighted ? Brand.accent : Color.gray, in: Circle())
                .overlay(Circle().strokeBorder(.white, lineWidth: 2))
                .shadow(radius: 2)
        }
        .tag(tagID)
    }
}

enum ShotGeometry {
    /// A map rect that fits the shooter, the pin and its search circle, with margin.
    static func rect(shooter: GeoPoint, target: GeoPoint, radiusM: Double) -> MKMapRect {
        rect(points: [shooter, target], padM: radiusM)
    }

    static func rect(points: [GeoPoint], padM: Double) -> MKMapRect {
        let mapPoints = points.map { MKMapPoint($0.coordinate) }
        var r = mapPoints.reduce(MKMapRect.null) { $0.union(MKMapRect(origin: $1, size: MKMapSize(width: 0, height: 0))) }
        let lat = points.first?.latitude ?? 0
        let pad = max(padM, 40) * MKMapPointsPerMeterAtLatitude(lat) * 2.2
        r = r.insetBy(dx: -pad, dy: -pad)
        return r
    }
}

extension GeoPoint {
    var coordinate: CLLocationCoordinate2D { CLLocationCoordinate2D(latitude: latitude, longitude: longitude) }
}
