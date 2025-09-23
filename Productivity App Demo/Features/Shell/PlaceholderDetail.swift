//
//  PlaceholderDetail.swift
//  Productivity App Demo
//
//  Created by Jiayou Tao on 10/1/25.
//
import SwiftUI

struct PlaceholderDetail: View {
    let title: String
    let message: String
    var body: some View {
        VStack(spacing: 12) {
            Text(title).font(.largeTitle).bold()
            Text(message).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

#Preview("Placeholder") {
    PlaceholderDetail(title: "Tasks", message: "Hook up your task list here.")
        .frame(width: 600, height: 400)
}
