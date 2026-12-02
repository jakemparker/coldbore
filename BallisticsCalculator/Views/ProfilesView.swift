import SwiftData
import SwiftUI

struct ProfilesView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \ShootingProfile.name) private var profiles: [ShootingProfile]
    @AppStorage("activeProfileID") private var activeProfileID = ""
    @State private var editing: ShootingProfile?

    var body: some View {
        NavigationStack {
            List {
                ForEach(profiles) { profile in
                    Button { editing = profile } label: {
                        HStack {
                            VStack(alignment: .leading, spacing: 3) {
                                Text(profile.displayName).font(.display(22, .semibold, relativeTo: .headline))
                                Text([profile.rifle?.displayName, profile.scope?.displayName, profile.cartridge?.displayName]
                                    .map { $0 ?? "—" }.joined(separator: " · "))
                                    .font(.caption).foregroundStyle(.secondary)
                                Text("Zero \(profile.zeroRangeYd.fmt(0)) yd")
                                    .font(.caption2).foregroundStyle(.secondary)
                                // Only complete profiles are sent to the watch (see `watchSnapshot`).
                                if !profile.isComplete {
                                    Label("Not on Apple Watch — needs a rifle, scope and cartridge", systemImage: "applewatch.slash")
                                        .font(.caption2).foregroundStyle(.orange)
                                }
                            }
                            Spacer()
                            if profile.id.uuidString == activeProfileID {
                                Image(systemName: "checkmark.circle.fill").foregroundStyle(Brand.accent)
                            }
                        }
                    }
                    .tint(.primary)
                    .swipeActions(edge: .leading) {
                        Button("Use", systemImage: "scope") { activeProfileID = profile.id.uuidString }
                            .tint(Brand.accent)
                    }
                }
                .onDelete { offsets in
                    for i in offsets { context.delete(profiles[i]) }
                }
            }
            .overlay {
                if profiles.isEmpty {
                    ContentUnavailableView("No Profiles", systemImage: "rectangle.stack",
                                           description: Text("A profile combines a rifle, scope, and cartridge with your zero."))
                }
            }
            .scrollContentBackground(.hidden)
            .background(Brand.background)
            .navigationTitle("Profiles")
            .toolbar {
                Button("Add", systemImage: "plus") {
                    let profile = ShootingProfile()
                    context.insert(profile)
                    editing = profile
                }
            }
            .sheet(item: $editing) { profile in
                ProfileEditor(profile: profile)
            }
        }
    }
}

struct ProfileEditor: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @Query(sort: \Rifle.name) private var rifles: [Rifle]
    @Query(sort: \Scope.name) private var scopes: [Scope]
    @Query(sort: \Cartridge.name) private var cartridges: [Cartridge]
    @AppStorage("activeProfileID") private var activeProfileID = ""
    @Bindable var profile: ShootingProfile
    @State private var library: LibraryKind?

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Profile name (e.g. 6.5 CM Match)", text: $profile.name)
                }
                Section("Setup") {
                    Picker("Rifle", selection: $profile.rifle) {
                        Text("None").tag(Rifle?.none)
                        ForEach(rifles) { Text($0.displayName).tag(Optional($0)) }
                    }
                    Picker("Scope", selection: $profile.scope) {
                        Text("None").tag(Scope?.none)
                        ForEach(scopes) { Text($0.displayName).tag(Optional($0)) }
                    }
                    Picker("Cartridge", selection: $profile.cartridge) {
                        Text("None").tag(Cartridge?.none)
                        ForEach(cartridges) { Text($0.displayName).tag(Optional($0)) }
                    }
                }
                Section {
                    Button("Add Rifle from Library", systemImage: "plus.circle") { library = .rifle }
                    Button("Add Scope from Library", systemImage: "plus.circle") { library = .scope }
                    Button("Add Ammo from Library", systemImage: "plus.circle") { library = .cartridge }
                } footer: {
                    Text("Pick a factory model to fill in its specs automatically, or enter your own.")
                }
                Section {
                    NumberField(label: "Zero range", value: $profile.zeroRangeYd, unit: "yd", precision: 0)
                    NumberField(label: "Zero temperature", value: $profile.zeroTempF, unit: "°F", precision: 0)
                    NumberField(label: "Zero pressure", value: $profile.zeroPressureInHg, unit: "inHg", precision: 2)
                    NumberField(label: "Zero humidity", value: $profile.zeroHumidityPercent, unit: "%", precision: 0)
                } header: {
                    Text("Zero")
                } footer: {
                    Text("Conditions when you confirmed your zero. Defaults are standard atmosphere.")
                }
                Section {
                    OptionalNumberField(label: "Measured MV", value: $profile.measuredMuzzleVelocityFps, unit: "fps",
                                        placeholder: profile.cartridge.map { $0.muzzleVelocityFps.fmt(0) } ?? "—")
                } header: {
                    Text("Muzzle velocity")
                } footer: {
                    Text("Chronograph velocity from this rifle. Leave blank to use the cartridge's listed velocity.")
                }
                Section("Notes") {
                    TextField("Notes", text: $profile.notes, axis: .vertical)
                }
                Section {
                    Button("Use This Profile") {
                        activeProfileID = profile.id.uuidString
                        dismiss()
                    }
                    .disabled(!profile.isComplete)
                }
            }
            .sheet(item: $library) { kind in
                EquipmentLibrarySheet(
                    kind: kind,
                    preferredSection: kind == .cartridge ? profile.rifle?.caliber : nil,
                    onRifle: { profile.rifle = $0 },
                    onScope: { profile.scope = $0 },
                    onCartridge: { profile.cartridge = $0 }
                )
            }
            .keyboardDoneButton()
            .navigationTitle(profile.name.isEmpty ? "New Profile" : profile.name)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") {
                        try? context.save()
                        dismiss()
                    }
                }
            }
        }
    }
}
