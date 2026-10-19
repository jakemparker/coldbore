import SwiftUI

@main
struct BallisticsWatchApp: App {
    @State private var store = WatchStore()
    @State private var session = WatchSession()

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
    }
}
