import Foundation
import SwiftUI
import AVFoundation
import MWDATCore
import MWDATCamera

/// Manages the connection to Meta Ray-Ban glasses via the Wearables Device Access Toolkit.
/// Handles registration, session lifecycle, and HFP audio routing for mic capture.
@MainActor
final class GlassesService: ObservableObject {

    // MARK: - Published State

    @Published var registrationState: RegistrationState = .unregistered
    @Published var sessionState: SessionState = .idle
    @Published var connectedDeviceName: String?
    @Published var isAudioRouted: Bool = false
    @Published var error: String?

    enum RegistrationState: Equatable {
        case unregistered
        case registering
        case registered
        case error(String)
    }

    enum SessionState: Equatable {
        case idle
        case starting
        case active
        case paused
        case stopped
    }

    // MARK: - Private

    private let wearables = Wearables.shared
    private var deviceSession: DeviceSession?
    private var registrationTask: Task<Void, Never>?
    private var devicesTask: Task<Void, Never>?
    private var sessionTask: Task<Void, Never>?

    // MARK: - Registration

    /// Initiates the one-time registration flow.
    /// Deep-links the user to the Meta AI app for confirmation.
    func startRegistration() {
        do {
            try wearables.startRegistration()
        } catch {
            self.error = "Registration failed: \(error.localizedDescription)"
            registrationState = .error(error.localizedDescription)
            return
        }

        registrationState = .registering

        // Observe registration state changes
        registrationTask?.cancel()
        registrationTask = Task {
            for await state in wearables.registrationStateStream() {
                switch state {
                case .registered:
                    registrationState = .registered
                    observeDevices()
                case .unregistered:
                    registrationState = .unregistered
                case .registering:
                    registrationState = .registering
                default:
                    break
                }
            }
        }
    }

    /// Handles the callback URL when Meta AI app returns to this app.
    func handleCallback(url: URL) async {
        do {
            _ = try await wearables.handleUrl(url)
        } catch {
            self.error = "Callback handling failed: \(error.localizedDescription)"
        }
    }

    func unregister() {
        do {
            try wearables.startUnregistration()
            registrationState = .unregistered
            connectedDeviceName = nil
        } catch {
            self.error = "Unregistration failed: \(error.localizedDescription)"
        }
    }

    // MARK: - Device Discovery

    private func observeDevices() {
        devicesTask?.cancel()
        devicesTask = Task {
            for await devices in wearables.devicesStream() {
                if let first = devices.first {
                    connectedDeviceName = first.name ?? "Meta Ray-Ban"
                } else {
                    connectedDeviceName = nil
                }
            }
        }
    }

    // MARK: - Session Management

    /// Creates and starts a device session.
    /// Must be registered and have at least one permission granted.
    func startSession() async {
        guard registrationState == .registered else {
            error = "Must be registered before starting a session"
            return
        }

        sessionState = .starting

        do {
            let selector = AutoDeviceSelector(wearables: wearables)
            let session = try wearables.createSession(deviceSelector: selector)
            self.deviceSession = session

            try session.start()

            // Observe session state
            sessionTask?.cancel()
            sessionTask = Task {
                for await state in session.stateStream() {
                    switch state {
                    case .started:
                        sessionState = .active
                    case .paused:
                        sessionState = .paused
                    case .stopped:
                        sessionState = .stopped
                    default:
                        break
                    }
                }
            }
        } catch {
            self.error = "Session start failed: \(error.localizedDescription)"
            sessionState = .idle
        }
    }

    func stopSession() {
        deviceSession?.stop()
        deviceSession = nil
        sessionState = .idle
    }

    // MARK: - HFP Audio Routing

    /// Configures AVAudioSession for HFP (Hands-Free Profile) to access
    /// the glasses' 5-microphone array via Bluetooth.
    ///
    /// Per Meta docs: Audio streams at 8kHz mono. The mic array uses
    /// beamforming to isolate the wearer's voice.
    ///
    /// HFP must be configured BEFORE starting a streaming session.
    func routeAudioToGlasses() {
        let audioSession = AVAudioSession.sharedInstance()

        do {
            // .allowBluetooth enables HFP for mic input from glasses
            try audioSession.setCategory(
                .playAndRecord,
                mode: .default,
                options: [.allowBluetooth]
            )
            try audioSession.setActive(true, options: .notifyOthersOnDeactivation)

            // Verify a Bluetooth HFP route is available
            if let inputs = audioSession.availableInputs {
                let btInput = inputs.first { $0.portType == .bluetoothHFP }
                if let btInput {
                    try audioSession.setPreferredInput(btInput)
                    isAudioRouted = true
                } else {
                    // Fallback: glasses may not be connected yet
                    isAudioRouted = false
                    error = "No Bluetooth HFP device found. Ensure glasses are connected."
                }
            }
        } catch {
            self.error = "Audio routing failed: \(error.localizedDescription)"
            isAudioRouted = false
        }
    }

    /// Deactivates the audio session when capture is complete.
    func deactivateAudio() {
        do {
            try AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
            isAudioRouted = false
        } catch {
            // Non-critical — session will be reclaimed by the system
        }
    }

    // MARK: - Permissions

    /// Requests camera permission (required for device to appear in devicesStream).
    func requestCameraPermission() async {
        do {
            _ = try await wearables.requestPermission(.camera)
        } catch {
            self.error = "Camera permission request failed: \(error.localizedDescription)"
        }
    }

    // MARK: - Cleanup

    func teardown() {
        registrationTask?.cancel()
        devicesTask?.cancel()
        sessionTask?.cancel()
        stopSession()
        deactivateAudio()
    }
}
