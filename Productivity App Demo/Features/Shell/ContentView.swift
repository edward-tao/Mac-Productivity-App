// ContentView.swift
import SwiftUI
import AppKit

struct ContentView: View {
    @State private var selection: SidebarNode? = SidebarNode.rootItems.first
    @State private var searchText: String = ""

    var body: some View {
        NavigationSplitView(columnVisibility: .constant(.all)) {
            List(selection: $selection) {
                // Profile / Name section
                VStack(alignment: .leading, spacing: 4) {
                    Text("Jiayou Tao") // 👈 your name
                        .font(.headline)
                    Text("Productivity App")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .padding(.vertical, 8)

                // Search bar (inline, not the default floating macOS search)
                HStack {
                    Image(systemName: "magnifyingglass")
                        .foregroundStyle(.secondary)

                    TextField("Search…", text: $searchText)
                        .textFieldStyle(.plain)
                        .font(.body)
                        .disableAutocorrection(true)

                    if !searchText.isEmpty {
                        Button {
                            searchText = ""
                        } label: {
                            Image(systemName: "xmark.circle.fill")
                                .foregroundStyle(.secondary)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(8)
                .background(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .stroke(.separator, lineWidth: 1)   // ✅ only one border line
                )
                .padding(.vertical, 4)

                // Spacer / placeholder for future content
//                Section {
//                    Text("Future items…")
//                        .foregroundStyle(.secondary)
//                }

                // Actual navigation tree
                OutlineGroup(SidebarNode.rootItems, children: \.children) { node in
                    Label(node.title, systemImage: node.systemImage)
                        .tag(node)
                }
            }
            .navigationTitle("My Productivity")
            .listStyle(.sidebar)
            .toolbar {
                ToolbarItem(placement: .navigation) {
                    Button {
                        NSApp.sendAction(#selector(NSSplitViewController.toggleSidebar(_:)), to: nil, from: nil)
                    } label: {
                        Image(systemName: "sidebar.left")
                    }
                }
            }
        } detail: {
            let detailView: AnyView = {
                switch selection?.destination ?? .dashboardHome {
                case .dashboardHome:       return AnyView(DashboardV2())
                case .dashDailyNote:       return AnyView(ComingSoonView())
                case .dashProjects:        return AnyView(ComingSoonView())
                case .dashCal:             return AnyView(ComingSoonView())
                case .dashReview:          return AnyView(ComingSoonView())
                case .dashDocumentation:   return AnyView(ComingSoonView())

                case .personalHome:        return AnyView(ComingSoonView())
                case .personalEventsReminder: return AnyView(ComingSoonView())
                case .personalBuyingList:  return AnyView(ComingSoonView())
                case .personalTripPlanning: return AnyView(ComingSoonView())
                case .personalOutfitPhotogrphy: return AnyView(ComingSoonView())

                case .personalFinanceHome:        return AnyView(ComingSoonView())
                case .personalFinanceInvesting:   return AnyView(ComingSoonView())
                case .personalFinanceTax:         return AnyView(ComingSoonView())
                case .personalFinanceHousing:     return AnyView(ComingSoonView())

                case .cherylOutfitHome:        return AnyView(ComingSoonView())
                case .outfitWardrobe:           return AnyView(ComingSoonView())
                case .outfitInspirations:         return AnyView(ComingSoonView())
                case .outfitWishList:       return AnyView(ComingSoonView())
                case .outfitBuilder:       return AnyView(ComingSoonView())
                    
                case .notesHome:           return AnyView(ComingSoonView())
                case .notesInbox:          return AnyView(ComingSoonView())
                case .notesWork:           return AnyView(ComingSoonView())
                case .notesIdeas:          return AnyView(ComingSoonView())

                case .musicHome:           return AnyView(ComingSoonView())
                case .musicPracticeLog:    return AnyView(ComingSoonView())
                case .musicCounterpointStudy: return AnyView(ComingSoonView())
                case .musicMusicForms:     return AnyView(ComingSoonView())
                case .musicHarmonyStudy:   return AnyView(ComingSoonView())
                case .musicCompositionalAnalysis: return AnyView(ComingSoonView())

                case .settingsHome:        return AnyView(SettingsView())
                case .settingsGeneral:     return AnyView(PlaceholderDetail(title: "General Settings", message: "General app prefs"))
                case .settingsIntegrations: return AnyView(PlaceholderDetail(title: "Integrations", message: "Connect apps"))
                case .settingsAdvanced:    return AnyView(PlaceholderDetail(title: "Advanced", message: "Advanced options"))
                }
            }()

            detailView
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(.thinMaterial)
        }
        .frame(minWidth: 900, minHeight: 600)
    }
}

#Preview {
    ContentView()
        .frame(width: 1100, height: 700)
}

