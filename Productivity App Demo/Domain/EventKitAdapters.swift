//
//  EventKitAdapters.swift
//  Productivity App Demo
//
//  Created by Jiayou Tao on 10/2/25.
//
import Foundation
import EventKit
import AppKit

extension CalendarItem {
    init(event: EKEvent) {
        self.init(
            title: event.title,
            startsAt: event.startDate,
            endsAt: event.endDate,
            calendar: event.calendar.title,
            isReminder: false,
            location: event.location,
            isAllDay: event.isAllDay,
            isCanceled: (event.status == .canceled),
            icsUID: event.calendarItemIdentifier,
            color: event.calendar.cgColor.flatMap { cg -> RGBA? in
                guard let ns = NSColor(cgColor: cg) else { return nil }
                var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
                (ns.usingColorSpace(.deviceRGB) ?? ns).getRed(&r, green: &g, blue: &b, alpha: &a)
                return RGBA(red: Double(r), green: Double(g), blue: Double(b), alpha: Double(a))
            }
        )
    }
}

extension EKReminder {
    func asCalendarItem() -> CalendarItem {
        let due = self.dueDateComponents?.date ?? Date()
        let listColor: RGBA? = {
            if let cg = self.calendar?.cgColor, let ns = NSColor(cgColor: cg) {
                var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
                (ns.usingColorSpace(.deviceRGB) ?? ns).getRed(&r, green: &g, blue: &b, alpha: &a)
                return RGBA(red: Double(r), green: Double(g), blue: Double(b), alpha: Double(a))
            }
            return nil
        }()
        return CalendarItem(
            title: self.title,
            startsAt: due,
            endsAt: nil,
            calendar: self.calendar?.title ?? "Reminders",
            isReminder: true,
            isCompleted: self.isCompleted,
            location: nil,
            isAllDay: false,
            icsUID: nil,
            color: listColor
        )
    }
}

