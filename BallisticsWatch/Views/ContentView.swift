import SwiftUI

struct ContentView: View {
    @Environment(WatchStore.self) private var store
    @State private var showProfiles = false

    var body: some View {
        NavigationStack {
            Group {
                if let profile = store.activeProfile {
                    TabView {
                        DopeView(profile: profile)
                        DirectionView()
                        ConditionsView()
                    }
                    .tabViewStyle(.verticalPage)
                } else {
                    EmptyStateView()
                }
            }
            .navigationTitle(store.activeProfile?.name ?? "Elite Ballistics")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                if store.profiles.count > 1 {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button { showProfiles = true } label: {
                            // Explicit color: the toolbar button is filled with the orange tint,
                            // so a tinted glyph would disappear into it.
                            Image(systemName: "rectangle.stack.fill").foregroundStyle(.white)
                        }
                        .accessibilityLabel("Profiles")
                    }
                }
            }
            .sheet(isPresented: $showProfiles) { ProfilePicker() }
        }
    }
}

struct EmptyStateView: View {
    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: "iphone.and.arrow.forward")
                .font(.title2).foregroundStyle(.tint)
            Text("No profiles yet").font(.headline)
            Text("Open Elite Ballistics on your iPhone. Your profiles will appear here automatically.")
                .font(.footnote).foregroundStyle(.secondary).multilineTextAlignment(.center)
            Text(AppVersion.display).font(.system(size: 10)).foregroundStyle(.tertiary)
        }
        .padding(.horizontal, 6)
    }
}

struct ProfilePicker: View {
    @Environment(WatchStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        List {
            ForEach(store.profiles) { p in
            Button {
                store.selectedProfileID = p.id
                dismiss()
            } label: {
                HStack {
                    VStack(alignment: .leading, spacing: 1) {
                        Text(p.name).font(.headline)
                        Text(p.cartridgeName).font(.caption2).foregroundStyle(.secondary).lineLimit(1)
                    }
                    Spacer()
                    if p.id == store.activeProfile?.id {
                        Image(systemName: "checkmark").foregroundStyle(.tint)
                    }
                }
            }
            }
            Text("Elite Ballistics \(AppVersion.display)")
                .font(.caption2).foregroundStyle(.secondary)
                .listRowBackground(Color.clear)
        }
        .navigationTitle("Profiles")
    }
}
