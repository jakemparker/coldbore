import SwiftData
import SwiftUI

enum LibraryKind: String, Identifiable {
    case rifle, scope, cartridge
    var id: String { rawValue }
}

/// Searchable list of factory presets. Picking one inserts a new, editable
/// copy into the user's equipment and hands it back via the callbacks.
struct EquipmentLibrarySheet: View {
    let kind: LibraryKind
    /// Section listed first (e.g. the rifle's caliber when choosing ammo).
    var preferredSection: String? = nil
    var onRifle: (Rifle) -> Void = { _ in }
    var onScope: (Scope) -> Void = { _ in }
    var onCartridge: (Cartridge) -> Void = { _ in }

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        switch kind {
        case .rifle:
            LibraryList(
                title: "Rifle Library", items: EquipmentLibrary.rifles,
                section: { $0.manufacturer },
                name: { "\($0.model) · \($0.caliber)" },
                detail: { "\($0.barrelLengthIn.formatted())\" barrel · 1:\($0.twistRateIn.formatted()) twist" },
                preferredSection: preferredSection,
                customLabel: "Enter a custom rifle"
            ) { preset in
                let rifle = preset?.make() ?? Rifle()
                context.insert(rifle)
                onRifle(rifle)
                dismiss()
            }
        case .scope:
            LibraryList(
                title: "Scope Library", items: EquipmentLibrary.scopes,
                section: { $0.manufacturer },
                name: { "\($0.model) \($0.magnification)" },
                detail: {
                    "\($0.unit.rawValue) · \($0.clickValue.formatted()) per click"
                        + ($0.elevationTravel > 0 ? " · \($0.elevationTravel.formatted()) \($0.unit.shortLabel) travel" : "")
                },
                preferredSection: preferredSection,
                customLabel: "Enter a custom scope"
            ) { preset in
                let scope = preset?.make() ?? Scope()
                context.insert(scope)
                onScope(scope)
                dismiss()
            }
        case .cartridge:
            LibraryList(
                title: "Ammo Library", items: EquipmentLibrary.cartridges,
                section: { $0.caliber },
                name: { "\($0.manufacturer) \($0.weightGr.formatted()) gr \($0.bullet)" },
                detail: { "\($0.model.rawValue) \($0.bc.formatted()) · \($0.velocityFps.formatted()) fps · \($0.line)" },
                preferredSection: preferredSection,
                customLabel: "Enter a custom load"
            ) { preset in
                let cartridge = preset?.make() ?? Cartridge()
                context.insert(cartridge)
                onCartridge(cartridge)
                dismiss()
            }
        }
    }
}

private struct LibraryList<Item: Identifiable>: View {
    let title: String
    let items: [Item]
    let section: (Item) -> String
    let name: (Item) -> String
    let detail: (Item) -> String
    var preferredSection: String?
    let customLabel: String
    /// nil means "custom"
    let onPick: (Item?) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var search = ""

    private var grouped: [(key: String, items: [Item])] {
        let filtered = search.isEmpty ? items : items.filter {
            "\(section($0)) \(name($0)) \(detail($0))".localizedCaseInsensitiveContains(search)
        }
        let groups = Dictionary(grouping: filtered, by: section)
        return groups.keys
            .sorted { a, b in
                if a == preferredSection { return true }
                if b == preferredSection { return false }
                return a.localizedStandardCompare(b) == .orderedAscending
            }
            .map { ($0, groups[$0]!) }
    }

    var body: some View {
        NavigationStack {
            List {
                if search.isEmpty {
                    Section {
                        Button { onPick(nil) } label: {
                            Label(customLabel, systemImage: "square.and.pencil")
                        }
                    } footer: {
                        Text("Presets fill in published specs. Check twist rate, sight height, and velocity against your own gear.")
                    }
                }
                ForEach(grouped, id: \.key) { group in
                    Section(group.key == preferredSection ? "\(group.key) · matches your rifle" : group.key) {
                        ForEach(group.items) { item in
                            Button { onPick(item) } label: {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(name(item)).foregroundStyle(.primary)
                                    Text(detail(item)).font(.caption).foregroundStyle(.secondary)
                                }
                            }
                            .tint(.primary)
                        }
                    }
                }
            }
            .searchable(text: $search, placement: .navigationBarDrawer(displayMode: .always), prompt: "Search make, model, caliber")
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
            }
        }
    }
}
