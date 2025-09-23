//
//  CalendarService.swift
//  Productivity App Demo
//
//  Created by Jiayou Tao on 9/25/25.
//
import EventKit
import AppKit


final class CalendarService {
    
    private let store = EKEventStore()
    
    func requestCalendarAccess() async -> Bool {
        await withCheckedContinuation { cont in
            if #available(macOS 14.0, *) {
                store.requestFullAccessToEvents { granted, _ in
                    cont.resume(returning: granted)
                }
            } else {
                store.requestAccess(to: .event) { granted, _ in
                    cont.resume(returning: granted)
                }
            }
        }
    }
    
    func requestRemindersAccess() async -> Bool {
        await withCheckedContinuation { cont in
            if #available(macOS 14.0, *) {
                store.requestFullAccessToReminders { ok, _ in cont.resume(returning: ok) }
            } else {
                store.requestAccess(to: .reminder) { ok, _ in cont.resume(returning: ok) }
            }
        }
    }
    
    // MARK: - Reminders (due date window)
        func reminders(dueFrom start: Date, to end: Date,
                       calendars: [EKCalendar]? = nil,
                       includeCompleted: Bool = false,
                       includeUndated: Bool = false,
                       completion: @escaping ([EKReminder]) -> Void) {
            var results: [EKReminder] = []
            let group = DispatchGroup()

            // Incomplete + due in window
            group.enter()
            let duePred = store.predicateForIncompleteReminders(withDueDateStarting: start, ending: end, calendars: calendars)
            store.fetchReminders(matching: duePred) { items in
                results.append(contentsOf: items ?? [])
                group.leave()
            }

            // Completed reminders (optional) completed within window
            if includeCompleted {
                group.enter()
                let compPred = store.predicateForCompletedReminders(withCompletionDateStarting: start, ending: end, calendars: calendars)
                store.fetchReminders(matching: compPred) { items in
                    results.append(contentsOf: items ?? [])
                    group.leave()
                }
            }

            // Undated (optional): no due date, still incomplete
            if includeUndated {
                group.enter()
                let noDuePred = store.predicateForIncompleteReminders(withDueDateStarting: nil, ending: nil, calendars: calendars)
                store.fetchReminders(matching: noDuePred) { items in
                    let undated = (items ?? []).filter { $0.dueDateComponents == nil }
                    results.append(contentsOf: undated)
                    group.leave()
                }
            }

            group.notify(queue: .main) {
                completion(results)
            }
        }
    
        // MARK: - Unified "day timeline"
        struct DayItem: Identifiable {
            enum Kind { case event, reminder }
            let id = UUID()
            let kind: Kind
            let title: String
            let start: Date?        // events have start; reminders use due date if present
            let end: Date?
            let sourceName: String  // calendar title or reminders list name
            let isCompleted: Bool
        }

        func dayTimeline(on day: Date, includeCompleted: Bool = false,
                         includeUndatedReminders: Bool = false,
                         completion: @escaping ([DayItem]) -> Void) {
            let start = Calendar.current.startOfDay(for: day)
            let end = Calendar.current.date(byAdding: .day, value: 1, to: start)!

            // Gather events synchronously
            let evts = events(from: start, to: end).map {
                DayItem(kind: .event,
                        title: $0.title ?? "(Untitled)",
                        start: $0.startDate,
                        end: $0.endDate,
                        sourceName: $0.calendar.title,
                        isCompleted: false)
            }

            // Gather reminders asynchronously, then merge + sort
            reminders(dueFrom: start, to: end, includeCompleted: includeCompleted, includeUndated: includeUndatedReminders) { rems in
                let rItems: [DayItem] = rems.map {
                    let due = $0.dueDateComponents.flatMap { Calendar.current.date(from: $0) }
                    return DayItem(kind: .reminder,
                                   title: $0.title,
                                   start: due, end: nil,
                                   sourceName: $0.calendar?.title ?? "Reminders",
                                   isCompleted: $0.isCompleted)
                }

                let merged = (evts + rItems).sorted {
                    // Sort by start/due time, with nils (undated) last
                    switch ($0.start, $1.start) {
                    case let (a?, b?): return a < b
                    case (nil, _?): return false
                    case (_?, nil): return true
                    default: return $0.title < $1.title
                    }
                }
                completion(merged)
            }
        }
    
    
    
    func events(from start: Date, to end: Date,
                calendars: [EKCalendar]? = nil) -> [EKEvent] {
        let pred = store.predicateForEvents(withStart: start, end: end, calendars: calendars)
        return store.events(matching: pred)
            .sorted { ($0.startDate, $0.endDate) < ($1.startDate, $1.endDate) }
    }
    
    // MARK: - Open existing items
    
    func openCalendarEvent(title: String, start: Date, calendarName: String? = nil, end: Date? = nil, isAllDay: Bool = false, location: String? = nil, icsUID: String? = nil) {
        // Simplified: just open the Calendar app to the correct day for faster performance.
        openCalendarDay(start)
    }
    
    // Shows the day in Calendar (no specific event selection)
    func openCalendarDay(_ date: Date) {
        let cal = Calendar.current
        let y   = cal.component(.year,  from: date)
        let m   = cal.component(.month, from: date)
        let d   = cal.component(.day,   from: date)
        let h   = cal.component(.hour,  from: date)
        let min = cal.component(.minute,from: date)
        let s   = cal.component(.second,from: date)

        let script = """
        tell application "Calendar"
            activate
            set theDate to (current date)
            set year of theDate to \(y)
            set month of theDate to item \(m) of {January, February, March, April, May, June, July, August, September, October, November, December}
            set day of theDate to \(d)
            set time of theDate to (\(h) * hours + \(min) * minutes + \(s))
            try
                switch view to day view
                view calendar at theDate
            on error
                switch view to day view
            end try
        end tell
        """

        let task = Process()
        task.executableURL = URL(fileURLWithPath: "/usr/bin/osascript")
        task.arguments = ["-e", script]
        try? task.run()
    }
    
    func openReminder(title: String, due: Date?, listName: String? = nil) {
        // Simplified: just open Reminders and optionally show the specified list.
        let listFilter = listName?.replacingOccurrences(of: "\\", with: "\\\\")
            .replacingOccurrences(of: "\"", with: "\\\"")

        let script: String
        if let list = listFilter, !list.isEmpty {
            script = """
            tell application "Reminders"
                activate
                set Ls to lists whose name is \"\(list)\"
                if (count of Ls) > 0 then
                    show item 1 of Ls
                else
                    if (count of lists) > 0 then
                        show list 1
                    end if
                end if
            end tell
            """
        } else {
            script = """
            tell application "Reminders"
                activate
                if (count of lists) > 0 then
                    show list 1
                end if
            end tell
            """
        }

        let task = Process()
        task.executableURL = URL(fileURLWithPath: "/usr/bin/osascript")
        task.arguments = ["-e", script]
        try? task.run()
    }
    
    
    @discardableResult
    func createEvent(
        title: String,
        start: Date,
        end: Date,
        location: String? = nil,
        notes: String? = nil,
        allDay: Bool = false,
        calendar: EKCalendar? = nil,                      // if nil, uses defaultCalendarForNewEvents
        alarmMinutesBeforeStart: [Int] = [],              // e.g. [10, 60] → 10 & 60 min reminders
        recurrence: (freq: EKRecurrenceFrequency, interval: Int)? = nil
    ) throws -> String {
        // pick a calendar
        let targetCal: EKCalendar
        if let cal = calendar {
            targetCal = cal
        } else if let def = store.defaultCalendarForNewEvents {
            targetCal = def
        } else {
            // fallback: pick the first writable calendar
            guard let any = store.calendars(for: .event).first(where: { $0.allowsContentModifications }) else {
                throw NSError(domain: "CalendarService", code: 1001,
                              userInfo: [NSLocalizedDescriptionKey: "No writable calendars available"])
            }
            targetCal = any
        }

        // build event
        let event = EKEvent(eventStore: store)
        event.calendar = targetCal
        event.title = title
        event.location = location
        event.notes = notes
        event.isAllDay = allDay
        event.startDate = start
        event.endDate = end

        // alarms (relative offsets are in seconds; negative = before start)
        if !alarmMinutesBeforeStart.isEmpty {
            event.alarms = alarmMinutesBeforeStart.map {
                EKAlarm(relativeOffset: TimeInterval(-$0 * 60))
            }
        }

        // simple recurrence (e.g., daily/weekly with interval)
        if let r = recurrence {
            let rule = EKRecurrenceRule(recurrenceWith: r.freq, interval: r.interval, end: nil)
            event.recurrenceRules = [rule]
        }

        try store.save(event, span: .thisEvent, commit: true)
        return event.eventIdentifier  // keep this if you want to edit/delete later
    }
    
    
    
    
}

