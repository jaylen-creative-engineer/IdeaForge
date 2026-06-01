import SwiftUI

/// Compact bar showing glasses connection state.
/// Tapping it navigates to Settings for registration.
struct GlassesStatusBar: View {
    @EnvironmentObject var glassesService: GlassesService

    var body: some View {
        HStack(spacing: 10) {
            Circle()
                .fill(statusColor)
                .frame(width: 8, height: 8)
                .shadow(color: statusColor.opacity(0.6), radius: 4)

            VStack(alignment: .leading, spacing: 1) {
                Text(statusTitle)
                    .font(.system(size: 12, weight: .semibold, design: .monospaced))
                    .foregroundColor(.white)

                Text(statusSubtitle)
                    .font(.system(size: 10, design: .monospaced))
                    .foregroundColor(.secondary)
            }

            Spacer()

            if glassesService.registrationState != .registered {
                Button("Connect") {
                    glassesService.startRegistration()
                }
                .font(.system(size: 11, weight: .bold, design: .monospaced))
                .foregroundColor(.black)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(Color("Volt"))
                .clipShape(Capsule())
            }
        }
        .padding(12)
        .background(Color.white.opacity(0.03))
        .clipShape(RoundedRectangle(cornerRadius: 10))
        .overlay(
            RoundedRectangle(cornerRadius: 10)
                .stroke(Color.white.opacity(0.06))
        )
    }

    private var statusColor: Color {
        switch glassesService.registrationState {
        case .registered: return Color("Volt")
        case .registering: return .orange
        case .unregistered: return .gray
        case .error: return .red
        }
    }

    private var statusTitle: String {
        switch glassesService.registrationState {
        case .registered: return glassesService.connectedDeviceName ?? "Connected"
        case .registering: return "Connecting..."
        case .unregistered: return "No Glasses"
        case .error(let msg): return "Error: \(msg)"
        }
    }

    private var statusSubtitle: String {
        switch glassesService.registrationState {
        case .registered:
            return glassesService.isAudioRouted ? "HFP Mic Active" : "Mic Not Routed"
        case .registering: return "Registering with Meta AI"
        case .unregistered: return "Tap Connect to pair"
        case .error: return "Check Meta AI app"
        }
    }
}
