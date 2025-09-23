// ProjectTags.swift
// Lightweight tag model and helpers for project cards
import SwiftUI

// MARK: - Tag Model
public struct ProjectTag: Hashable, Identifiable, Codable {
    public var id: String { name }
    public var name: String
    public var category: Category

    public enum Category: String, Codable, CaseIterable, Hashable {
        case priority
        case progress
        case planning
        case collaboration
        case timeSensitivity
        case workType
    }

    public init(name: String, category: Category) {
        self.name = name
        self.category = category
    }
}

// MARK: - Presets used by UI (you can tweak)
public enum ProjectTagCatalog {
    public static let priority: [ProjectTag] = [
        .init(name: "High Priority", category: .priority),
        .init(name: "Medium Priority", category: .priority),
        .init(name: "Low Priority", category: .priority)
    ]
    public static let progress: [ProjectTag] = [
        .init(name: "In Progress", category: .progress),
        .init(name: "On Hold", category: .progress),
        .init(name: "Near Completion", category: .progress),
    ]
    public static let planning: [ProjectTag] = [
        .init(name: "Needs Scoping", category: .planning),
        .init(name: "Needs Organization", category: .planning),
        .init(name: "Needs Clarification", category: .planning),
        .init(name: "Planning Done", category: .planning),
    ]
    public static let collaboration: [ProjectTag] = [
        .init(name: "Waiting on Others", category: .collaboration),
        .init(name: "Working in Parallel", category: .collaboration), // Working in other parts while waiting for some results from other people
        .init(name: "Blocked", category: .collaboration),
        .init(name: "Pending Feedback", category: .collaboration)
    ]
    public static let timeSensitive: [ProjectTag] = [
        .init(name: "Due Soon", category: .timeSensitivity), // Due soon means, it's due within 7 days
        .init(name: "Long-Term", category: .timeSensitivity),
    ]
    public static let workType: [ProjectTag] = [
        .init(name: "Impact Work", category: .workType), // Due soon means, it's due within 7 days
        .init(name: "Creative", category: .workType),
        .init(name: "Enhancement", category: .workType),
        .init(name: "Exploratory", category: .workType),
        .init(name: "QA Fix", category: .workType),
        .init(name: "Prod Fix", category: .workType),
        .init(name: "System / Infra Fix", category: .workType),
        .init(name: "Growth Project", category: .workType), // what does it mean??
    ]
    

    public static var allByCategory: [(title: String, tags: [ProjectTag])] {
        return [
            ("Priority", priority),
            ("Planning", planning),
            ("Progress", progress),
            ("Collaboration", collaboration),
            ("TimeSensitivity", timeSensitive),
            ("WorkType", workType),
        ]
    }
}

// MARK: - Styling helpers
public extension ProjectTag.Category {
    var tint: Color {
        switch self {
        case .priority: return .orange
        case .progress: return .blue
        case .planning: return .brown
        case .collaboration: return .purple
        case .timeSensitivity: return .red
        case .workType: return .mint
        }
    }
}
