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
        let schema = Schema([Rifle.self, Scope.self, Cartridge.self, ShootingProfile.self])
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
                .task { PhoneSync.shared.activate() }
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
    var body: some View {
        TabView {
            Tab("Shoot", systemImage: "scope") { SessionView() }
            Tab("Profiles", systemImage: "rectangle.stack") { ProfilesView() }
            Tab("Equipment", systemImage: "wrench.and.screwdriver") { EquipmentView() }
            Tab("Settings", systemImage: "gearshape") { SettingsView() }
        }
        .tint(Brand.accent)
    }
}
