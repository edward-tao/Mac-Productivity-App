import SwiftUI

public typealias DashboardListItem = DashboardProjectSummary

public struct DashboardActiveProjectsList: View {
    @ObservedObject var viewModel: DashboardViewModelCore

    public init(viewModel: DashboardViewModelCore) {
        self.viewModel = viewModel
    }

    public var body: some View {
        List {
            ForEach(Array(viewModel.projects.enumerated()), id: \.offset) { _, project in
                ProjectRow(
                    title: project.title,
                    tags: project.badge.map { [$0] } ?? []
                )
                .listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 8, trailing: 16))
            }
        }
        .overlay {
            if viewModel.isLoading && viewModel.projects.isEmpty {
                ProgressView().controlSize(.large)
            }
        }
        .refreshable {
            await viewModel.refresh()
        }
    }
}

#if DEBUG
#Preview("ActiveProjectsList") {
    let vm = DashboardViewModelCore(minRefreshInterval: 0.1, fetchProjects: DashboardViewModelCore.sampleFetcher())
    DashboardActiveProjectsList(viewModel: vm)
}
#endif
