//
//  DashboardViewModel.swift
//  Productivity App Demo
//
//  Created by Jiayou Tao on 10/2/25.
//

import Foundation
import EventKit
import AppKit

@MainActor
final class DashboardViewModel: ObservableObject {
    @Published var activeProjects: [ProjectSummary] = []
    @Published var todaysItems: [CalendarItem] = []
    @Published var next7days: [CalendarItem] = []
    @Published var ofDueNext7: [ProjectSummary] = []
    @Published var ofDueNext30: [ProjectSummary] = []
    @Published var isRefreshing: Bool = false
    @Published var isRefreshingCalendar: Bool = false

    private let ekStore = EKEventStore()
    private let calendarService = CalendarService()

    nonisolated func loadAll() async {
        await MainActor.run { self.isRefreshing = true }
        defer { Task { await MainActor.run { self.isRefreshing = false } } }
        await withTaskGroup(of: Void.self) { group in
            group.addTask { await self.loadCalendarAndReminders() }
            group.addTask { await self.loadOmniFocus() }
        }
    }

    // MARK: EventKit — Calendars + Reminders
    nonisolated private func loadCalendarAndReminders() async {
        // Request access if first time (this can prompt; keep it off the main actor where possible)
        do {
            try await ekStore.requestFullAccessToEvents()
            try await ekStore.requestFullAccessToReminders()
        } catch {
            print("EventKit auth error:", error)
            return
        }

        let now = Date()
        let todayStart = Calendar.current.startOfDay(for: now)
        let dayEnd = Calendar.current.date(bySettingHour: 23, minute: 59, second: 59, of: now)!
        let tomorrowStart = Calendar.current.date(byAdding: .day, value: 1, to: todayStart)!
        let weekAhead = Calendar.current.date(byAdding: .day, value: 8, to: todayStart)!

        // Filter to “Work” calendars (tweak as needed)
        let calendars = ekStore.calendars(for: .event)
            .filter { $0.title.localizedCaseInsensitiveContains("work") }

        // Offload EventKit queries to background tasks
        async let todayEventsTask: [EKEvent] = Task.detached(priority: .utility) { [ekStore] in
            let predicate = ekStore.predicateForEvents(withStart: todayStart, end: dayEnd, calendars: calendars)
            return ekStore.events(matching: predicate)
        }.value

        async let nextEventsTask: [EKEvent] = Task.detached(priority: .utility) { [ekStore] in
            let predicate = ekStore.predicateForEvents(withStart: tomorrowStart, end: weekAhead, calendars: calendars)
            return ekStore.events(matching: predicate)
        }.value

        // Reminders fetch already uses continuation; run its filtering work off the main thread as well
        async let todayRemindersTask: [EKReminder] = Task.detached(priority: .utility) {
            await self.fetchReminders(dueBetween: todayStart...dayEnd)
        }.value

        // Await results concurrently
        let (todayEvents, nextEvents, todayReminders) = await (todayEventsTask, nextEventsTask, todayRemindersTask)

        // Merge and sort off main actor, then publish on main
        let todayMerged: [CalendarItem] =
            todayEvents.map { CalendarItem(event: $0) } +
            todayReminders.map { $0.asCalendarItem() }

        let next7Merged: [CalendarItem] = nextEvents.map { CalendarItem(event: $0) }

        await MainActor.run {
            self.todaysItems = todayMerged.sorted { $0.startsAt < $1.startsAt }
            self.next7days   = next7Merged.sorted { $0.startsAt < $1.startsAt }
        }
    }

    private func fetchEvents(start: Date, end: Date, calendars: [EKCalendar]) -> [EKEvent] {
        let predicate = ekStore.predicateForEvents(withStart: start, end: end, calendars: calendars)
        return ekStore.events(matching: predicate)
    }

    private func fetchReminders(dueBetween range: ClosedRange<Date>) async -> [EKReminder] {
        await withCheckedContinuation { cont in
            let start = range.lowerBound
            let end = range.upperBound

            var resultsIncomplete: [EKReminder] = []
            var resultsCompleted: [EKReminder] = []
            let group = DispatchGroup()

            // Incomplete reminders (no date constraint here), we'll filter by due date in-range manually
            group.enter()
            let incompletePred = ekStore.predicateForIncompleteReminders(withDueDateStarting: nil, ending: nil, calendars: nil)
            ekStore.fetchReminders(matching: incompletePred) { reminders in
                resultsIncomplete = reminders ?? []
                group.leave()
            }

            // Completed reminders completed within range
            group.enter()
            let completedPred = ekStore.predicateForCompletedReminders(withCompletionDateStarting: start, ending: end, calendars: nil)
            ekStore.fetchReminders(matching: completedPred) { reminders in
                resultsCompleted = reminders ?? []
                group.leave()
            }

            group.notify(queue: .global(qos: .utility)) {
                // Filter incomplete to those with due in range
                let incFiltered = resultsIncomplete.filter { rem in
                    guard rem.isCompleted == false else { return false }
                    if let due = rem.dueDateComponents?.date { return range.contains(due) }
                    return false
                }
                // Completed already constrained by completion date predicate
                let merged = incFiltered + resultsCompleted
                cont.resume(returning: merged)
            }
        }
    }

    // MARK: OmniFocus via AppleScript
    nonisolated private func loadOmniFocus() async {
        do {
            // 1) Fetch raw OF projects from your JXA bridge
            let ofProjects: [OFProject] = try OmniFocusService.fetchActiveProjects(inPath: "OmniFocus/Work/Projects")

            // 2) Build initial summaries with 0% progress so UI appears immediately
            let iso = ISO8601DateFormatter()
            let initialSummaries: [ProjectSummary] = ofProjects.map { of in
                ProjectSummary(
                    title: of.name,
                    area: (of.folderPath?.contains("Personal") ?? false) ? "Personal" : "Work",
                    due: of.dueDate.flatMap { iso.date(from: $0) },
                    progress: 0, // will be updated incrementally
                    link: ProjectLink(
                        omnifocusURL: URL(string: of.url),
                        notesURL: nil,
                        notionURL: nil
                    ),
                    badge: nil
                )
            }

            // 3) Partition by due date and push to UI immediately
            let now = Date()
            let in7  = Calendar.current.date(byAdding: .day, value: 7,  to: now)!
            let in30 = Calendar.current.date(byAdding: .day, value: 30, to: now)!

            let due7  = initialSummaries.filter { $0.due.map { $0 <= in7  && $0 >= now } ?? false }
            let due30 = initialSummaries.filter { $0.due.map { $0 <= in30 && $0 >= now } ?? false }

            await MainActor.run {
                self.activeProjects = initialSummaries.sorted { ($0.due ?? .distantFuture) < ($1.due ?? .distantFuture) }
                self.ofDueNext7     = due7.sorted  { ($0.due ?? .distantFuture) < ($1.due ?? .distantFuture) }
                self.ofDueNext30    = due30.sorted { ($0.due ?? .distantFuture) < ($1.due ?? .distantFuture) }
            }

            // 4) Compute progress in the background and update incrementally
            Task.detached { [weak self] in
                guard let self else { return }
                // Buffer for coalescing updates
                actor ProgressBuffer {
                    var pending: [(String, Double)] = []
                    var lastFlush: Date = .distantPast
                    func add(_ item: (String, Double)) { pending.append(item) }
                    func takeAll() -> [(String, Double)] { defer { pending.removeAll() }; return pending }
                    func shouldFlush(now: Date) -> Bool { now.timeIntervalSince(lastFlush) >= 0.08 || pending.count >= 20 }
                    func markFlushed(at now: Date) { lastFlush = now }
                }
                let buffer = ProgressBuffer()

                await withTaskGroup(of: (String, Double).self) { group in
                    for of in ofProjects {
                        group.addTask {
                            do {
                                let flat = try OmniFocusService.fetchHierarchicalTasks(inProjectID: of.id)
                                let total = flat.count
                                if total == 0 { return (of.id, 0.0) }
                                let completed = flat.filter { $0.completed }.count
                                let progress = Double(completed) / Double(total)
                                return (of.id, progress)
                            } catch {
                                print("Progress fetch error for \(of.name):", error)
                                return (of.id, 0.0)
                            }
                        }
                    }

                    // Consumer: coalesce updates
                    for await (id, prog) in group {
                        await buffer.add((id, prog))
                        let now = Date()
                        if await buffer.shouldFlush(now: now) {
                            let batch = await buffer.takeAll()
                            await Task.yield()
                            await buffer.markFlushed(at: now)
                            await MainActor.run {
                                for (bid, bprog) in batch {
                                    if let idx = self.activeProjects.firstIndex(where: { $0.link.omnifocusURL?.lastPathComponent == bid }) {
                                        self.activeProjects[idx].progress = bprog
                                    }
                                }
                            }
                        }
                    }

                    // Final flush
                    let remaining = await buffer.takeAll()
                    if !remaining.isEmpty {
                        await MainActor.run {
                            for (bid, bprog) in remaining {
                                if let idx = self.activeProjects.firstIndex(where: { $0.link.omnifocusURL?.lastPathComponent == bid }) {
                                    self.activeProjects[idx].progress = bprog
                                }
                            }
                        }
                    }
                }
            }
        } catch {
            print("OmniFocus fetch error:", error)
            await MainActor.run {
                self.activeProjects = []
                self.ofDueNext7 = []
                self.ofDueNext30 = []
            }
        }
    }

    // MARK: - Open in Calendar/Reminders
    func openCalendar(for item: CalendarItem) {
        if item.isReminder {
            // For reminders, just open the day in Calendar to avoid accidental event matches
            calendarService.openCalendarDay(item.startsAt)
        } else {
            calendarService.openCalendarEvent(
                title: item.title,
                start: item.startsAt,
                calendarName: item.calendar,
                end: item.endsAt,
                isAllDay: item.isAllDay,
                location: item.location,
                icsUID: item.icsUID
            )
        }
    }

    // MARK: - Targeted refreshes
    nonisolated func refreshCalendar() async {
        await MainActor.run { self.isRefreshingCalendar = true }
        defer { Task { await MainActor.run { self.isRefreshingCalendar = false } } }
        await self.loadCalendarAndReminders()
    }
}
