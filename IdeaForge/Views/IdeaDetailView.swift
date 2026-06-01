import SwiftUI

struct IdeaDetailView: View {
    let idea: Idea
    @EnvironmentObject var ideaStore: IdeaStore
    @Environment(\.dismiss) var dismiss
    @State private var copiedToast: Bool = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {

                    // ── Title ──
                    if let brief = idea.brief {
                        Text(brief.title)
                            .font(.system(size: 26, weight: .bold, design: .serif))
                            .foregroundColor(Color("Volt"))

                        // Hook
                        Text(brief.hook)
                            .font(.system(size: 15))
                            .foregroundColor(.secondary)
                            .padding(12)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(Color.white.opacity(0.04))
                            .overlay(
                                Rectangle()
                                    .fill(Color("Volt"))
                                    .frame(width: 3),
                                alignment: .leading
                            )
                            .clipShape(RoundedRectangle(cornerRadius: 6))

                        // Sections
                        briefSection(label: "PROBLEM / OPPORTUNITY", body: brief.problem)
                        briefSection(label: "SOLUTION", body: brief.solution)
                        briefSection(label: "MECHANICS", body: brief.mechanics)
                        briefSection(label: "DIFFERENTIATION", body: brief.differentiation)

                        // Next Steps
                        VStack(alignment: .leading, spacing: 8) {
                            sectionLabel("NEXT STEPS")
                            ForEach(Array(brief.nextSteps.enumerated()), id: \.offset) { idx, step in
                                HStack(alignment: .top, spacing: 10) {
                                    Text("\(idx + 1)")
                                        .font(.system(size: 10, weight: .bold, design: .monospaced))
                                        .foregroundColor(Color("Volt"))
                                        .frame(width: 22, height: 22)
                                        .background(Color("Volt").opacity(0.12))
                                        .clipShape(RoundedRectangle(cornerRadius: 4))

                                    Text(step)
                                        .font(.system(size: 14))
                                        .foregroundColor(.secondary)
                                }
                            }
                        }

                        // Tags
                        VStack(alignment: .leading, spacing: 8) {
                            sectionLabel("TAGS")
                            FlowLayout(spacing: 6) {
                                ForEach(brief.tags, id: \.self) { tag in
                                    Text(tag)
                                        .font(.system(size: 11, weight: .medium, design: .monospaced))
                                        .padding(.horizontal, 10)
                                        .padding(.vertical, 5)
                                        .background(
                                            tag == brief.highlightTag
                                                ? Color("Volt").opacity(0.15)
                                                : Color.white.opacity(0.04)
                                        )
                                        .foregroundColor(
                                            tag == brief.highlightTag
                                                ? Color("Volt")
                                                : .secondary
                                        )
                                        .clipShape(RoundedRectangle(cornerRadius: 4))
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 4)
                                                .stroke(
                                                    tag == brief.highlightTag
                                                        ? Color("Volt").opacity(0.5)
                                                        : Color.white.opacity(0.06)
                                                )
                                        )
                                }
                            }
                        }
                    } else {
                        // Raw idea (not yet forged)
                        Text(idea.rawTranscript)
                            .font(.system(size: 16))
                            .foregroundColor(.white)
                    }

                    // ── Mermaid Code ──
                    if let diagram = idea.mermaidDiagram {
                        VStack(alignment: .leading, spacing: 8) {
                            sectionLabel("DIAGRAM · MERMAID")

                            Text(diagram)
                                .font(.system(size: 11, design: .monospaced))
                                .foregroundColor(.secondary)
                                .padding(12)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .background(Color.white.opacity(0.03))
                                .clipShape(RoundedRectangle(cornerRadius: 8))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 8)
                                        .stroke(Color.white.opacity(0.06))
                                )
                        }
                    }

                    // ── Capture Meta ──
                    HStack(spacing: 12) {
                        metaPill(idea.captureSource.rawValue)
                        metaPill(idea.category.rawValue)
                        metaPill(idea.artifactType.rawValue)
                    }

                    Text(idea.capturedAt, style: .date)
                        .font(.system(size: 10, design: .monospaced))
                        .foregroundColor(.gray)
                }
                .padding(.horizontal, 20)
                .padding(.top, 8)
                .padding(.bottom, 40)
            }
            .background(Color.black)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Close") { dismiss() }
                        .font(.system(size: 13, weight: .medium))
                }

                ToolbarItem(placement: .navigationBarTrailing) {
                    Menu {
                        Button(action: copyMermaid) {
                            Label("Copy Mermaid", systemImage: "doc.on.doc")
                        }
                        Button(action: copyMarkdown) {
                            Label("Export Markdown", systemImage: "arrow.down.doc")
                        }
                        ShareLink(
                            item: ideaStore.exportMarkdown(idea),
                            subject: Text(idea.title ?? "Idea"),
                            message: Text("Forged with IdeaForge")
                        ) {
                            Label("Share", systemImage: "square.and.arrow.up")
                        }
                    } label: {
                        Image(systemName: "ellipsis.circle")
                    }
                }
            }
            .overlay(alignment: .bottom) {
                if copiedToast {
                    Text("Copied!")
                        .font(.system(size: 11, weight: .bold, design: .monospaced))
                        .foregroundColor(.black)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 8)
                        .background(Color("Volt"))
                        .clipShape(Capsule())
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                        .padding(.bottom, 20)
                }
            }
        }
    }

    // MARK: - Actions

    private func copyMermaid() {
        guard let diagram = idea.mermaidDiagram else { return }
        UIPasteboard.general.string = diagram
        showToast()
    }

    private func copyMarkdown() {
        UIPasteboard.general.string = ideaStore.exportMarkdown(idea)
        showToast()
    }

    private func showToast() {
        withAnimation(.spring()) { copiedToast = true }
        DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
            withAnimation { copiedToast = false }
        }
    }

    // MARK: - Helpers

    private func briefSection(label: String, body: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            sectionLabel(label)
            Text(body)
                .font(.system(size: 14))
                .foregroundColor(.secondary)
                .lineSpacing(4)
        }
    }

    private func sectionLabel(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 8, weight: .bold, design: .monospaced))
            .tracking(2)
            .foregroundColor(.cyan)
    }

    private func metaPill(_ text: String) -> some View {
        Text(text.uppercased())
            .font(.system(size: 9, weight: .bold, design: .monospaced))
            .tracking(0.5)
            .foregroundColor(Color("Volt"))
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(Color("Volt").opacity(0.1))
            .clipShape(RoundedRectangle(cornerRadius: 4))
            .overlay(
                RoundedRectangle(cornerRadius: 4)
                    .stroke(Color("Volt").opacity(0.3))
            )
    }
}

/// Simple flow layout for wrapping tags.
struct FlowLayout: Layout {
    var spacing: CGFloat = 6

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let result = layout(proposal: proposal, subviews: subviews)
        return result.size
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let result = layout(proposal: proposal, subviews: subviews)
        for (index, subview) in subviews.enumerated() {
            subview.place(at: CGPoint(
                x: bounds.minX + result.positions[index].x,
                y: bounds.minY + result.positions[index].y
            ), proposal: .unspecified)
        }
    }

    private func layout(proposal: ProposedViewSize, subviews: Subviews) -> (size: CGSize, positions: [CGPoint]) {
        let maxWidth = proposal.width ?? .infinity
        var positions: [CGPoint] = []
        var x: CGFloat = 0
        var y: CGFloat = 0
        var rowHeight: CGFloat = 0

        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if x + size.width > maxWidth, x > 0 {
                x = 0
                y += rowHeight + spacing
                rowHeight = 0
            }
            positions.append(CGPoint(x: x, y: y))
            rowHeight = max(rowHeight, size.height)
            x += size.width + spacing
        }

        return (CGSize(width: maxWidth, height: y + rowHeight), positions)
    }
}
