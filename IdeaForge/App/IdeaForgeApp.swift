import SwiftUI
import MWDATCore

@main
struct IdeaForgeApp: App {
    @StateObject private var glassesService = GlassesService()
    @StateObject private var ideaStore = IdeaStore()

    init() {
        do {
            try Wearables.configure()
        } catch {
            print("⚠️ Failed to configure Wearables SDK: \(error)")
        }
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(glassesService)
                .environmentObject(ideaStore)
                .preferredColorScheme(.dark)
        }
    }
}
