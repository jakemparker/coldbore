import MapKit
import SwiftData
import SwiftUI

/// Map of recorded shots for one hunt, with a walk-to card for the selected pin.
struct ShotMapView: View {
    @Environment(SessionModel.self) private var session
    @Environment(\.modelContext) private var context
    @Query(sort: \Hunt.startedAt, order: .reverse) private var hunts: [Hunt]
    @AppStorage("shotMapSatellite") private var satellite = true

    @State private var selectedHuntID: UUID?
    @State private var selectedShotID: UUID?
    @State private var position: MapCameraPosition = .automatic
    @State private var showHunts = false

    private var hunt: Hunt? { hunts.first { $0.id == selectedHuntID } ?? hunts.first }
    private var shots: [RecordedShot] { hunt?.sortedShots ?? [] }
    private var selectedShot: RecordedShot? { shots.first { $0.id == selectedShotID } }

    private struct Pin: Identifiable {
        let id: String
        let number: Int
        let shot: RecordedShot
    }

    private var pins: [Pin] {
        shots.enumerated().map { Pin(id: $1.id.uuidString, number: $0 + 1, shot: $1) }
    }

    var body: some View {
        NavigationStack {
            Map(position: $position, selection: $selectedShotID) {
                UserAnnotation()
                ForEach(pins) { pin in
                    ShotOverlay(shooter: pin.shot.shooter, target: pin.shot.target, radiusM: pin.shot.searchRadiusM,
                                highlighted: selectedShotID == nil || selectedShotID == pin.shot.id,
                                label: "Shot \(pin.number)", tagID: pin.shot.id)
                }
            }
            .mapStyle(satellite ? .hybrid(elevation: .realistic) : .standard(elevation: .realistic))
            .mapControls {
                MapUserLocationButton()
                MapCompass()
                MapScaleView()
            }
            .overlay {
                if shots.isEmpty {
                    ContentUnavailableView("No shots yet", systemImage: "mappin.slash",
                                           description: Text("Tap Record shot on the Shoot tab after you fire. The pin lands at the range and bearing you shot."))
                        .padding(24)
                        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12))
                        .padding(32)
                }
            }
            .safeAreaInset(edge: .bottom) {
                if let shot = selectedShot, let index = shots.firstIndex(where: { $0.id == shot.id }) {
                    ShotDetailPanel(shot: shot, number: index + 1) { delete(shot) }
                        .padding(.horizontal, 12).padding(.bottom, 8)
                } else if !shots.isEmpty {
                    ShotStrip(shots: shots) { select($0) }
                        .padding(.bottom, 8)
                }
            }
            .navigationTitle(hunt?.displayName ?? "Map")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Hunts", systemImage: "list.bullet") { showHunts = true }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button(satellite ? "Standard map" : "Satellite",
                           systemImage: satellite ? "map" : "globe.americas.fill") { satellite.toggle() }
                }
            }
            .sheet(isPresented: $showHunts) {
                HuntListView(selectedHuntID: Binding(get: { hunt?.id }, set: { id in
                    selectedHuntID = id
                    selectedShotID = nil
                    fitAll()
                }))
            }
        }
        .task {
            session.start()
            // Moving the camera before MapKit's first load finishes leaves the
            // annotations undrawn, so the initial framing waits a beat.
            try? await Task.sleep(for: .milliseconds(400))
            applyFocus()
        }
        .onChange(of: session.focusedShotID) { applyFocus() }
        .onChange(of: selectedShotID) { _, id in
            if let shot = shots.first(where: { $0.id == id }) { frame(shot) }
        }
    }

    private func select(_ shot: RecordedShot) {
        selectedShotID = shot.id
    }

    private func frame(_ shot: RecordedShot) {
        withAnimation {
            position = .rect(ShotGeometry.rect(shooter: shot.shooter, target: shot.target, radiusM: shot.searchRadiusM))
        }
    }

    private func fitAll() {
        let points = shots.flatMap { [$0.shooter, $0.target] }
        guard !points.isEmpty else { return }
        let pad = shots.map(\.searchRadiusM).max() ?? 30
        withAnimation { position = .rect(ShotGeometry.rect(points: points, padM: pad)) }
    }

    /// A just-saved shot: open its hunt and center on it.
    private func applyFocus() {
        guard let id = session.focusedShotID else {
            if selectedShotID == nil { fitAll() }
            return
        }
        session.focusedShotID = nil
        if let owner = hunts.first(where: { $0.shots?.contains { $0.id == id } == true }) {
            selectedHuntID = owner.id
        }
        selectedShotID = id
        if let shot = shots.first(where: { $0.id == id }) { frame(shot) }
    }

    private func delete(_ shot: RecordedShot) {
        selectedShotID = nil
        let owner = shot.hunt
        context.delete(shot)
        if let owner, (owner.shots ?? []).filter({ $0.id != shot.id }).isEmpty { context.delete(owner) }
        try? context.save()
    }
}

/// Horizontal list of the hunt's shots when none is selected.
private struct ShotStrip: View {
    @AppStorage("rangeUnit") private var rangeUnit: RangeUnit = .yards
    let shots: [RecordedShot]
    let onSelect: (RecordedShot) -> Void

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(Array(shots.enumerated()), id: \.element.id) { index, shot in
                    Button { onSelect(shot) } label: {
                        VStack(alignment: .leading, spacing: 2) {
                            HStack(spacing: 4) {
                                Image(systemName: shot.outcome.systemImage)
                                Text("Shot \(index + 1)").font(.subheadline.weight(.semibold))
                            }
                            Text("\(rangeUnit.display(shot.rangeYd).fmt(0)) \(rangeUnit.abbreviation) · \(Int(shot.bearingDeg.rounded()) % 360)° · \(shot.takenAt.formatted(date: .omitted, time: .shortened))")
                                .font(.caption).foregroundStyle(.secondary)
                        }
                        .padding(.horizontal, 12).padding(.vertical, 8)
                        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 10))
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 12)
        }
    }
}

/// The selected shot: live distance and direction from you to the pin, result and notes.
private struct ShotDetailPanel: View {
    @Environment(SessionModel.self) private var session
    @Environment(\.modelContext) private var context
    @AppStorage("rangeUnit") private var rangeUnit: RangeUnit = .yards
    @Bindable var shot: RecordedShot
    let number: Int
    let onDelete: () -> Void

    @State private var confirmDelete = false

    private var you: GeoPoint? {
        session.location.location.map { GeoPoint(latitude: $0.coordinate.latitude, longitude: $0.coordinate.longitude) }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                Text("Shot \(number)").font(.display(24, .bold, relativeTo: .title2))
                Text(shot.takenAt.formatted(date: .omitted, time: .shortened))
                    .font(.subheadline).foregroundStyle(.secondary)
                Spacer()
                Menu {
                    Picker("Result", selection: $shot.outcomeRaw) {
                        ForEach(ShotOutcome.allCases) { Label($0.label, systemImage: $0.systemImage).tag($0.rawValue) }
                    }
                } label: {
                    Label(shot.outcome.label, systemImage: shot.outcome.systemImage)
                        .font(.subheadline.weight(.semibold))
                }
                .tint(Brand.accent)
            }

            walkTo

            Text(shotSummary).font(.caption).foregroundStyle(.secondary)
            if !shot.bearingIsTrue {
                Text("Recorded on magnetic north; the pin may be off by your area's declination.")
                    .font(.caption).foregroundStyle(Brand.accent)
            }

            TextField("Notes", text: $shot.notes, axis: .vertical)
                .lineLimit(1...3)
                .font(.subheadline)

            HStack {
                Button {
                    openDirections()
                } label: {
                    Label("Walking directions", systemImage: "figure.walk").frame(maxWidth: .infinity)
                }
                .buttonStyle(OutlineButtonStyle())
                .font(.display(16, .semibold, relativeTo: .body))

                Button(role: .destructive) { confirmDelete = true } label: {
                    Image(systemName: "trash").padding(.vertical, 11).padding(.horizontal, 14)
                }
                .buttonStyle(.bordered)
                .buttonBorderShape(.roundedRectangle(radius: 3))
            }
        }
        .padding(16)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 14))
        .onChange(of: shot.outcomeRaw) { try? context.save() }
        .confirmationDialog("Delete Shot \(number)?", isPresented: $confirmDelete, titleVisibility: .visible) {
            Button("Delete shot", role: .destructive, action: onDelete)
        }
    }

    @ViewBuilder
    private var walkTo: some View {
        if let you {
            let meters = Geodesy.distance(from: you, to: shot.target)
            let bearing = Geodesy.bearing(from: you, to: shot.target)
            let inside = meters <= shot.searchRadiusM
            HStack(spacing: 14) {
                Image(systemName: inside ? "scope" : "location.north.fill")
                    .font(.system(size: 30, weight: .semibold))
                    .foregroundStyle(Brand.accent)
                    .rotationEffect(.degrees(inside ? 0 : bearing - (session.location.heading ?? 0)))
                    .animation(.easeOut(duration: 0.2), value: session.location.heading)
                    .frame(width: 40)
                VStack(alignment: .leading, spacing: 0) {
                    if inside {
                        Text("You're in the search area").font(.display(22, .bold, relativeTo: .title3))
                        Text("Look within \(distance(shot.searchRadiusM)) of the pin")
                            .font(.caption).foregroundStyle(.secondary)
                    } else {
                        Text("\(distance(meters)) away").font(.display(26, .bold, relativeTo: .title2)).monospacedDigit()
                        Text("Head \(Int(bearing.rounded()) % 360)° \(bearing.compassPoint)\(session.location.heading == nil ? "" : " · arrow points the way")")
                            .font(.caption).foregroundStyle(.secondary)
                    }
                }
            }
        } else {
            Label("Waiting for your location…", systemImage: "location.slash").font(.subheadline).foregroundStyle(.secondary)
        }
    }

    private var shotSummary: String {
        var parts = ["Shot \(rangeUnit.display(shot.rangeYd).fmt(0)) \(rangeUnit.abbreviation) at \(Int(shot.bearingDeg.rounded()) % 360)° \(shot.bearingDeg.compassPoint)"]
        if !shot.profileName.isEmpty { parts.append(shot.profileName) }
        parts.append("search \(distance(shot.searchRadiusM))")
        return parts.joined(separator: " · ")
    }

    private func distance(_ meters: Double) -> String {
        "\(rangeUnit.display(meters / Geodesy.metersPerYard).fmt(0)) \(rangeUnit.abbreviation)"
    }

    private func openDirections() {
        let location = CLLocation(latitude: shot.targetLatitude, longitude: shot.targetLongitude)
        let item: MKMapItem
        if #available(iOS 26, *) {
            item = MKMapItem(location: location, address: nil)
        } else {
            item = MKMapItem(placemark: MKPlacemark(coordinate: location.coordinate))
        }
        item.name = "Shot \(number)"
        item.openInMaps(launchOptions: [MKLaunchOptionsDirectionsModeKey: MKLaunchOptionsDirectionsModeWalking])
    }
}

/// History: every hunt, newest first, with rename and delete.
struct HuntListView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Query(sort: \Hunt.startedAt, order: .reverse) private var hunts: [Hunt]
    @Binding var selectedHuntID: UUID?

    @State private var renaming: Hunt?
    @State private var newName = ""

    var body: some View {
        NavigationStack {
            List {
                if hunts.isEmpty {
                    Text("Hunts appear here once you record a shot.").foregroundStyle(.secondary)
                }
                ForEach(hunts) { hunt in
                    Button {
                        selectedHuntID = hunt.id
                        dismiss()
                    } label: {
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(hunt.displayName).font(.headline).foregroundStyle(Brand.ink)
                                Text(summary(hunt)).font(.caption).foregroundStyle(.secondary)
                            }
                            Spacer()
                            if hunt.id == (selectedHuntID ?? hunts.first?.id) {
                                Image(systemName: "checkmark").foregroundStyle(Brand.accent)
                            }
                        }
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .swipeActions {
                        Button("Delete", role: .destructive) { context.delete(hunt); try? context.save() }
                        Button("Rename") { newName = hunt.name; renaming = hunt }.tint(.gray)
                    }
                }
            }
            .navigationTitle("Hunts")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } }
            }
            .alert("Rename hunt", isPresented: Binding(get: { renaming != nil }, set: { if !$0 { renaming = nil } })) {
                TextField("Name", text: $newName)
                Button("Save") {
                    renaming?.name = newName.trimmingCharacters(in: .whitespaces)
                    try? context.save()
                    renaming = nil
                }
                Button("Cancel", role: .cancel) { renaming = nil }
            }
        }
    }

    private func summary(_ hunt: Hunt) -> String {
        let shots = hunt.shots ?? []
        let hits = shots.filter { $0.outcome == .hit || $0.outcome == .recovered }.count
        var parts = ["\(shots.count) shot\(shots.count == 1 ? "" : "s")"]
        if hits > 0 { parts.append("\(hits) hit") }
        // Unnamed hunts already show the date as their title.
        parts.append(hunt.name.isEmpty ? hunt.startedAt.formatted(date: .omitted, time: .shortened)
                                       : hunt.startedAt.formatted(date: .abbreviated, time: .omitted))
        return parts.joined(separator: " · ")
    }
}
