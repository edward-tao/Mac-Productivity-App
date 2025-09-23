// DashboardModels.swift
import Foundation

public struct ProjectLink: Hashable {
    public var omnifocusURL: URL?
    public var notesURL: URL?
    public var notionURL: URL?
    public init(omnifocusURL: URL? = nil, notesURL: URL? = nil, notionURL: URL? = nil) {
        self.omnifocusURL = omnifocusURL
        self.notesURL = notesURL
        self.notionURL = notionURL
    }
}

public struct ProjectSummary: Identifiable, Hashable {
    public let id: String
    public var title: String
    public var area: String         // e.g. "Work" / "Personal"
    public var due: Date?
    public var progress: Double     // 0...1
    public var link: ProjectLink
    public var badge: String?       // e.g. "due soon"
    public init(id: String? = nil, title: String, area: String, due: Date?, progress: Double, link: ProjectLink, badge: String? = nil) {
        // Prefer provided id; else use OmniFocus deep link; else fall back to a UUID string
        if let id = id {
            self.id = id
        } else if let urlString = link.omnifocusURL?.absoluteString, !urlString.isEmpty {
            self.id = urlString
        } else {
            self.id = UUID().uuidString
        }
        self.title = title
        self.area = area
        self.due = due
        self.progress = progress
        self.link = link
        self.badge = badge
    }
}

public struct RGBA: Hashable, Sendable {
    public var red: Double
    public var green: Double
    public var blue: Double
    public var alpha: Double
    public init(red: Double, green: Double, blue: Double, alpha: Double) {
        self.red = red; self.green = green; self.blue = blue; self.alpha = alpha
    }
}

public struct CalendarItem: Identifiable, Hashable {
    public let id = UUID()
    public var title: String
    public var startsAt: Date
    public var endsAt: Date?
    public var calendar: String     // e.g. "Work"
    public var isReminder: Bool
    public var isCompleted: Bool    // indicates reminder completion
    public var location: String?
    public var isAllDay: Bool
    public var isCanceled: Bool = false
    public var icsUID: String?
    public var color: RGBA?
    public init(title: String, startsAt: Date, endsAt: Date?, calendar: String, isReminder: Bool = false, isCompleted: Bool = false, location: String? = nil, isAllDay: Bool = false, isCanceled: Bool = false, icsUID: String? = nil, color: RGBA? = nil) {
        self.title = title
        self.startsAt = startsAt
        self.endsAt = endsAt
        self.calendar = calendar
        self.isReminder = isReminder
        self.isCompleted = isCompleted
        self.location = location
        self.isAllDay = isAllDay
        self.isCanceled = isCanceled
        self.icsUID = icsUID
        self.color = color
    }
}

import SwiftUI
public extension CalendarItem {
    var swiftUIColor: Color? {
        guard let c = color else { return nil }
        return Color(red: c.red, green: c.green, blue: c.blue, opacity: c.alpha)
    }

    /// A convenience symbol name for displaying the item's status icon in UI.
    /// - For reminders: returns a checkmark when completed, or an empty circle when not.
    /// - For non-reminder events: returns a calendar symbol.
    var statusSymbolName: String {
        if isReminder {
            return isCompleted ? "checkmark.circle.fill" : "circle"
        } else {
            return isCanceled ? "calendar.badge.exclamationmark" : "calendar"
        }
    }

    /// A convenience color for the status icon, matching reminder completion or event color.
    var statusSymbolColor: Color {
        if isReminder {
            return isCompleted ? .green : .secondary
        } else {
            return isCanceled ? .orange : (swiftUIColor ?? .accentColor)
        }
    }
}
