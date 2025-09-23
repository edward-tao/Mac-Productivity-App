import SwiftUI

// MARK: - Helpers
extension ProjectSummary {
    /// Try to extract the OmniFocus project identifier from the deep link.
    /// Falls back to the visible title if no ID can be found.
    var omniFocusIdentifierForFetch: String {
        if let url = link.omnifocusURL {
            let last = url.lastPathComponent
            if !last.isEmpty { return last }
        }
        return title
    }
}

// Provide optional children to satisfy OutlineGroup's API
extension TaskNode {
    var childrenOrNil: [TaskNode]? {
        children.isEmpty ? nil : children
    }
}

// MARK: - Row
struct OFTaskRow: View {
    let node: TaskNode
    var body: some View {
        let t = node.task
        HStack(spacing: 8) {
            Image(systemName: t.completed ? "checkmark.circle.fill" : "circle")
                .foregroundStyle(t.completed ? .green : .secondary)
            Text(t.name)
                .foregroundStyle(t.completed ? .secondary : .primary)
            Spacer()
        }
        .padding(.vertical, 2)
    }
}
struct OmniFocusProjectTasksSheet: View {
    let project: ProjectSummary
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL

    @State private var isLoading = true
    @State private var errorMessage: String? = nil
    @State private var roots: [TaskNode] = []

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Header
            HStack(alignment: .firstTextBaseline, spacing: 12) {
                Text(project.title)
                    .font(.title3.weight(.semibold))
                    .multilineTextAlignment(.leading)
                    .lineLimit(nil)
                    .fixedSize(horizontal: false, vertical: true)
                    .layoutPriority(1)

                Spacer(minLength: 8)
            }
            .padding(.trailing, 4)

            Group {
                if isLoading {
                    ProgressView("Loading tasks…")
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
                } else if let err = errorMessage {
                    VStack(spacing: 8) {
                        Image(systemName: "exclamationmark.triangle.fill").foregroundStyle(.yellow)
                        Text(err).multilineTextAlignment(.center)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
                } else {
                    ScrollView {
                        OutlineGroup(roots, children: \.childrenOrNil) { node in
                            OFTaskRow(node: node)
                                .padding(.leading, 4)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.trailing, 4)
                        .environment(\.font, .body)
                        .contentMargins(.horizontal, 4)
                        .padding(.horizontal, 12)
                        .padding(.bottom, 16)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                    .scrollIndicators(.visible)
                    .scrollBounceBehavior(.basedOnSize)
                } 
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .padding(20)
        .frame(width: 720, height: 560)
        .background(
            Color(nsColor: .windowBackgroundColor),
            in: RoundedRectangle(cornerRadius: 12, style: .continuous)
        )
        .presentationSizing(.fitted)   // macOS 14+
        .onAppear { load() }
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("Close") { dismiss() }
            }
            ToolbarItem(placement: .confirmationAction) {
                if let url = project.link.omnifocusURL {
                    Button { openURL(url) } label: {
                        Label("Open in OmniFocus", systemImage: "arrow.up.right.square")
                    }
                }
            }
        }
    }

    private func load() {
        isLoading = true
        errorMessage = nil
        Task {
            do {
                let ident = project.omniFocusIdentifierForFetch
                let flat = try OmniFocusService.fetchHierarchicalTasks(inProjectID: ident)
                let r = OmniFocusService.buildTaskTree(from: flat)
                await MainActor.run {
                    self.roots = r
                    self.isLoading = false
                }
            } catch {
                await MainActor.run {
                    self.errorMessage = error.localizedDescription
                    self.isLoading = false
                }
            }
        }
    }
}
// MARK: - Sheet

