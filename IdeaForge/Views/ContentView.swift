import SwiftUI

struct ContentView: View {
    @EnvironmentObject var glassesService: GlassesService

    var body: some View {
        TabView {
            CaptureView()
                .tabItem {
                    Label("Capture", systemImage: "mic.fill")
                }

            VaultView()
                .tabItem {
                    Label("Vault", systemImage: "tray.full.fill")
                }

            SettingsView()
                .tabItem {
                    Label("Settings", systemImage: "gearshape.fill")
                }
        }
        .tint(Color("Volt"))
    }
}
