//
//  OmniFocusTestView.swift
//  Productivity App Demo
//
//  Created by Jiayou Tao on 9/25/25.
//
import SwiftUI

struct OmniFocusTestView: View {
    var body: some View {
        Text("OmniFocus Test View")
        
        Button("Run OmniFocus Script") {
            
            // create for loop with 3 repetitions
            
            
            let jsToCreateInboxTask = """
            (() => {
                task = new Task("My Task", inbox.beginning)
                task.note = "Created from inline OmniJS (macOS app)";
            })();
            """
            let status = OmniFocusService.runInlineOmniJS(jsToCreateInboxTask)
            print(status)
        }
        
        Button("Test fetch tasks from OmniFocus") {
            do {
                let inboxTasks = try OmniFocusService.fetchInboxTasks()
                // Update your UI
                print("Fetched \(inboxTasks.count) inbox tasks")
            } catch {
                print("Failed: \(error)")
            }
        }

        
        Button("Test fetch projects from OmniFocus") {
            do {
                let projects = try OmniFocusService.fetchActiveProjects()
                print("Active projects: \(projects.count)")
                for project in projects {
                    print("• \(project.name) — \(project.url) - \(project.id)")
                }
            } catch {
                print("Failed: \(error)")
            }
        }
        
        Button("Test fetch flattened tasks in a project from OmniFocus") {
            do {
                let tasks = try OmniFocusService.fetchTasks(inProjectID: "phO4hPs0MQh")
                print("Found \(tasks.count) tasks in \(tasks.first?.project ?? "(project)")")
                tasks.forEach { print("• \($0.name)  [\($0.completed ? "✓" : " ")]") }
            } catch {
                print("Failed: \(error)")
            }
        }
        
        Button("Test fetch leveled tasks in a project from OmniFocus") {
            do {
                let flat = try OmniFocusService.fetchHierarchicalTasks(inProjectID: "phO4hPs0MQh")

                // 2) Build the tree
                let roots = OmniFocusService.buildTaskTree(from: flat)   // or flat.asTaskTree() if you made the extension

                // 3) Print roots + all children (any nesting depth)
                print("Root tasks: \(roots.count)")
                OmniFocusService.printTaskTree(roots)
            } catch {
                print("Error: \(error)")
            }
        }
        
        
    }
}
