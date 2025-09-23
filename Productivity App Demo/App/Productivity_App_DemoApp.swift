//
//  Productivity_App_DemoApp.swift
//  Productivity App Demo
//
//  Created by Jiayou Tao on 9/23/25.
//

import SwiftUI

@main
struct Productivity_App_DemoApp: App {
    init() {
//        print("This is a test log!!")
        Task {
            let service = CalendarService()
            if await service.requestCalendarAccess() {
                let start = Calendar.current.startOfDay(for: Date())
                let end = Calendar.current.date(byAdding: .day, value: 1, to: start)!
                let events = service.events(from: start, to: end)
                print("Found \(events.count) events today")
            } else {
                print("Calendar access denied")
            }
        }
    }
    
    var body: some Scene {
        WindowGroup {
            ContentView()
            
//            TestContentView()
//            CalendarTestView()
//            OmniFocusTestView()
//            AppleNotesTestView()
        }
        .windowStyle(.hiddenTitleBar)
        .defaultSize(width: 1000, height: 700)   // 👈 default size
    }
}
