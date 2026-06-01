import Foundation
import SwiftUI

/// Persists ideas locally using JSON file storage.
/// In production, consider Core Data or SwiftData for richer querying.
@MainActor
final class IdeaStore: ObservableObject {

    @Published var ideas: [Idea] = []

    private let storageURL: URL

    init() {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
        self.storageURL = docs.appendingPathComponent("ideaforge_vault.json")
        load()
    }

    // MARK: - CRUD

    func add(_ idea: Idea) {
        ideas.insert(idea, at: 0)
        save()
    }

    func update(_ idea: Idea) {
        if let idx = ideas.firstIndex(where: { $0.id == idea.id }) {
            ideas[idx] = idea
            save()
        }
    }

    func delete(_ idea: Idea) {
        ideas.removeAll { $0.id == idea.id }
        save()
    }

    // MARK: - Queries

    var recentIdeas: [Idea] {
        Array(ideas.prefix(10))
    }

    var forgedIdeas: [Idea] {
        ideas.filter { $0.status == .forged || $0.status == .saved }
    }

    // MARK: - Persistence

    private func save() {
        do {
            let data = try JSONEncoder().encode(ideas)
            try data.write(to: storageURL, options: .atomic)
        } catch {
            print("⚠️ Failed to save ideas: \(error)")
        }
    }

    private func load() {
        guard FileManager.default.fileExists(atPath: storageURL.path) else { return }
        do {
            let data = try Data(contentsOf: storageURL)
            ideas = try JSONDecoder().decode([Idea].self, from: data)
        } catch {
            print("⚠️ Failed to load ideas: \(error)")
        }
    }

    // MARK: - Export

    /// Exports a single idea as a Markdown note (same format as the Web App).
    func exportMarkdown(_ idea: Idea) -> String {
        guard let brief = idea.brief else {
            return "# \(idea.title ?? "Untitled Idea")\n\n\(idea.rawTranscript)"
        }

        var md = """
        # \(brief.title)

        > \(brief.hook)

        ## Problem / Opportunity
        \(brief.problem)

        ## Solution
        \(brief.solution)

        ## How It Works
        \(brief.mechanics)

        ## Differentiation
        \(brief.differentiation)

        ## Next Steps
        \(brief.nextSteps.enumerated().map { "\($0.offset + 1). \($0.element)" }.joined(separator: "\n"))

        ## Tags
        \(brief.tags.joined(separator: ", "))
        """

        if let diagram = idea.mermaidDiagram {
            md += """

            \n## Diagram (Mermaid)
            ```mermaid
            \(diagram)
            ```
            """
        }

        return md
    }
}
