import SwiftUI

struct ActiveProjectsList: View {
    @ObservedObject var model: DashboardViewModel

    var body: some View {
        SectionCard(title: "Active Projects") {
            List(model.activeProjects, id: \.id) { project in
                ActiveProjectRow(project: project)
            }
            .listStyle(.plain)
            .refreshable {
                await model.loadAll()
            }
        }
        .toolbar {
            ToolbarItem(placement: .automatic) {
                Button {
                    Task {
                        await model.loadAll()
                    }
                } label: {
                    Image(systemName: "arrow.clockwise")
                }
                .accessibilityLabel("Refresh Active Projects")
            }
        }
    }
}

#Preview("Active Projects") {
    let vm = DashboardViewModel()
    vm.activeProjects = [
        ProjectSummary(
            id: "1",
            title: "Project Alpha",
            area: "Work",
            due: Date().addingTimeInterval(86400 * 3),
            progress: 0.0,
            link: ProjectLink(
                omnifocusURL: URL(string: "omnifocus:///task/1"),
                notesURL: URL(string: "notes://1"),
                notionURL: URL(string: "https://www.notion.so/1")
            ),
            badge: nil
        ),
        ProjectSummary(
            id: "2",
            title: "Project Beta with a longer title that should wrap properly in the UI",
            area: "Work",
            due: nil,
            progress: 0.0,
            link: ProjectLink(
                omnifocusURL: URL(string: "omnifocus:///task/2"),
                notesURL: nil,
                notionURL: nil
            ),
            badge: nil
        )
    ]
    return ActiveProjectsList(model: vm)
        .frame(width: 800, height: 500)
        .padding()
}
