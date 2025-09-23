// ProjectTagStore.swift
// Persist tags per project using UserDefaults
import Foundation
import SwiftUI

// A simple store that persists a mapping from a stable project key to its tags.
// Uses JSONEncoder/Decoder and stores a single blob in UserDefaults.
final class ProjectTagStore: ObservableObject {
    private let storageKey = "project.tags.map.v1"

    // Backing map kept in memory; published so UI can react if needed.
    @Published private var map: [String: [ProjectTag]] = [:]

    init() {
        load()
    }

    private func load() {
        let defaults = UserDefaults.standard
        guard let data = defaults.data(forKey: storageKey) else { return }
        do {
            let decoded = try JSONDecoder().decode([String: [ProjectTag]].self, from: data)
            self.map = decoded
        } catch {
            NSLog("⚠️ Failed to decode ProjectTagStore: \(error.localizedDescription)")
        }
    }

    private func save() {
        do {
            let data = try JSONEncoder().encode(map)
            UserDefaults.standard.set(data, forKey: storageKey)
        } catch {
            NSLog("⚠️ Failed to encode ProjectTagStore: \(error.localizedDescription)")
        }
    }

    // Public API used by views
    func tags(for project: ProjectSummary) -> Set<ProjectTag> {
        let key = project.omniFocusIdentifierForFetch
        return Set(map[key] ?? [])
    }

    func setTags(_ tags: Set<ProjectTag>, for project: ProjectSummary) {
        let key = project.omniFocusIdentifierForFetch
        map[key] = Array(tags)
        save()
        objectWillChange.send()
    }
}
