import SwiftUI

@main
struct BallisticsWatchApp: App {
    @State private var store = WatchStore()
    @State private var session = WatchSession()
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(store)
                .environment(session)
                .tint(Color("AccentColor"))
                .task {
                    store.activate()
                    session.start()
                }
        }
        .onChange(of: scenePhase) { _, phase in
            // GPS and the compass run only while the app is in front, to save battery.
            if phase == .active { session.start() } else if phase == .background { session.stop() }
        }
    }
}
