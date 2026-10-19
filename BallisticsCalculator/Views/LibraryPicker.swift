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
                customLabel: "Enter a custom rifle",
                drillDown: { $0.model },
                drillName: { $0.caliber }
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
                customLabel: "Enter a custom load",
                onlyPreferred: true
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
    /// Groups rows within a section (e.g. rifle model) behind a second screen.
    var drillDown: ((Item) -> String)? = nil
    /// Row title on the drill-down screen (e.g. caliber).
    var drillName: ((Item) -> String)? = nil
    /// Show only the preferred section until the user asks for everything.
    var onlyPreferred = false
    /// nil means "custom"
    let onPick: (Item?) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var search = ""
    @State private var showAll = false

    /// Every word must match somewhere, so "xbolt 308" or "fusion 30-06" work.
    private func matches(_ item: Item) -> Bool {
        let haystack = "\(section(item)) \(name(item)) \(detail(item))"
            .lowercased().replacingOccurrences(of: "-", with: "")
        return search.lowercased().replacingOccurrences(of: "-", with: "")
            .split(separator: " ").allSatisfy { haystack.contains($0) }
    }

    /// The preferred caliber plus any it can safely fire (e.g. .223 in a 5.56 chamber).
    private var preferred: [String] {
        preferredSection.map(EquipmentLibrary.compatibleCalibers) ?? []
    }

    private var filteringToPreferred: Bool {
        onlyPreferred && !showAll && search.isEmpty && items.contains { preferred.contains(section($0)) }
    }

    private var grouped: [(key: String, items: [Item])] {
        var filtered = search.isEmpty ? items : items.filter(matches)
        if filteringToPreferred { filtered = filtered.filter { preferred.contains(section($0)) } }
        let groups = Dictionary(grouping: filtered, by: section)
        return groups.keys
            .sorted { a, b in
                let ia = preferred.firstIndex(of: a) ?? .max, ib = preferred.firstIndex(of: b) ?? .max
                if ia != ib { return ia < ib }
                return a.localizedStandardCompare(b) == .orderedAscending
            }
            .map { ($0, groups[$0]!) }
    }

    private func row(_ item: Item, title: String) -> some View {
        Button { onPick(item) } label: {
            VStack(alignment: .leading, spacing: 2) {
                Text(title).foregroundStyle(.primary)
                Text(detail(item)).font(.caption).foregroundStyle(.secondary)
            }
        }
        .tint(.primary)
    }

    private func subgroups(_ items: [Item], by key: (Item) -> String) -> [(key: String, items: [Item])] {
        var order: [String] = []
        var map: [String: [Item]] = [:]
        for item in items {
            let k = key(item)
            if map[k] == nil { order.append(k) }
            map[k, default: []].append(item)
        }
        return order.sorted { $0.localizedStandardCompare($1) == .orderedAscending }.map { ($0, map[$0]!) }
    }

    private func drillDownList(title: String, items: [Item]) -> some View {
        List(items) { row($0, title: drillName?($0) ?? name($0)) }
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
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
                    Section(preferred.contains(group.key) ? "\(group.key) · fits your rifle" : group.key) {
                        if let drillDown, search.isEmpty {
                            ForEach(subgroups(group.items, by: drillDown), id: \.key) { sub in
                                NavigationLink {
                                    drillDownList(title: "\(group.key) \(sub.key)", items: sub.items)
                                } label: {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(sub.key)
                                        Text("\(sub.items.count) caliber\(sub.items.count == 1 ? "" : "s")")
                                            .font(.caption).foregroundStyle(.secondary)
                                    }
                                }
                            }
                        } else {
                            ForEach(group.items) { row($0, title: name($0)) }
                        }
                    }
                }
                if filteringToPreferred {
                    Section {
                        Button("Show all calibers", systemImage: "list.bullet") { showAll = true }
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
