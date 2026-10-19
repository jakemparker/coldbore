import SwiftData
import SwiftUI

struct EquipmentView: View {
    enum Kind: String, CaseIterable, Identifiable {
        case rifles = "Rifles", scopes = "Scopes", cartridges = "Cartridges"
        var id: String { rawValue }
    }

    @Environment(\.modelContext) private var context
    @Query(sort: \Rifle.name) private var rifles: [Rifle]
    @Query(sort: \Scope.name) private var scopes: [Scope]
    @Query(sort: \Cartridge.name) private var cartridges: [Cartridge]

    @State private var kind: Kind = .rifles
    @State private var editingRifle: Rifle?
    @State private var editingScope: Scope?
    @State private var editingCartridge: Cartridge?
    @State private var library: LibraryKind?
    @State private var pending: (() -> Void)?

    var body: some View {
        NavigationStack {
            List {
                Picker("Type", selection: $kind) {
                    ForEach(Kind.allCases) { Text($0.rawValue).tag($0) }
                }
                .pickerStyle(.segmented)
                .listRowBackground(Color.clear)
                .listRowInsets(EdgeInsets())

                switch kind {
                case .rifles:
                    ForEach(rifles) { r in
                        row(r.displayName, r.specSummary) { editingRifle = r }
                    }
                    .onDelete { $0.forEach { context.delete(rifles[$0]) } }
                case .scopes:
                    ForEach(scopes) { s in
                        row(s.displayName, s.specSummary) { editingScope = s }
                    }
                    .onDelete { $0.forEach { context.delete(scopes[$0]) } }
                case .cartridges:
                    ForEach(cartridges) { c in
                        row(c.displayName, c.specSummary) { editingCartridge = c }
                    }
                    .onDelete { $0.forEach { context.delete(cartridges[$0]) } }
                }
            }
            .scrollContentBackground(.hidden)
            .background(Brand.background)
            .navigationTitle("Equipment")
            .toolbar {
                Button("Add", systemImage: "plus") {
                    switch kind {
                    case .rifles: library = .rifle
                    case .scopes: library = .scope
                    case .cartridges: library = .cartridge
                    }
                }
            }
            .sheet(item: $library, onDismiss: { pending?(); pending = nil }) { kind in
                // Open the editor once the library sheet has finished dismissing.
                EquipmentLibrarySheet(
                    kind: kind,
                    onRifle: { r in pending = { editingRifle = r } },
                    onScope: { s in pending = { editingScope = s } },
                    onCartridge: { c in pending = { editingCartridge = c } }
                )
            }
            .sheet(item: $editingRifle) { RifleEditor(rifle: $0) }
            .sheet(item: $editingScope) { ScopeEditor(scope: $0) }
            .sheet(item: $editingCartridge) { CartridgeEditor(cartridge: $0) }
        }
    }

    private func row(_ title: String, _ detail: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 3) {
                Text((title.isEmpty ? "Untitled" : title).uppercased()).font(.display(21, .semibold, relativeTo: .headline))
                Text(detail).font(.caption).foregroundStyle(.secondary)
            }
        }
        .tint(.primary)
    }
}

private struct EditorShell<Content: View>: View {
    let title: String
    @ViewBuilder var content: Content
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context

    var body: some View {
        NavigationStack {
            Form { content }
                .keyboardDoneButton()
                .navigationTitle(title)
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

struct RifleEditor: View {
    @Bindable var rifle: Rifle

    var body: some View {
        EditorShell(title: rifle.displayName.isEmpty ? "New Rifle" : rifle.displayName) {
            Section("Rifle") {
                TextField("Name (optional)", text: $rifle.name)
                TextField("Manufacturer", text: $rifle.manufacturer)
                TextField("Model", text: $rifle.model)
                TextField("Caliber", text: $rifle.caliber)
            }
            Section {
                NumberField(label: "Barrel length", value: $rifle.barrelLengthIn, unit: "in", precision: 1)
                NumberField(label: "Twist rate 1:", value: $rifle.twistRateIn, unit: "in", precision: 2)
                Picker("Twist direction", selection: $rifle.twistRightHand) {
                    Text("Right").tag(true)
                    Text("Left").tag(false)
                }
                .pickerStyle(.segmented)
            } header: {
                Text("Barrel")
            } footer: {
                Text("Twist rate and direction drive spin drift and stability calculations.")
            }
            Section("Notes") {
                TextField("Notes", text: $rifle.notes, axis: .vertical)
            }
        }
    }
}

struct ScopeEditor: View {
    @Bindable var scope: Scope

    var body: some View {
        EditorShell(title: scope.displayName.isEmpty ? "New Scope" : scope.displayName) {
            Section("Scope") {
                TextField("Name (optional)", text: $scope.name)
                TextField("Manufacturer", text: $scope.manufacturer)
                TextField("Model", text: $scope.model)
                TextField("Magnification (e.g. 5-25x56)", text: $scope.magnification)
                TextField("Reticle", text: $scope.reticle)
            }
            Section {
                Picker("Turret units", selection: $scope.adjustmentUnit) {
                    ForEach(AngularUnit.allCases) { Text($0.rawValue).tag($0) }
                }
                .pickerStyle(.segmented)
                .onChange(of: scope.adjustmentUnit) { _, unit in
                    scope.clickValue = unit == .mrad ? 0.1 : 0.25
                }
                NumberField(label: "Click value", value: $scope.clickValue, unit: scope.adjustmentUnit.shortLabel, precision: 3)
                NumberField(label: "Max elevation", value: $scope.maxElevation, unit: scope.adjustmentUnit.shortLabel, precision: 1)
            } header: {
                Text("Turrets")
            } footer: {
                Text("Max elevation is the usable travel above your zero. Leave 0 if unknown.")
            }
            Section {
                Picker("Holdover reticle", selection: $scope.bdcReticle) {
                    ForEach(BDCReticle.allCases) { Text($0.displayName).tag($0) }
                }
                if scope.bdcReticle != .none {
                    NumberField(label: "Marks true at", value: $scope.bdcCalibratedMagnification, unit: "x", precision: 1)
                }
            } header: {
                Text("BDC reticle")
            } footer: {
                Text("Second focal plane marks are only true at one power, usually the highest. 0 uses the top of the magnification range\(scope.magnificationRange.map { " (\($0.max.formatted())x)" } ?? "").")
            }
            Section {
                NumberField(label: "Sight height", value: $scope.sightHeightIn, unit: "in", precision: 2)
            } footer: {
                Text("Center of bore to center of scope, as mounted.")
            }
            Section("Notes") {
                TextField("Notes", text: $scope.notes, axis: .vertical)
            }
        }
    }
}

struct CartridgeEditor: View {
    @Bindable var cartridge: Cartridge

    var body: some View {
        EditorShell(title: cartridge.displayName.isEmpty ? "New Cartridge" : cartridge.displayName) {
            Section("Cartridge") {
                TextField("Name (optional)", text: $cartridge.name)
                TextField("Manufacturer", text: $cartridge.manufacturer)
                TextField("Caliber (e.g. 6.5 Creedmoor)", text: $cartridge.caliber)
                TextField("Bullet (e.g. ELD Match)", text: $cartridge.bulletName)
            }
            Section {
                NumberField(label: "Weight", value: $cartridge.bulletWeightGr, unit: "gr", precision: 1)
                NumberField(label: "Diameter", value: $cartridge.bulletDiameterIn, unit: "in", precision: 3)
                NumberField(label: "Length", value: $cartridge.bulletLengthIn, unit: "in", precision: 3)
            } header: {
                Text("Bullet")
            } footer: {
                Text("Bullet length enables spin drift and stability. Leave 0 to skip.")
            }
            Section {
                Picker("Drag model", selection: $cartridge.dragModel) {
                    ForEach(DragModel.allCases) { Text($0.rawValue).tag($0) }
                }
                .pickerStyle(.segmented)
                NumberField(label: "Ballistic coefficient", value: $cartridge.ballisticCoefficient, precision: 3)
            } header: {
                Text("Ballistic coefficient")
            } footer: {
                Text("G7 is more accurate for long-range boat-tail bullets; use G1 if that's all the manufacturer publishes.")
            }
            Section {
                NumberField(label: "Muzzle velocity", value: $cartridge.muzzleVelocityFps, unit: "fps", precision: 0)
                NumberField(label: "At temperature", value: $cartridge.mvReferenceTempF, unit: "°F", precision: 0)
                NumberField(label: "Temp sensitivity", value: $cartridge.mvTempSensitivity, unit: "fps/°F", precision: 2)
            } header: {
                Text("Velocity")
            } footer: {
                Text("Velocity changes with powder temperature. Typical values are 0.5–1.5 fps per °F; 0 disables the correction.")
            }
            Section("Notes") {
                TextField("Notes", text: $cartridge.notes, axis: .vertical)
            }
        }
    }
}

struct SettingsView: View {
    @AppStorage("rangeUnit") private var rangeUnit: RangeUnit = .yards
    @AppStorage("maxRangeYd") private var maxRangeYd = 1500.0

    var body: some View {
        NavigationStack {
            Form {
                Section("Units") {
                    Picker("Range", selection: $rangeUnit) {
                        ForEach(RangeUnit.allCases) { Text($0.rawValue.capitalized).tag($0) }
                    }
                    Picker("Max range", selection: Binding(
                        get: { MaxRange.clamped(maxRangeYd) },
                        set: { maxRangeYd = MaxRange.clamped($0) }
                    )) {
                        ForEach(MaxRange.presets, id: \.self) { yd in
                            Text("\(rangeUnit.display(yd).fmt(0)) \(rangeUnit.abbreviation)").tag(yd)
                        }
                    }
                }
                Section {
                    LabeledContent("App", value: "Elite Ballistics")
                    LabeledContent("Version", value: AppVersion.display)
                    LabeledContent("Solver", value: "Point-mass, RK4")
                    LabeledContent("Drag models", value: "G1, G7")
                    LabeledContent("Weather", value: "Open-Meteo")
                } header: {
                    Text("About")
                } footer: {
                    Text("Includes spin drift, aerodynamic jump, Coriolis/Eötvös, incline, and powder temperature corrections. Always confirm your data on paper before shooting at distance.")
                }
            }
            .keyboardDoneButton()
            .scrollContentBackground(.hidden)
            .background(Brand.background)
            .navigationTitle("Settings")
        }
    }
}
