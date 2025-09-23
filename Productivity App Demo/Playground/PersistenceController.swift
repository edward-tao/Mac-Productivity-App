// PersistenceController.swift
// Core Data stack setup for the app.

import Foundation
import CoreData

final class PersistenceController {
    static let shared = PersistenceController()

    let container: NSPersistentContainer

    init(inMemory: Bool = false) {
        // IMPORTANT: Ensure the name matches your .xcdatamodeld filename
        container = NSPersistentContainer(name: "Model")
        if inMemory {
            container.persistentStoreDescriptions.first?.url = URL(fileURLWithPath: "/dev/null")
        }
        container.loadPersistentStores { _, error in
            if let error = error as NSError? {
                fatalError("Unresolved error \(error), \(error.userInfo)")
            }
        }
        // Merge changes and prefer in-memory changes on conflicts
        container.viewContext.automaticallyMergesChangesFromParent = true
        container.viewContext.mergePolicy = NSMergeByPropertyObjectTrumpMergePolicy
    }
}

extension NSManagedObjectContext {
    func saveIfNeeded() {
        if hasChanges {
            do { try save() } catch {
                // In production, handle/log the error appropriately
                print("Core Data save error: \(error)")
            }
        }
    }
}
