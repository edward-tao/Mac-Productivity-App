//
//  DashboardComponents.swift
//  Productivity App Demo
//
//  Created by Jiayou Tao on 10/2/25.
//
// DashboardComponents.swift
import SwiftUI

// Compact floating icon button used in cards
public struct IconBubble: View {
    let systemName: String
    let action: () -> Void
    public init(_ systemName: String, action: @escaping () -> Void) { self.systemName = systemName; self.action = action }
    public var body: some View {
        Button(action: action) {
            Image(systemName: systemName)
                .imageScale(.medium)
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(.primary)
                .padding(8)
                .background(.regularMaterial)
                .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                .shadow(color: .black.opacity(0.1), radius: 1, y: 1)
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Tag Chips row
public struct ProjectTagsView: View {
    public var tags: [ProjectTag]
    public init(tags: [ProjectTag]) { self.tags = tags }
    public var body: some View {
        if tags.isEmpty { EmptyView() } else {
            FlowRow(spacing: 6) {
                ForEach(tags) { tag in
                    Text(tag.name)
                        .font(.caption).bold()
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(tag.category.tint.opacity(0.12))
                        .foregroundStyle(tag.category.tint)
                        .clipShape(Capsule())
                }
            }
        }
    }
}

// Simple flow layout for chips/toggles
public struct FlowLayout: Layout {
    public var spacing: CGFloat = 8
    public init(spacing: CGFloat = 8) { self.spacing = spacing }

    public func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        var width: CGFloat = 0, height: CGFloat = 0, lineHeight: CGFloat = 0
        let maxWidth = proposal.width ?? .infinity
        var x: CGFloat = 0
        for s in subviews {
            let sz = s.sizeThatFits(.unspecified)
            if x + sz.width > maxWidth { // wrap
                width = max(width, x)
                height += lineHeight + spacing
                x = 0; lineHeight = 0
            }
            x += sz.width + spacing
            lineHeight = max(lineHeight, sz.height)
        }
        width = max(width, x)
        height += lineHeight
        return CGSize(width: width, height: height)
    }

    public func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var x = bounds.minX
        var y = bounds.minY
        var lineHeight: CGFloat = 0
        for s in subviews {
            let sz = s.sizeThatFits(.unspecified)
            if x + sz.width > bounds.maxX { x = bounds.minX; y += lineHeight + spacing; lineHeight = 0 }
            s.place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(sz))
            x += sz.width + spacing
            lineHeight = max(lineHeight, sz.height)
        }
    }
}

// Convenience View wrapper to use FlowLayout inside ViewBuilder
public struct FlowRow<Content: View>: View {
    let spacing: CGFloat
    @ViewBuilder var content: Content
    public init(spacing: CGFloat = 8, @ViewBuilder content: () -> Content) {
        self.spacing = spacing
        self.content = content()
    }
    public var body: some View {
        FlowLayout(spacing: spacing) { content }
    }
}

public struct EditTagsPopover: View {
    @Binding var selection: Set<ProjectTag>
    public var onSave: (Set<ProjectTag>) -> Void
    @Environment(\.dismiss) private var dismiss
    public init(selection: Binding<Set<ProjectTag>>, onSave: @escaping (Set<ProjectTag>) -> Void) {
        self._selection = selection; self.onSave = onSave
    }
    public var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Edit Tags").font(.title3).bold()
            ForEach(ProjectTagCatalog.allByCategory, id: \.title) { group in
                VStack(alignment: .leading, spacing: 8) {
                    Text(group.title).font(.headline)
                    WrapToggles(options: group.tags, selection: $selection)
                }
            }
            HStack { Spacer(); Button("Save") { onSave(selection); dismiss() } }
        }
        .padding(16)
        .frame(width: 360)
    }
}

public struct WrapToggles: View {
    let options: [ProjectTag]
    @Binding var selection: Set<ProjectTag>
    public init(options: [ProjectTag], selection: Binding<Set<ProjectTag>>) { self.options = options; self._selection = selection }
    public var body: some View {
        FlowRow(spacing: 8) {
            ForEach(options) { opt in
                Toggle(isOn: Binding(
                    get: { selection.contains(opt) },
                    set: { isOn in
                        if isOn {
                            _ = selection.insert(opt)
                        } else {
                            selection.remove(opt)
                        }
                    }
                )) {
                    Text(opt.name)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                }
                .toggleStyle(.button)
                .tint(opt.category.tint)
            }
        }
    }
}

// 1) Card section wrapper with title
public struct SectionCard<Content: View, Accessory: View>: View {
    public var title: String
    @ViewBuilder public var accessory: Accessory
    @ViewBuilder public var content: Content

    // Primary initializer with accessory
    public init(title: String, @ViewBuilder accessory: () -> Accessory, @ViewBuilder content: () -> Content) {
        self.title = title
        self.accessory = accessory()
        self.content = content()
    }

    // Convenience initializer for when no accessory is provided
    public init(title: String, @ViewBuilder content: () -> Content) where Accessory == EmptyView {
        self.title = title
        self.accessory = EmptyView()
        self.content = content()
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text(title)
                    .font(.title2).bold()
                    .padding(.leading, 2) // small left padding as requested
                Spacer()
                accessory
            }
            content
                .padding(16)
                .background(.regularMaterial)
                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
    }
}

// 2) Adaptive grid for cards
public struct AdaptiveGrid<Content: View>: View {
    public var minItemWidth: CGFloat
    public var spacing: CGFloat
    @ViewBuilder public var content: Content
    public init(minItemWidth: CGFloat, spacing: CGFloat, @ViewBuilder content: () -> Content) {
        self.minItemWidth = minItemWidth; self.spacing = spacing; self.content = content()
    }
    public var body: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: minItemWidth), spacing: spacing)], spacing: spacing) {
            content
        }
    }
}

// 3) Project card with links
public struct ProjectCard: View {
    @Environment(\.openURL) private var openURL
    public var project: ProjectSummary
    public var onTap: (() -> Void)? = nil

    public var tagsProvider: ((ProjectSummary) -> Set<ProjectTag>)? = nil
    public var onUpdateTags: ((ProjectSummary, Set<ProjectTag>) -> Void)? = nil

    @State private var showingTagEditor = false
    @State private var tags: Set<ProjectTag> = []
    @State private var loaded = false

    public init(project: ProjectSummary, onTap: (() -> Void)? = nil, tagsProvider: ((ProjectSummary) -> Set<ProjectTag>)? = nil, onUpdateTags: ((ProjectSummary, Set<ProjectTag>) -> Void)? = nil) {
        self.project = project; self.onTap = onTap; self.tagsProvider = tagsProvider; self.onUpdateTags = onUpdateTags
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline) {
                Text(project.title)
                    .font(.headline)
                    .lineLimit(2)
                    .truncationMode(.tail)
                if let badge = project.badge { TagPill(text: badge) }
                IconBubble("tag") { showingTagEditor = true }
                Spacer()
            }

            ProjectTagsView(tags: Array(tags))

            HStack(spacing: 8) {
                ProgressView(value: project.progress)
                Text("\(Int(project.progress * 100))%")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            if let due = project.due {
                Label(due.formatted(date: .abbreviated, time: .omitted), systemImage: "calendar")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            HStack(spacing: 8) {
                if let url = project.link.omnifocusURL {
                    Button { openURL(url) } label: { Label("OmniFocus", systemImage: "link") }
                        .buttonStyle(.bordered)
                }
                if let url = project.link.notesURL {
                    Button { openURL(url) } label: { Label("Notes", systemImage: "note.text") }
                        .buttonStyle(.bordered)
                }
                if let url = project.link.notionURL {
                    Button { openURL(url) } label: { Label("Notion", systemImage: "link") }
                        .buttonStyle(.bordered)
                }
            }
        }
        .padding(16)
        .background(.thinMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .frame(minHeight: 150)
        .contentShape(Rectangle())
        .onTapGesture { onTap?() }
        .popover(isPresented: $showingTagEditor) {
            EditTagsPopover(selection: $tags) { newTags in
                onUpdateTags?(project, newTags)
            }
        }
        .onAppear {
            if !loaded { tags = tagsProvider?(project) ?? []; loaded = true }
        }
    }
}

// 4) Single event/reminder row
public struct EventRow: View {
    public var item: CalendarItem
    public var onTap: ((CalendarItem) -> Void)? = nil
    public init(item: CalendarItem, onTap: ((CalendarItem) -> Void)? = nil) { self.item = item; self.onTap = onTap }

    // Derive a consistent color per calendar/list name to make rows visually scannable.
    private var accentColor: Color {
        if let c = item.swiftUIColor { return c }
        let name = item.calendar
        let hash = abs(name.hashValue % 360)
        return Color(hue: Double(hash) / 360.0, saturation: 0.55, brightness: 0.9)
    }

    private var timeText: Text {
        // Helper pieces
        let weekday = Text(item.startsAt.formatted(.dateTime.weekday(.abbreviated)))
        let date = Text(item.startsAt.formatted(date: .abbreviated, time: .omitted))
        let prefix = weekday + Text(", ") + date

        if item.isAllDay {
            return prefix + Text(" • All‑day")
        } else if let end = item.endsAt {
            let timeRange = Text(item.startsAt, style: .time) + Text(" – ") + Text(end, style: .time)
            return prefix + Text(" • ") + timeRange
        } else {
            return prefix + Text(" • ") + Text(item.startsAt, style: .time)
        }
    }

    public var body: some View {
        HStack(alignment: .top, spacing: 12) {
            ZStack {
                Circle()
                    .fill(accentColor.opacity(0.15))
                    .frame(width: 28, height: 28)
                Image(systemName: item.statusSymbolName)
                    .imageScale(.medium)
                    .foregroundStyle(item.statusSymbolColor)
            }

            VStack(alignment: .leading, spacing: 6) {
                // Title + calendar/list tag
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text(item.title)
                        .font(.headline)
                        .lineLimit(2)
                        .fixedSize(horizontal: false, vertical: true)
                        .strikethrough(item.isCanceled, color: .secondary)
                        .foregroundStyle(item.isCanceled ? .secondary : .primary)

                    Spacer(minLength: 0)

                    // Calendar/List tag
                    Text(item.calendar)
                        .font(.caption).bold()
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(accentColor.opacity(0.15))
                        .foregroundStyle(accentColor)
                        .clipShape(Capsule())
                }

                // Time and optional location
                HStack(spacing: 8) {
                    Image(systemName: item.isReminder ? "alarm" : "clock")
                        .foregroundStyle(.secondary)
                    timeText
                        .font(.headline)
                        .monospacedDigit()
                        .foregroundStyle(item.isCanceled ? .secondary : .primary)

                    if let loc = item.location, !loc.isEmpty {
                        Text("•")
                            .foregroundStyle(.tertiary)
                        Image(systemName: "mappin.and.ellipse")
                            .foregroundStyle(.secondary)
                        Text(loc)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                            .truncationMode(.tail)
                    }
                }
            }

            Spacer(minLength: 0)
        }
        .padding(12)
        .background(.ultraThinMaterial)
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .strokeBorder(accentColor.opacity(0.15), lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        .contentShape(Rectangle())
        .onTapGesture { onTap?(item) }
    }
}

// 5) Tiny empty-state
public struct EmptyState: View {
    public var message: String
    public init(_ message: String) { self.message = message }
    public var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "tray")
            Text(message)
        }
        .font(.callout)
        .foregroundStyle(.secondary)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(.thinMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
    }
}

// Optional: badge used by ProjectCard
public struct TagPill: View {
    public var text: String
    public init(text: String) { self.text = text }
    public var body: some View {
        Text(text.uppercased())
            .font(.caption2).bold()
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .background(.quaternary)
            .clipShape(Capsule())
    }
}


public struct ActiveProjectRow: View {
    @Environment(\.openURL) private var openURL
    public var project: ProjectSummary
    public var tags: [ProjectTag] = []

    public init(project: ProjectSummary, tags: [ProjectTag] = []) {
        self.project = project
        self.tags = tags
    }

    public var body: some View {
        HStack(alignment: .top, spacing: 12) {
            // Column 1: Title + Due (flex)
            VStack(alignment: .leading, spacing: 4) {
                Text(project.title)
                    .font(.headline)
                    .multilineTextAlignment(.leading)
                    .lineLimit(nil)
                    .fixedSize(horizontal: false, vertical: true)
                if let due = project.due {
                    Text("Due: \(due.formatted(date: .abbreviated, time: .omitted))")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            // Column 2: Tags (flex)
            VStack(alignment: .leading, spacing: 0) {
                if !tags.isEmpty {
                    ProjectTagsView(tags: tags)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            // Column 3: Actions (fixed width, top aligned)
            HStack(spacing: 8) {
                if let url = project.link.omnifocusURL {
                    Button {
                        openURL(url)
                    } label: {
                        Image(systemName: "arrow.up.right.square")
                            .accessibilityLabel("Open in OmniFocus")
                    }
                    .buttonStyle(.borderless)
                }
                Button {
                    if let url = project.link.notesURL { openURL(url) } else { print("Open in Apple Notes tapped for \(project.title)") }
                } label: {
                    Image(systemName: "note.text")
                        .accessibilityLabel("Open in Apple Notes")
                }
                .buttonStyle(.borderless)

                Button {
                    if let url = project.link.notionURL { openURL(url) } else { print("Open in Notion tapped for \(project.title)") }
                } label: {
                    Image(systemName: "square.and.pencil")
                        .accessibilityLabel("Open in Notion")
                }
                .buttonStyle(.borderless)

                Button {
                    print("Add Quick Note tapped for \(project.title)")
                } label: {
                    Image(systemName: "plus.bubble")
                        .accessibilityLabel("Add Quick Note")
                }
                .buttonStyle(.borderless)
            }
            .frame(minWidth: 140, maxHeight: 24, alignment: .topTrailing)
        }
        .padding(8)
        .background(.thickMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
    }
}

public struct CreateProjectSheet: View {
    public var onCreate: (ProjectSummary) -> Void
    @Environment(\.dismiss) private var dismiss

    @State private var title = ""
    @State private var area = "Work"
    @State private var due: Date? = nil
    @State private var subtasks: [String] = []

    public var body: some View {
        VStack {
            Text("New Project").font(.title2).bold()
            Form {
                TextField("Project title", text: $title)
                Picker("Area", selection: $area) {
                    Text("Work").tag("Work")
                    Text("Personal").tag("Personal")
                }
                DatePicker(
                    "Due date",
                    selection: Binding(
                        get: { due ?? Date() },
                        set: { newValue in due = newValue }
                    ),
                    displayedComponents: .date
                )
            }
            HStack {
                Spacer()
                Button("Cancel") { dismiss() }
                Button("Create") {
                    let new = ProjectSummary(
                        title: title,
                        area: area,
                        due: due,
                        progress: 0,
                        link: ProjectLink(),  // fill URLs later
                        badge: nil
                    )
                    onCreate(new)
                    dismiss()
                }
                .disabled(title.isEmpty)
            }
        }
        .padding()
    }
}

