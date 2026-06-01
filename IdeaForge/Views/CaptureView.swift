import SwiftUI

struct CaptureView: View {
    @EnvironmentObject var glassesService: GlassesService
    @EnvironmentObject var ideaStore: IdeaStore
    @StateObject private var transcription = TranscriptionService()

    @State private var selectedCategory: IdeaCategory = .product
    @State private var selectedArtifact: ArtifactType = .flowchart
    @State private var workingTitle: String = ""
    @State private var isForging: Bool = false
    @State private var forgedIdea: Idea?
    @State private var showDetail: Bool = false

    private let forgeService = ForgeService()

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {

                    // ── Glasses Connection Status ──
                    GlassesStatusBar()

                    // ── Mic Capture Zone ──
                    VStack(spacing: 16) {
                        sectionLabel("CAPTURE")

                        Button(action: toggleRecording) {
                            VStack(spacing: 12) {
                                ZStack {
                                    Circle()
                                        .fill(transcription.isRecording
                                              ? Color.red.opacity(0.15)
                                              : Color("Volt").opacity(0.12))
                                        .frame(width: 80, height: 80)

                                    if transcription.isRecording {
                                        Circle()
                                            .stroke(Color.red, lineWidth: 3)
                                            .frame(width: 80, height: 80)
                                            .scaleEffect(1.15)
                                            .opacity(0.5)
                                            .animation(
                                                .easeInOut(duration: 1).repeatForever(),
                                                value: transcription.isRecording
                                            )
                                    }

                                    Image(systemName: transcription.isRecording ? "stop.fill" : "mic.fill")
                                        .font(.system(size: 28, weight: .semibold))
                                        .foregroundColor(transcription.isRecording ? .red : Color("Volt"))
                                }

                                Text(transcription.isRecording ? "Recording... tap to stop" : "Tap to capture idea")
                                    .font(.system(size: 14, weight: .medium))
                                    .foregroundColor(.secondary)

                                if glassesService.isAudioRouted {
                                    Label("RAY-BAN MIC", systemImage: "antenna.radiowaves.left.and.right")
                                        .font(.system(size: 10, weight: .semibold, design: .monospaced))
                                        .foregroundColor(Color("Volt"))
                                } else {
                                    Label("PHONE MIC", systemImage: "iphone")
                                        .font(.system(size: 10, weight: .semibold, design: .monospaced))
                                        .foregroundColor(.secondary)
                                }
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 24)
                            .background(
                                RoundedRectangle(cornerRadius: 14)
                                    .strokeBorder(
                                        transcription.isRecording ? Color.red : Color.white.opacity(0.08),
                                        style: StrokeStyle(lineWidth: 1, dash: [6])
                                    )
                            )
                            .background(Color.white.opacity(0.03))
                            .clipShape(RoundedRectangle(cornerRadius: 14))
                        }
                        .buttonStyle(.plain)
                    }

                    // ── Live Transcript ──
                    if !transcription.transcript.isEmpty {
                        VStack(alignment: .leading, spacing: 8) {
                            sectionLabel("TRANSCRIPT")

                            Text(transcription.transcript)
                                .font(.system(size: 16))
                                .foregroundColor(.white)
                                .lineSpacing(4)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(14)
                                .background(Color.white.opacity(0.04))
                                .clipShape(RoundedRectangle(cornerRadius: 10))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 10)
                                        .stroke(Color.white.opacity(0.06))
                                )
                        }
                    }

                    // ── Meta Fields ──
                    VStack(spacing: 12) {
                        HStack(spacing: 12) {
                            VStack(alignment: .leading, spacing: 4) {
                                fieldLabel("CATEGORY")
                                Picker("Category", selection: $selectedCategory) {
                                    ForEach(IdeaCategory.allCases, id: \.self) { cat in
                                        Text(cat.rawValue).tag(cat)
                                    }
                                }
                                .pickerStyle(.menu)
                                .tint(Color("Volt"))
                            }

                            VStack(alignment: .leading, spacing: 4) {
                                fieldLabel("ARTIFACT")
                                Picker("Artifact", selection: $selectedArtifact) {
                                    ForEach(ArtifactType.allCases, id: \.self) { art in
                                        Text(art.rawValue).tag(art)
                                    }
                                }
                                .pickerStyle(.menu)
                                .tint(Color("Volt"))
                            }
                        }

                        VStack(alignment: .leading, spacing: 4) {
                            fieldLabel("WORKING TITLE (OPTIONAL)")
                            TextField("Name your idea...", text: $workingTitle)
                                .textFieldStyle(.plain)
                                .font(.system(size: 14))
                                .padding(10)
                                .background(Color.white.opacity(0.04))
                                .clipShape(RoundedRectangle(cornerRadius: 8))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 8)
                                        .stroke(Color.white.opacity(0.06))
                                )
                        }
                    }

                    // ── Forge Button ──
                    Button(action: forgeIdea) {
                        HStack(spacing: 8) {
                            if isForging {
                                ProgressView()
                                    .progressViewStyle(.circular)
                                    .tint(.black)
                            }
                            Text(isForging ? "FORGING..." : "⚡ FORGE IDEA")
                                .font(.system(size: 13, weight: .bold, design: .monospaced))
                                .tracking(1.5)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .background(Color("Volt"))
                        .foregroundColor(.black)
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                    }
                    .disabled(transcription.transcript.isEmpty || isForging)
                    .opacity(transcription.transcript.isEmpty ? 0.4 : 1)
                }
                .padding(.horizontal, 20)
                .padding(.top, 8)
                .padding(.bottom, 32)
            }
            .background(Color.black)
            .navigationTitle("IdeaForge")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    HStack(spacing: 6) {
                        Circle()
                            .fill(Color("Volt"))
                            .frame(width: 8, height: 8)
                        Text("IDEAFORGE")
                            .font(.system(size: 12, weight: .bold, design: .monospaced))
                            .tracking(1.5)
                            .foregroundColor(Color("Volt"))
                    }
                }
            }
            .onAppear {
                transcription.requestAuthorization()
                if glassesService.registrationState == .registered {
                    glassesService.routeAudioToGlasses()
                }
            }
            .sheet(isPresented: $showDetail) {
                if let idea = forgedIdea {
                    IdeaDetailView(idea: idea)
                }
            }
        }
    }

    // MARK: - Actions

    private func toggleRecording() {
        if transcription.isRecording {
            transcription.stopRecording()
        } else {
            // Route to glasses if connected
            if glassesService.registrationState == .registered {
                glassesService.routeAudioToGlasses()
            }
            try? transcription.startRecording()
        }
    }

    private func forgeIdea() {
        guard !transcription.transcript.isEmpty else { return }

        let rawText = transcription.harvestTranscript()

        var idea = Idea(
            rawTranscript: rawText,
            category: selectedCategory,
            artifactType: selectedArtifact,
            captureSource: glassesService.isAudioRouted ? .glassesMic : .phoneMic
        )
        idea.title = workingTitle.isEmpty ? nil : workingTitle

        isForging = true

        Task {
            do {
                try await forgeService.forge(idea: &idea)
                ideaStore.add(idea)
                forgedIdea = idea
                showDetail = true
                workingTitle = ""
            } catch {
                // Show error inline
                print("Forge error: \(error)")
            }
            isForging = false
        }
    }

    // MARK: - Label Helpers

    private func sectionLabel(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 9, weight: .bold, design: .monospaced))
            .tracking(2)
            .foregroundColor(.secondary)
    }

    private func fieldLabel(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 8, weight: .bold, design: .monospaced))
            .tracking(1.5)
            .foregroundColor(.secondary)
    }
}
