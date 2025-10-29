import SwiftUI

public struct ProjectRow: View {
    public struct Actions {
        public var onOpen: () -> Void
        public var onNotes: () -> Void
        public var onEdit: () -> Void
        public var onMore: () -> Void
        public init(onOpen: @escaping () -> Void = {},
                    onNotes: @escaping () -> Void = {},
                    onEdit: @escaping () -> Void = {},
                    onMore: @escaping () -> Void = {}) {
            self.onOpen = onOpen
            self.onNotes = onNotes
            self.onEdit = onEdit
            self.onMore = onMore
        }
    }

    let title: String
    let tags: [String]
    let actions: Actions

    public init(title: String, tags: [String], actions: Actions = .init()) {
        self.title = title
        self.tags = tags
        self.actions = actions
    }

    public var body: some View {
        HStack(alignment: .top, spacing: 12) {
            // 1) Title column (flex)
            VStack(alignment: .leading, spacing: 0) {
                Text(title)
                    .font(.headline)
                    .foregroundStyle(.primary)
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            // 2) Tags column (flex)
            VStack(alignment: .leading, spacing: 0) {
                TagsWrap(tags: tags)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            // 3) Actions column (fixed, right aligned)
            HStack(spacing: 8) {
                Button(action: actions.onOpen) { Image(systemName: "arrow.up.right.square") }
                Button(action: actions.onNotes) { Image(systemName: "text.bubble") }
                Button(action: actions.onEdit) { Image(systemName: "square.and.pencil") }
                Button(action: actions.onMore) { Image(systemName: "plus.circle") }
            }
            .labelStyle(.iconOnly)
            .font(.body)
            .frame(minWidth: 140, maxHeight: 24, alignment: .topTrailing)
        }
        .padding(.vertical, 6)
    }
}

fileprivate struct TagChip: View {
    let text: String
    var body: some View {
        Text(text)
            .font(.caption)
            .foregroundStyle(.secondary)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(Capsule().fill(.quaternary))
    }
}

fileprivate struct TagsWrap: View {
    let tags: [String]
    var body: some View {
        FlowRow(spacing: 8) {
            ForEach(tags, id: \.self) { tag in
                TagChip(text: tag)
            }
        }
    }
}

#Preview("ProjectRow Option 1") {
    VStack(spacing: 12) {
        ProjectRow(
            title: "rdar://162173371 ([Oct Release][iPhone][Carrier Invoices/Disputes] …)",
            tags: ["Needs Scoping", "Needs Clarification", "QA Fix"]
        )
        ProjectRow(
            title: "Sonar Integration",
            tags: ["In Progress", "Enhancement", "High Priority", "Needs Organization", "Needs Clarification", "Due Soon"]
        )
    }
    .padding()
}
