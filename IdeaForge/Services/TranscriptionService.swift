import Foundation
import Speech
import AVFoundation

/// Real-time speech transcription using Apple's Speech framework.
/// Captures audio from whichever input is active (glasses HFP or phone mic)
/// and streams live transcription results.
@MainActor
final class TranscriptionService: ObservableObject {

    // MARK: - Published State

    @Published var transcript: String = ""
    @Published var isRecording: Bool = false
    @Published var isAuthorized: Bool = false
    @Published var error: String?

    // MARK: - Private

    private let speechRecognizer = SFSpeechRecognizer(locale: Locale(identifier: "en-US"))
    private var recognitionRequest: SFSpeechAudioBufferRecognitionRequest?
    private var recognitionTask: SFSpeechRecognitionTask?
    private let audioEngine = AVAudioEngine()

    // MARK: - Authorization

    /// Request both Speech and Microphone permissions.
    /// Speech recognition requires explicit user consent.
    func requestAuthorization() {
        SFSpeechRecognizer.requestAuthorization { [weak self] status in
            Task { @MainActor in
                switch status {
                case .authorized:
                    self?.isAuthorized = true
                case .denied, .restricted, .notDetermined:
                    self?.isAuthorized = false
                    self?.error = "Speech recognition not authorized"
                @unknown default:
                    break
                }
            }
        }
    }

    // MARK: - Recording

    /// Starts live transcription from the current audio input.
    ///
    /// When HFP is routed to the glasses (via GlassesService.routeAudioToGlasses()),
    /// this captures from the glasses' 5-mic beamforming array at 8kHz mono.
    /// When HFP is not available, falls back to the phone's built-in mic.
    func startRecording() throws {
        // Cancel any in-progress task
        stopRecording()

        guard let recognizer = speechRecognizer, recognizer.isAvailable else {
            error = "Speech recognizer not available"
            return
        }

        // Create the recognition request
        let request = SFSpeechAudioBufferRecognitionRequest()
        request.shouldReportPartialResults = true
        // On-device recognition when available (iOS 17+), reduces latency
        request.requiresOnDeviceRecognition = false
        self.recognitionRequest = request

        // Configure audio engine input
        let inputNode = audioEngine.inputNode
        let recordingFormat = inputNode.outputFormat(forBus: 0)

        // Install a tap to feed audio buffers to the recognizer
        inputNode.installTap(
            onBus: 0,
            bufferSize: 1024,
            format: recordingFormat
        ) { [weak self] buffer, _ in
            self?.recognitionRequest?.append(buffer)
        }

        // Start the audio engine
        audioEngine.prepare()
        try audioEngine.start()

        // Begin recognition
        transcript = ""
        isRecording = true

        recognitionTask = recognizer.recognitionTask(with: request) { [weak self] result, error in
            Task { @MainActor in
                guard let self else { return }

                if let result {
                    self.transcript = result.bestTranscription.formattedString
                }

                if let error {
                    // Don't treat cancellation as an error
                    if (error as NSError).code != 216 { // 216 = recognition cancelled
                        self.error = "Transcription error: \(error.localizedDescription)"
                    }
                    self.stopRecording()
                }

                // Speech recognition has a ~60s limit per request;
                // if the result is final, stop gracefully
                if result?.isFinal == true {
                    self.stopRecording()
                }
            }
        }
    }

    /// Stops recording and finalizes the transcript.
    func stopRecording() {
        audioEngine.stop()
        audioEngine.inputNode.removeTap(onBus: 0)
        recognitionRequest?.endAudio()
        recognitionRequest = nil
        recognitionTask?.cancel()
        recognitionTask = nil
        isRecording = false
    }

    /// Returns the current transcript and resets for the next capture.
    func harvestTranscript() -> String {
        let captured = transcript
        transcript = ""
        return captured
    }
}
