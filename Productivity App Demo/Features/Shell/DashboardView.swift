//
//  DashboardView.swift
//  Productivity App Demo
//
//  Created by Jiayou Tao on 10/1/25.
//
import SwiftUI

struct DashboardView: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Dashboard")
                .font(.largeTitle).bold()
            Text("This is your overview. We'll plug in widgets later (inbox count, next events, quick actions, etc.).")
                .foregroundStyle(.secondary)

            HStack(spacing: 16) {
                DashboardCard(title: "Inbox", value: "12", subtitle: "tasks")
                DashboardCard(title: "Today", value: "3", subtitle: "events")
                DashboardCard(title: "Notes", value: "5", subtitle: "drafts")
            }

            InteractionPanel()
                .padding(.top, 8)
            Spacer()
        }
        .padding(24)
    }
}

struct DashboardCard: View {
    let title: String
    let value: String
    let subtitle: String

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title).font(.headline)
            Text(value).font(.system(size: 34, weight: .semibold))
            Text(subtitle).foregroundStyle(.secondary)
        }
        .frame(maxWidth: 220, minHeight: 120, alignment: .leading)
        .padding(16)
        .background(.regularMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .shadow(radius: 1)
    }
}

#Preview("Dashboard") {
    DashboardView()
        .frame(width: 900, height: 600)
}
