import SwiftData
import SwiftUI

@main
struct BallisticsCalculatorApp: App {
    @State private var session = SessionModel()

    init() {
        Theme.registerFonts()
        Theme.applyAppearance()
    }

    let container: ModelContainer = {
        let schema = Schema([Rifle.self, Scope.self, Cartridge.self, ShootingProfile.self, Hunt.self, RecordedShot.self])
        do {
            return try ModelContainer(for: schema)
        } catch {
            fatalError("Could not create model container: \(error)")
        }
    }()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(session)
                .background { WatchSyncBridge() }
                .task { PhoneSync.shared.activate(container: container) }
                .onAppear {
                    SampleData.seedIfNeeded(container.mainContext)
                    SampleData.seedPersonalSetupsIfNeeded(container.mainContext)
                    SampleData.seedARSetupIfNeeded(container.mainContext)
                    SampleData.fixARSightHeight(container.mainContext)
                    SampleData.seed308With22InchIfNeeded(container.mainContext)
                    SampleData.upgradeScopes(container.mainContext)
                }
        }
        .modelContainer(container)
    }
}

struct RootView: View {
    @Environment(SessionModel.self) private var session

    var body: some View {
        @Bindable var session = session
        TabView(selection: $session.selectedTab) {
            Tab("Shoot", systemImage: "scope", value: .shoot) { SessionView() }
            Tab("Map", systemImage: "map", value: .map) { ShotMapView() }
            Tab("Profiles", systemImage: "rectangle.stack", value: .profiles) { ProfilesView() }
            Tab("Equipment", systemImage: "wrench.and.screwdriver", value: .equipment) { EquipmentView() }
            Tab("Settings", systemImage: "gearshape", value: AppTab.settings) { SettingsView() }
        }
        .tint(Brand.accent)
    }
}
