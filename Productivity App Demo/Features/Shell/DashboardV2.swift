// DashboardV2.swift
/**
 This view for "Work Dashboard"
 */


import SwiftUI

struct DashboardV2: View {
    private static let sharedVM = DashboardViewModel()
    private static var didLoadOnce = false
    
    @StateObject private var vm: DashboardViewModel   // 👈 own the VM (injectable)
    @State private var showCreateProject = false
    @State private var selectedProject: ProjectSummary? = nil
    @StateObject private var tagStore = ProjectTagStore()
    @State private var hasLoaded = false
    @State private var selectedTags: Set<String> = []

    // View mode toggle for Active Projects
    private enum ViewMode: String, CaseIterable, Identifiable {
        case card = "Cards"
        case list = "List"
        var id: String { rawValue }
    }
    @State private var activeProjectsViewMode: ViewMode = .card

    init(vm: DashboardViewModel? = nil) {
        _vm = StateObject(wrappedValue: vm ?? DashboardV2.sharedVM)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                HStack {
                    Text("Dashboard").font(.largeTitle).bold()
                    Spacer()
                    if vm.isRefreshing {
                        HStack(spacing: 8) {
                            ProgressView()
                                .scaleEffect(0.8)
                            Text("Refreshing…")
                                .foregroundStyle(.secondary)
                        }
                    }
                    Button {
                        Task { await vm.loadAll() }
                    } label: {
                        Label(vm.isRefreshing ? "Refreshing" : "Refresh", systemImage: "arrow.clockwise")
                    }
                    .disabled(vm.isRefreshing)
                    if vm.isRefreshingCalendar {
                        HStack(spacing: 6) {
                            ProgressView().scaleEffect(0.8)
                            Text("Refreshing iCal…").foregroundStyle(.secondary)
                        }
                    }
                    Button {
                        Task { await vm.refreshCalendar() }
                    } label: {
                        Label(vm.isRefreshingCalendar ? "Refreshing iCal" : "Refresh iCal", systemImage: "calendar")
                    }
                    .disabled(vm.isRefreshingCalendar)
                    Button {
                        showCreateProject = true
                    } label: { Label("New Project", systemImage: "plus") }
                }

                // Tag filter UI
                if !allTags.isEmpty {
                    VStack(alignment: .leading, spacing: 8) {
                        HStack(spacing: 8) {
                            Image(systemName: "tag")
                                .foregroundStyle(.secondary)
                            Text("Filter by tags")
                                .font(.headline)
                            Spacer()
                            if !selectedTags.isEmpty {
                                Button("Clear") { selectedTags.removeAll() }
                                    .buttonStyle(.plain)
                            }
                        }
                        // Grouped tag chips (no horizontal scroll)
                        VStack(alignment: .leading, spacing: 12) {
                            ForEach(groupedTags, id: \.group) { group, tags in
                                VStack(alignment: .leading, spacing: 8) {
                                    HStack(spacing: 8) {
                                        Circle()
                                            .fill(group.color.opacity(0.35))
                                            .frame(width: 10, height: 10)
                                        Text(group.rawValue)
                                            .font(.subheadline.weight(.semibold))
                                            .foregroundStyle(.secondary)
                                    }

                                    let columns = [GridItem(.adaptive(minimum: 140), spacing: 8)]
                                    LazyVGrid(columns: columns, alignment: .leading, spacing: 8) {
                                        ForEach(tags, id: \.self) { tag in
                                            tagChip(tag, tint: group.color)
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
                
                // show Project cards
                SectionCard(title: "Active Projects", accessory: {
                    Picker("View", selection: $activeProjectsViewMode) {
                        ForEach(ViewMode.allCases) { mode in
                            Text(mode.rawValue).tag(mode)
                        }
                    }
                    .pickerStyle(.segmented)
                    .frame(maxWidth: 260)
                }) {
                    if vm.activeProjects.isEmpty {
                        ProgressView("Loading projects…")
                            .frame(maxWidth: .infinity, alignment: .leading)
                    } else {
                        switch activeProjectsViewMode {
                        case .card:
                            AdaptiveGrid(minItemWidth: 280, spacing: 16) {
                                ForEach(filteredProjects) { p in
                                    ProjectCard(
                                        project: p,
                                        onTap: { selectedProject = p },
                                        tagsProvider: { proj in tagStore.tags(for: proj) },
                                        onUpdateTags: { proj, newTags in tagStore.setTags(newTags, for: proj) }
                                    )
                                    .contentShape(Rectangle())
                                    .onTapGesture { selectedProject = p }
                                }
                            }
                        case .list:
                            VStack(spacing: 8) {
                                ForEach(filteredProjects) { p in
                                    let tagsArray = Array(tagStore.tags(for: p))
                                    ActiveProjectRow(project: p, tags: tagsArray)
                                }
                            }
                            .padding(.vertical, 4)
                        }
                    }
                }

                HStack(alignment: .top, spacing: 16) {
                    // Left column: Today
                    VStack(alignment: .leading, spacing: 16) {
                        SectionCard(title: "Today — Events & Reminders") {
                            if vm.todaysItems.isEmpty {
                                ProgressView("Loading today…")
                                    .frame(maxWidth: .infinity, alignment: .leading)
                            } else {
                                VStack(spacing: 12) {
                                    ForEach(vm.todaysItems) { EventRow(item: $0) { vm.openCalendar(for: $0) } }
                                }
                            }
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .topLeading)

                    // Right column: Next 7 Days
                    VStack(alignment: .leading, spacing: 16) {
                        SectionCard(title: "Next 7 Days — Events") {
                            if vm.next7days.isEmpty {
                                ProgressView("Loading next 7 days…")
                                    .frame(maxWidth: .infinity, alignment: .leading)
                            } else {
                                VStack(spacing: 12) {
                                    ForEach(vm.next7days) { EventRow(item: $0) { vm.openCalendar(for: $0) } }
                                }
                            }
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .topLeading)
                }

                HStack(alignment: .top, spacing: 16) {
                    SectionCard(title: "OmniFocus — Due in 7 Days") {
                        if vm.ofDueNext7.isEmpty { EmptyState("No due items in the next 7 days.") }
                        else { VStack(spacing: 8) { ForEach(vm.ofDueNext7) { ActiveProjectRow(project: $0) } } }
                    }
                    SectionCard(title: "OmniFocus — Due in 30 Days") {
                        if vm.ofDueNext30.isEmpty { EmptyState("No due items in the next 30 days.") }
                        else { VStack(spacing: 8) { ForEach(vm.ofDueNext30) { ActiveProjectRow(project: $0) } } }
                    }
                }
            }
            .padding(24)
        }
        .task {
            guard !Self.didLoadOnce else { return }
            Self.didLoadOnce = true
            // Detach to ensure we don't hold the main actor during kickoff
            await Task.detached(priority: .userInitiated) {
                await vm.loadAll()
            }.value
        }
        .sheet(isPresented: $showCreateProject) {
            CreateProjectSheet { draft in
                // Kick off your cascade create (OmniFocus + Notes + Notion),
                // and optionally refresh the dashboard or insert immediately:
                // Task { await OmniFocusBridge.createProjectCascade(draft) }
                vm.activeProjects.insert(draft, at: 0)
            }
            .frame(minWidth: 520, minHeight: 520)
        }
        .sheet(item: $selectedProject) { project in
            OmniFocusProjectTasksSheet(project: project)
                .frame(minWidth: 520, minHeight: 520)
        }
    }

    // MARK: - Tag grouping (Option B)
    private enum TagGroup: String, CaseIterable, Identifiable {
        case priority = "Priority"
        case status = "Status"
        case timeframe = "Timeframe"
        case category = "Category"
        case other = "Other"

        var id: String { rawValue }

        var color: Color {
            switch self {
            case .priority: return .green
            case .status: return .blue
            case .timeframe: return .orange
            case .category: return .purple
            case .other: return .gray
            }
        }
    }

    // Customize this mapping to your own taxonomy
    private let tagGroupMap: [String: TagGroup] = [
        "High Priority": .priority,
        "Medium Priority": .priority,
        "Low Priority": .priority,
        "In Progress": .status,
        "Needs Clarification": .status,
        "Due Soon": .timeframe,
        "Long-Term": .timeframe,
        "Creative": .category,
        "Enhancement": .category,
        "Impact Work": .category,
        "Growth Project": .category
    ]

    private func groupForTag(_ tag: String) -> TagGroup {
        tagGroupMap[tag] ?? .other
    }

    private var groupedTags: [(group: TagGroup, tags: [String])] {
        let dict = Dictionary(grouping: allTags, by: { groupForTag($0) })
        return TagGroup.allCases.compactMap { g in
            if let arr = dict[g]?.sorted() { return (g, arr) }
            return nil
        }.filter { !$0.tags.isEmpty }
    }

    @ViewBuilder
    private func tagChip(_ tag: String, tint: Color) -> some View {
        let isOn = selectedTags.contains(tag)
        Button {
            if isOn { selectedTags.remove(tag) } else { selectedTags.insert(tag) }
        } label: {
            HStack(spacing: 6) {
                Image(systemName: isOn ? "checkmark.circle.fill" : "circle")
                Text(tag)
                    .lineLimit(1)
                    .truncationMode(.tail)
            }
            .padding(.vertical, 6)
            .padding(.horizontal, 10)
            .background(
                Capsule().fill(isOn ? tint.opacity(0.15) : Color.clear)
            )
            .overlay(
                Capsule().stroke(isOn ? tint : Color.secondary.opacity(0.3), lineWidth: 1)
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .help(tag)
    }

    // MARK: - Tag filtering helpers
    private var allTags: [String] {
        // Gather tags from all active projects via ProjectTagStore
        let tags = vm.activeProjects.flatMap { tagStore.tags(for: $0).map { $0.name } }
        return Array(Set(tags)).filter { !$0.isEmpty }
    }

    private var filteredProjects: [ProjectSummary] {
        guard !selectedTags.isEmpty else { return vm.activeProjects }
        return vm.activeProjects.filter { project in
            let tags = Set(tagStore.tags(for: project).map { $0.name })
            return tags.isSuperset(of: selectedTags)
        }
    }

    // MARK: - List row helper
    @ViewBuilder
    private func projectListRow(_ p: ProjectSummary) -> some View {
        // Precompute simple values to help the type-checker
        let tagNames: String = {
            let tags = tagStore.tags(for: p)
            return tags.isEmpty ? "" : tags.map { $0.name }.joined(separator: ", ")
        }()
        let hasTags = !tagNames.isEmpty

        Button {
            selectedProject = p
        } label: {
            HStack(alignment: .center, spacing: 12) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(p.title)
                        .font(.headline)
                    if hasTags {
                        Text(tagNames)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }
                }
                Spacer()
                Image(systemName: "chevron.right")
                    .foregroundStyle(.tertiary)
            }
            .padding(.vertical, 10)
            .padding(.horizontal, 12)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .background(Color.primary.opacity(0.03))
        .clipShape(RoundedRectangle(cornerRadius: 8))
    }
}

