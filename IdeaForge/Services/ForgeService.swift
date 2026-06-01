import Foundation

/// Calls the Anthropic API to enrich a raw idea into a structured brief
/// and generate a Mermaid diagram.
final class ForgeService {

    // MARK: - Configuration

    /// API key should be stored in Keychain for production.
    /// For development, set via environment variable or config file.
    private let apiKey: String
    private let model = "claude-sonnet-4-20250514"
    private let endpoint = URL(string: "https://api.anthropic.com/v1/messages")!

    init(apiKey: String = "") {
        // Attempt to read from environment or plist; empty string = user must configure
        self.apiKey = apiKey.isEmpty
            ? (ProcessInfo.processInfo.environment["ANTHROPIC_API_KEY"] ?? "")
            : apiKey
    }

    // MARK: - Brief Generation

    /// Generates a structured IdeaBrief from a raw transcript.
    func generateBrief(
        idea: String,
        category: IdeaCategory,
        title: String? = nil
    ) async throws -> IdeaBrief {
        let prompt = """
        You are an expert creative technologist and product strategist. \
        A creative professional captured this raw idea via voice on Meta Ray-Ban glasses: "\(idea)"

        Category: \(category.rawValue)\(title.map { "\nWorking title: \($0)" } ?? "")

        Generate a structured idea brief as JSON:
        {
          "title": "compelling name for the idea",
          "hook": "one-sentence punchy description (max 12 words)",
          "problem": "the core problem or opportunity (2-3 sentences)",
          "solution": "how this idea addresses it (2-3 sentences)",
          "mechanics": "how it technically or functionally works (2-3 sentences)",
          "differentiation": "what makes this novel or unique (1-2 sentences)",
          "nextSteps": ["3-5 concrete next actions"],
          "tags": ["4-6 relevant concept tags"],
          "highlightTag": "single most important concept tag"
        }

        Return ONLY valid JSON. No markdown. No explanation.
        """

        let responseText = try await callAPI(prompt: prompt)
        let cleaned = responseText
            .replacingOccurrences(of: "```json", with: "")
            .replacingOccurrences(of: "```", with: "")
            .trimmingCharacters(in: .whitespacesAndNewlines)

        guard let data = cleaned.data(using: .utf8) else {
            throw ForgeError.invalidResponse
        }

        return try JSONDecoder().decode(IdeaBrief.self, from: data)
    }

    // MARK: - Diagram Generation

    /// Generates Mermaid diagram syntax for the given idea and artifact type.
    func generateDiagram(
        idea: String,
        artifactType: ArtifactType
    ) async throws -> String {
        let typeInstructions: [ArtifactType: String] = [
            .flowchart: "a detailed flowchart using \"flowchart TD\" showing the system flow, key decisions, and major components",
            .sequence: "a sequence diagram using \"sequenceDiagram\" showing how actors/components interact",
            .journey: "a user journey using \"journey\" with a title, showing 3-5 sections with scored steps",
            .er: "an entity relationship diagram using \"erDiagram\" showing key data entities and relationships",
            .mindmap: "a mind map using \"mindmap\" with the central concept and 4-6 branches of sub-ideas"
        ]

        let instruction = typeInstructions[artifactType] ?? typeInstructions[.flowchart]!

        let prompt = """
        You are a senior technical architect. Based on this idea: "\(idea)"

        Generate \(instruction).

        Requirements:
        - Valid Mermaid.js syntax only
        - Specific to this idea, not generic
        - 8-14 meaningful nodes/steps
        - Descriptive, clear labels
        - No external URLs or special characters that break parsing

        Return ONLY the raw Mermaid code. No markdown fences. No explanation.
        """

        let responseText = try await callAPI(prompt: prompt)
        return responseText
            .replacingOccurrences(of: "```mermaid", with: "")
            .replacingOccurrences(of: "```", with: "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }

    // MARK: - Forge (Brief + Diagram in parallel)

    /// Runs brief and diagram generation concurrently.
    func forge(idea: inout Idea) async throws {
        idea.status = .forging

        async let briefTask = generateBrief(
            idea: idea.rawTranscript,
            category: idea.category,
            title: idea.title
        )
        async let diagramTask = generateDiagram(
            idea: idea.rawTranscript,
            artifactType: idea.artifactType
        )

        let (brief, diagram) = try await (briefTask, diagramTask)

        idea.brief = brief
        idea.title = brief.title
        idea.mermaidDiagram = diagram
        idea.status = .forged
    }

    // MARK: - API Call

    private func callAPI(prompt: String) async throws -> String {
        guard !apiKey.isEmpty else {
            throw ForgeError.missingAPIKey
        }

        var request = URLRequest(url: endpoint)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue(apiKey, forHTTPHeaderField: "x-api-key")
        request.setValue("2023-06-01", forHTTPHeaderField: "anthropic-version")

        let body: [String: Any] = [
            "model": model,
            "max_tokens": 1024,
            "messages": [
                ["role": "user", "content": prompt]
            ]
        ]

        request.httpBody = try JSONSerialization.data(withJSONObject: body)

        let (data, response) = try await URLSession.shared.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse else {
            throw ForgeError.networkError
        }

        guard httpResponse.statusCode == 200 else {
            let errorBody = String(data: data, encoding: .utf8) ?? "Unknown error"
            throw ForgeError.apiError(statusCode: httpResponse.statusCode, body: errorBody)
        }

        // Parse the Anthropic response format
        guard let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
              let content = json["content"] as? [[String: Any]] else {
            throw ForgeError.invalidResponse
        }

        // Concatenate all text blocks
        let text = content
            .filter { ($0["type"] as? String) == "text" }
            .compactMap { $0["text"] as? String }
            .joined()

        return text
    }

    // MARK: - Errors

    enum ForgeError: LocalizedError {
        case missingAPIKey
        case invalidResponse
        case networkError
        case apiError(statusCode: Int, body: String)

        var errorDescription: String? {
            switch self {
            case .missingAPIKey:
                return "Anthropic API key not configured. Set ANTHROPIC_API_KEY in environment."
            case .invalidResponse:
                return "Could not parse API response."
            case .networkError:
                return "Network request failed."
            case .apiError(let code, let body):
                return "API error \(code): \(body)"
            }
        }
    }
}
