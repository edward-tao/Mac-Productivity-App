import Foundation
import SwiftUI

@MainActor
public final class DashboardViewModelCore: ObservableObject {
    // Published UI state
    @Published public private(set) var projects: [ProjectSummary] = []
    @Published public private(set) var isLoading: Bool = false
    @Published public private(set) var lastRefresh: Date? = nil

    // Configuration
    public var minRefreshInterval: TimeInterval = 120 // seconds, adjust as needed

    // Dependency: Provide a fetcher closure so this ViewModel is decoupled from IO details.
    // Plug in your OmniFocus fetch here. The closure runs off-main if it does heavy work.
    public var fetchProjects: @Sendable () async -> [ProjectSummary]

    // Keep a handle to any in-flight task to avoid duplicate work.
    private var inFlightTask: Task<Void, Never>? = nil

    public init(
        minRefreshInterval: TimeInterval = 120,
        fetchProjects: @escaping @Sendable () async -> [ProjectSummary]
    ) {
        self.minRefreshInterval = minRefreshInterval
        self.fetchProjects = fetchProjects
    }

    // Call from onAppear and from scene foreground notifications.
    public func maybeRefresh() {
        // If data exists and it's fresh enough, skip.
        if let last = lastRefresh, Date().timeIntervalSince(last) < minRefreshInterval {
            return
        }
        // Avoid starting multiple refreshes.
        guard inFlightTask == nil else { return }
        inFlightTask = Task { [weak self] in
            await self?.refresh()
        }
    }

    // Manual pull-to-refresh or first load
    public func refresh() async {
        guard !isLoading else { return }
        isLoading = true
        defer {
            isLoading = false
            inFlightTask = nil
        }

        // Fetch off the main actor
        let items = await fetchProjects()
        // Publish on main actor
        self.projects = items
        self.lastRefresh = Date()
    }
}

// MARK: - Preview / Sample fetcher
#if DEBUG
extension DashboardViewModelCore {
    // A sample fetcher you can use in previews or until you wire in OmniFocus.
    public static func sampleFetcher(delay: TimeInterval = 0.5) -> @Sendable () async -> [ProjectSummary] {
        return {
            try? await Task.sleep(nanoseconds: UInt64(delay * 1_000_000_000))
            let link = ProjectLink(omnifocusURL: URL(string: "omnifocus:///project/example-123"))
            let demo = ProjectSummary(title: "Demo Project", area: "Work", due: Date().addingTimeInterval(86400), progress: 0.25, link: link, badge: "due soon")
            return [demo]
        }
    }
}
#endif

