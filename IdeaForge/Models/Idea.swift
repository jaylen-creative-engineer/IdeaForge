import Foundation

/// A captured idea with metadata, AI-generated brief, and diagram
struct Idea: Identifiable, Codable {
    let id: UUID
    var rawTranscript: String
    var title: String?
    var category: IdeaCategory
    var artifactType: ArtifactType
    var capturedAt: Date
    var captureSource: CaptureSource
    var brief: IdeaBrief?
    var mermaidDiagram: String?
    var status: IdeaStatus

    init(
        rawTranscript: String,
        category: IdeaCategory = .product,
        artifactType: ArtifactType = .flowchart,
        captureSource: CaptureSource = .glassesMic
    ) {
        self.id = UUID()
        self.rawTranscript = rawTranscript
        self.category = category
        self.artifactType = artifactType
        self.capturedAt = Date()
        self.captureSource = captureSource
        self.status = .captured
        self.title = nil
        self.brief = nil
        self.mermaidDiagram = nil
    }
}

enum IdeaCategory: String, Codable, CaseIterable {
    case product = "Product"
    case technology = "Technology"
    case service = "Service"
    case feature = "Feature"
    case system = "System / Architecture"
    case experience = "UX / Experience"
}

enum ArtifactType: String, Codable, CaseIterable {
    case flowchart = "Flowchart"
    case sequence = "Sequence Diagram"
    case journey = "User Journey"
    case er = "Entity Diagram"
    case mindmap = "Mind Map"
}

enum CaptureSource: String, Codable {
    case glassesMic = "Ray-Ban Mic"
    case phoneMic = "Phone Mic"
    case typed = "Typed"
}

enum IdeaStatus: String, Codable {
    case captured    // Raw transcript only
    case forging     // AI processing in progress
    case forged      // Brief + diagram generated
    case saved       // Persisted to vault
}

/// AI-generated structured brief
struct IdeaBrief: Codable {
    let title: String
    let hook: String
    let problem: String
    let solution: String
    let mechanics: String
    let differentiation: String
    let nextSteps: [String]
    let tags: [String]
    let highlightTag: String
}
