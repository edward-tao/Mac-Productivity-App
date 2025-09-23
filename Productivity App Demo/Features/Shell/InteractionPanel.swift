//
//  InteractionPanel.swift
//  Productivity App Demo
//
//  Created by Jiayou Tao on 10/1/25.
//
import SwiftUI

/// Swap this out with your own content later. For now it shows a simple prompt area.
struct InteractionPanel: View {
    @State private var input: String = ""
    @State private var transcripts: [String] = []

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Interaction")
                .font(.title2).bold()
            Text("Type anything here — we can later wire this to OmniFocus, Notes, iCal, etc.")
                .foregroundStyle(.secondary)

            TextEditor(text: $input)
                .frame(minHeight: 120)
                .overlay(RoundedRectangle(cornerRadius: 12).stroke(.separator, lineWidth: 1))
                .clipShape(RoundedRectangle(cornerRadius: 12))

            HStack {
                Spacer()
                Button("Submit") {
                    let trimmed = input.trimmingCharacters(in: .whitespacesAndNewlines)
                    guard !trimmed.isEmpty else { return }
                    transcripts.append(trimmed)
                    input = ""
                }
                .keyboardShortcut(.return, modifiers: [.command])
            }

            if !transcripts.isEmpty {
                Divider()
                Text("History").font(.headline)
                ScrollView {
                    VStack(alignment: .leading, spacing: 8) {
                        ForEach(transcripts.indices, id: \.self) { i in
                            Text(transcripts[i])
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(12)
                                .background(.thickMaterial)
                                .clipShape(RoundedRectangle(cornerRadius: 12))
                        }
                    }
                }
                .frame(minHeight: 120)
            }
        }
    }
}

#Preview("Interaction Panel") {
    InteractionPanel()
        .padding()
        .frame(width: 600)
}
