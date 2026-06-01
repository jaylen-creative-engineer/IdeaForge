import SwiftUI

struct SettingsView: View {
    @EnvironmentObject var glassesService: GlassesService

    var body: some View {
        NavigationStack {
            List {
                // ── Glasses Connection ──
                Section {
                    HStack(spacing: 12) {
                        Circle()
                            .fill(glassesService.registrationState == .registered
                                  ? Color("Volt") : .gray)
                            .frame(width: 10, height: 10)

                        VStack(alignment: .leading, spacing: 2) {
                            Text(glassesService.connectedDeviceName ?? "No Device")
                                .font(.system(size: 15, weight: .semibold))
                            Text(glassesService.registrationState == .registered
                                 ? "Registered via Meta AI"
                                 : "Not connected")
                                .font(.system(size: 12))
                                .foregroundColor(.secondary)
                        }
                    }

                    if glassesService.registrationState != .registered {
                        Button("Register with Meta AI") {
                            glassesService.startRegistration()
                        }
                        .foregroundColor(Color("Volt"))
                    } else {
                        Button("Request Camera Permission") {
                            Task {
                                await glassesService.requestCameraPermission()
                            }
                        }

                        Button("Start Session") {
                            Task {
                                await glassesService.startSession()
                            }
                        }
                        .foregroundColor(Color("Volt"))

                        Button("Unregister") {
                            glassesService.unregister()
                        }
                        .foregroundColor(.red)
                    }
                } header: {
                    sectionHeader("META RAY-BAN")
                }

                // ── Audio ──
                Section {
                    HStack {
                        Text("HFP Audio Routed")
                        Spacer()
                        Image(systemName: glassesService.isAudioRouted
                              ? "checkmark.circle.fill" : "xmark.circle")
                            .foregroundColor(glassesService.isAudioRouted
                                             ? Color("Volt") : .secondary)
                    }

                    Button("Route Audio to Glasses") {
                        glassesService.routeAudioToGlasses()
                    }
                    .foregroundColor(Color("Volt"))
                } header: {
                    sectionHeader("AUDIO")
                } footer: {
                    Text("HFP streams at 8kHz mono from the glasses' 5-mic beamforming array.")
                        .font(.system(size: 11))
                }

                // ── API ──
                Section {
                    Text("Claude Sonnet 4 (claude-sonnet-4-20250514)")
                        .font(.system(size: 13, design: .monospaced))
                        .foregroundColor(.secondary)

                    NavigationLink("Configure API Key") {
                        Text("Set ANTHROPIC_API_KEY in your Xcode scheme environment variables.")
                            .padding()
                    }
                } header: {
                    sectionHeader("AI ENGINE")
                }

                // ── About ──
                Section {
                    HStack {
                        Text("Version")
                        Spacer()
                        Text("0.1.0")
                            .foregroundColor(.secondary)
                    }
                    HStack {
                        Text("Glasses Web App")
                        Spacer()
                        Text("index.html (600×600)")
                            .font(.system(size: 12, design: .monospaced))
                            .foregroundColor(.secondary)
                    }
                } header: {
                    sectionHeader("ABOUT")
                }
            }
            .listStyle(.insetGrouped)
            .scrollContentBackground(.hidden)
            .background(Color.black)
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
        }
    }

    private func sectionHeader(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 9, weight: .bold, design: .monospaced))
            .tracking(2)
    }
}
