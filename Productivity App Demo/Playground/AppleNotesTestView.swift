//
//  AppleNotesTestView.swift
//  Productivity App Demo
//
//  Created by Jiayou Tao on 9/30/25.
//

//
//  OmniFocusTestView.swift
//  Productivity App Demo
//
//  Created by Jiayou Tao on 9/25/25.
//
import SwiftUI

struct AppleNotesTestView: View {
    var body: some View {
        Text("OmniFocus Test View")
        
        Button("Test Apple Notes flow") {
            // create for loop with 3 repetitions
            let account = "iCloud"                  // or "On My Mac" on some setups
            let folder  = ["Sandbox", "Demo"]       // will be created if missing
            let title   = "AppleNotesService Test"
            
            do {
                // 1) Ensure folder path exists
                _ = try AppleNotesService.ensureFolderPath(account: account, folderPath: folder)

                // 2) Create or get note + get deep link
                let created = try AppleNotesService.upsertNote(
                    account: account,
                    folderPath: folder,
                    title: title,
                    initialHTML: "<div><h3>Created</h3><p>\(ISO8601DateFormatter().string(from: .init()))</p></div>",
                    appendHTML: nil // not appending yet
                )
                print("Created/Found note link:", created.link)
                // open apple note
                AppleNotesService.revealNoteByCoreDataID(created.id)

                // (Optional) Open it in Notes
                if let url = URL(string: created.link) { NSWorkspace.shared.open(url) }

                // 3) Append some content
                let appended = try AppleNotesService.appendToNote(
                    account: account,
                    folderPath: folder,
                    title: title,
                    htmlToAppend: "<div><hr><p>Appended at \(ISO8601DateFormatter().string(from: .init()))</p></div>"
                )
                print("After append, link:", appended.link)

                // 4) Read back body to confirm
                let readBack = try AppleNotesService.readNote(
                    account: account,
                    folderPath: folder,
                    title: title
                )
                print("Body length:", readBack.bodyHTML.count)
                print("Deep link:", readBack.link)

            } catch {
                print("❌ Notes test failed:", error.localizedDescription)
            }
            
        }
        
        
    }
}
