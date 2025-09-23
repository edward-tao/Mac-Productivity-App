//
//  SettingsView.swift
//  Productivity App Demo
//
//  Created by Jiayou Tao on 10/1/25.
//
import SwiftUI

struct SettingsView: View {
    @AppStorage("enableQuickCapture") private var enableQuickCapture = true
    @AppStorage("showBadges") private var showBadges = true

    var body: some View {
        Form {
            Toggle("Enable quick capture", isOn: $enableQuickCapture)
            Toggle("Show badges in sidebar", isOn: $showBadges)
        }
        .padding(24)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .navigationTitle("Settings")
    }
}

#Preview("Settings") {
    SettingsView()
        .frame(width: 600)
}

