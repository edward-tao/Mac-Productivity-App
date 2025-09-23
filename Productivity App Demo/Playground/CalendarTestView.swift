//
//  CalendarTestView.swift
//  Productivity App Demo
//
//  Created by Jiayou Tao on 9/25/25.
//

import SwiftUI

struct CalendarTestView: View {
    @State private var status = "Not tested"
    @State private var items: [CalendarService.DayItem] = []
    private let service = CalendarService()

    var body: some View {
        VStack(spacing: 12) {
            Button("Test Calendar Access") {
                Task {
                    let ok = await service.requestCalendarAccess()
                    if ok {
                        let start = Calendar.current.startOfDay(for: Date())
                        let end = Calendar.current.date(byAdding: .day, value: 1, to: start)!
                        let events = service.events(from: start, to: end)
                        status = "✅ Found \(events.count) events"
                        print("Events:")
                        for e in events {
                            let start = dateFormatter.string(from: e.startDate)
                            let end   = dateFormatter.string(from: e.endDate)
                            let cal   = e.calendar.title
                            let title = e.title ?? "(Untitled)"
                            let loc   = e.location ?? "(no location)"
                            let url   = e.url?.absoluteString ?? "(no url)"
                            let notes = (e.notes?.isEmpty == false) ? e.notes! : "(no notes)"
                            let allDay = e.isAllDay
                            let calendarTitle = e.calendar.title;
                            let calendarIdentifier = e.calendar.calendarIdentifier
                            _ = DateFormatter.localizedString(from: e.startDate,
                                                                     dateStyle: .none,
                                                                     timeStyle: .short)
                            print("""
                            • \(title)
                            When: \(start) → \(end)
                            Where: \(loc)
                            Calendar: \(cal)
                            URL: \(url)
                            Notes: \(notes)
                            All Day: \(allDay)
                            Calendar Identifier: \(calendarIdentifier)
                            CalendarTitle: \(calendarTitle)
                            """)
                        }
                    } else {
                        status = "❌ Access denied"
                    }
                }
            }

            Text("Status: \(status)")
                .foregroundStyle(status.hasPrefix("✅") ? .green :
                                 (status.hasPrefix("❌") ? .red : .secondary))
            
            Button("Create Test Event") {
                Task {
                    let ok = await service.requestCalendarAccess()
                    guard ok else {
                        status = "❌ Access denied"
                        return
                    }

                    let start = Calendar.current.date(byAdding: .hour, value: 1, to: Date())!
                    let end   = Calendar.current.date(byAdding: .hour, value: 2, to: Date())!

                    do {
                        let id = try service.createEvent(
                            title: "Demo Event via CalendarService",
                            start: start,
                            end: end,
                            location: "Conference Room A",
                            notes: "Created from my macOS app",
                            allDay: false,
                            alarmMinutesBeforeStart: [10]  // 10-minute reminder
                        )
                        status = "✅ Created event with id: \(id)"
                        print("Created event ID:", id)
                    } catch {
                        status = "❌ Failed: \(error.localizedDescription)"
                        print("Error creating event:", error)
                    }
                }
            }
            
            
            Button("Create Test for Reminder") {
                Task {
                    let ok = await service.requestRemindersAccess()
                    guard ok else {
                        status = "❌ Access denied"
                        return
                    }
                    service.dayTimeline(on: Date(), includeCompleted: true, includeUndatedReminders: false) { merged in
                        items = merged
                        status = "✅ \(merged.count) items"
                        // Also print to console
                        for x in merged {
                            let tag = (x.kind == .event) ? "[EVT]" : "[REM]"
                            let when = x.start.map { DateFormatter.localizedString(from: $0, dateStyle: .none, timeStyle: .short) } ?? "(no time)"
                            print("\(tag) \(when) \(x.title) — \(x.sourceName)")
                        }
                    }
                }
            }
            
            
            
            
        }
        .padding(20)
    }
    
    private let dateFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateStyle = .medium    // e.g. Sep 25, 2025
        f.timeStyle = .short     // e.g. 9:30 AM
        return f
    }()
    
}
