import SwiftUI

struct VaultView: View {
    @EnvironmentObject var ideaStore: IdeaStore
    @State private var selectedIdea: Idea?

    var body: some View {
        NavigationStack {
            Group {
                if ideaStore.ideas.isEmpty {
                    emptyState
                } else {
                    ideaList
                }
            }
            .background(Color.black)
            .navigationTitle("Vault")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    Text("VAULT")
                        .font(.system(size: 12, weight: .bold, design: .monospaced))
                        .tracking(1.5)
                        .foregroundColor(.white)
                }
            }
            .sheet(item: $selectedIdea) { idea in
                IdeaDetailView(idea: idea)
            }
        }
    }

    private var emptyState: some View {
        VStack(spacing: 12) {
            Image(systemName: "tray")
                .font(.system(size: 32))
                .foregroundColor(.gray.opacity(0.4))
            Text("No ideas yet")
                .font(.system(size: 11, weight: .medium, design: .monospaced))
                .foregroundColor(.gray)
            Text("Capture your first idea from the Capture tab")
                .font(.system(size: 13))
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var ideaList: some View {
        ScrollView {
            LazyVStack(spacing: 10) {
                ForEach(ideaStore.ideas) { idea in
                    Button { selectedIdea = idea } label: {
                        IdeaRow(idea: idea)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 8)
            .padding(.bottom, 32)
        }
    }
}

struct IdeaRow: View {
    let idea: Idea

    var body: some View {
        HStack(spacing: 12) {
            Circle()
                .fill(Color("Volt"))
                .frame(width: 8, height: 8)

            VStack(alignment: .leading, spacing: 3) {
                Text(idea.title ?? idea.rawTranscript.prefix(60).description)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(.white)
                    .lineLimit(1)

                HStack(spacing: 6) {
                    Text(idea.category.rawValue.uppercased())
                        .font(.system(size: 8, weight: .bold, design: .monospaced))
                        .tracking(0.8)
                        .foregroundColor(Color("Volt"))
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Color("Volt").opacity(0.12))
                        .clipShape(RoundedRectangle(cornerRadius: 3))

                    Text(idea.capturedAt, style: .relative)
                        .font(.system(size: 10, design: .monospaced))
                        .foregroundColor(.secondary)
                }
            }

            Spacer()

            statusBadge
        }
        .padding(14)
        .background(Color.white.opacity(0.03))
        .clipShape(RoundedRectangle(cornerRadius: 10))
        .overlay(
            RoundedRectangle(cornerRadius: 10)
                .stroke(Color.white.opacity(0.06))
        )
    }

    @ViewBuilder
    private var statusBadge: some View {
        switch idea.status {
        case .captured:
            Image(systemName: "waveform")
                .foregroundColor(.secondary)
        case .forging:
            ProgressView()
                .progressViewStyle(.circular)
                .scaleEffect(0.7)
        case .forged, .saved:
            Image(systemName: "checkmark.circle.fill")
                .foregroundColor(Color("Volt"))
        }
    }
}
