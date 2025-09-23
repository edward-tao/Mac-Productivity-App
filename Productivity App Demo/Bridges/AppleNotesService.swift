import Foundation
import AppKit

// MARK: - Models you’ll get back from JSON
struct ANoteSummary: Decodable {
    let id: String                       // Core Data ID: x-coredata://.../ICNote/p####
    let title: String
    let account: String
    let folderPath: [String]
    let modificationDate: String?        // ISO8601
    let link: String                     // Proper deep link if available, else ""
}

struct ANoteDetail: Decodable {
    let id: String                       // Core Data ID
    let title: String
    let account: String
    let folderPath: [String]
    let bodyHTML: String
    let creationDate: String?
    let modificationDate: String?
    let link: String                     // Proper deep link if available, else ""
}

enum AppleNotesService {
    
    // MARK: - Public API

    /// Ensure folder path exists under account (e.g. ["Projects","MyApp"])
    @discardableResult
    static func ensureFolderPath(account: String = "iCloud",
                                 folderPath: [String]) throws -> Bool {
        let jxa = #"""
        const Notes = Application('Notes');
        const accountName = %(account)s;
        const folderPath = %(folderPath)s; // array

        function ensurePath(accountName, parts){
          const acc = Notes.accounts.byName(accountName);
          if (!acc.exists()) throw new Error("Account not found: " + accountName);
          let container = acc;
          parts.forEach(name => {
            let f = container.folders.byName(name);
            if (!f.exists()) container.folders.push(Notes.Folder({ name }));
            container = container.folders.byName(name);
          });
          return true;
        }

        JSON.stringify(ensurePath(accountName, folderPath));
        """#
        .replacingOccurrences(of: "%(account)s", with: json(account))
        .replacingOccurrences(of: "%(folderPath)s", with: json(folderPath))

        return try runJXA(jxa, as: Bool.self)
    }

    /// Create or update a note (by exact title) and return its deep link.
    /// If note doesn't exist, create with `initialHTML`; if it exists and `appendHTML` provided, append.
    static func upsertNote(account: String = "iCloud",
                           folderPath: [String],
                           title: String,
                           initialHTML: String = "<div></div>",
                           appendHTML: String? = nil) throws -> ANoteSummary {
        let jxa = #"""
        const Notes = Application('Notes');
        const accountName = %(account)s;
        const folderPath  = %(folderPath)s;
        const noteTitle   = %(title)s;
        const initialHTML = %(initialHTML)s;
        const appendHTML  = %(appendHTML)s;

        // === Helpers for deep link ===
        ObjC.import('stdlib');
        function iso(d){ return d ? d.toISOString() : null; }
        function notesIdentifierFromCoreDataID(coreDataURL) {
          // expects .../ICNote/p#### at the end
          const m = /\/ICNote\/p(\d+)$/.exec(coreDataURL);
          if (!m) return null;
          const pk = m[1];
          const home = $.getenv('HOME').toString();
          const db = home + "/Library/Group Containers/group.com.apple.notes/NoteStore.sqlite";
          const cmd = `/usr/bin/sqlite3 -readonly -noheader "${db}" "SELECT ZIDENTIFIER FROM ZICCLOUDSYNCINGOBJECT WHERE Z_PK = ${pk}"`;
          try {
            const app = Application.currentApplication();
            app.includeStandardAdditions = true;
            const out = app.doShellScript(cmd).trim();
            return out.length ? out : null;
          } catch (e) {
            return null; // likely no FDA / sandbox
          }
        }
        function deepLinkForNote(coreID) {
          const ident = notesIdentifierFromCoreDataID(coreID);
          return ident ? `notes://showNote?identifier=${ident}` : "";
        }

        function ensureFolder(accountName, parts){
          const acc = Notes.accounts.byName(accountName);
          if (!acc.exists()) throw new Error("Account not found: " + accountName);
          let container = acc;
          parts.forEach(name => {
            let f = container.folders.byName(name);
            if (!f.exists()) container.folders.push(Notes.Folder({ name }));
            container = container.folders.byName(name);
          });
          return container;
        }

        const folder = ensureFolder(accountName, folderPath);
        let note = folder.notes.byName(noteTitle);
        if (!note.exists()) {
          note = Notes.Note({ name: noteTitle, body: initialHTML });
          folder.notes.push(note);
        } else if (appendHTML) {
          note.body = note.body() + appendHTML;
        }

        const coreID = note.id(); // x-coredata://.../ICNote/p####
        const link   = deepLinkForNote(coreID);

        JSON.stringify({
          id: coreID,
          title: note.name(),
          account: accountName,
          folderPath,
          modificationDate: iso(note.modificationDate()),
          link: link // empty string if unavailable
        });
        """#
        .replacingOccurrences(of: "%(account)s", with: json(account))
        .replacingOccurrences(of: "%(folderPath)s", with: json(folderPath))
        .replacingOccurrences(of: "%(title)s", with: json(title))
        .replacingOccurrences(of: "%(initialHTML)s", with: json(initialHTML))
        .replacingOccurrences(of: "%(appendHTML)s", with: appendHTML != nil ? json(appendHTML!) : "null")

        return try runJXA(jxa, as: ANoteSummary.self)
    }

    /// Append HTML to an existing note (by exact title). Throws if not found.
    static func appendToNote(account: String = "iCloud",
                             folderPath: [String],
                             title: String,
                             htmlToAppend: String) throws -> ANoteSummary {
        let jxa = #"""
        const Notes = Application('Notes');
        const accountName = %(account)s;
        const folderPath  = %(folderPath)s;
        const noteTitle   = %(title)s;
        const htmlToAppend = %(html)s;

        // === Helpers for deep link ===
        ObjC.import('stdlib');
        function iso(d){ return d ? d.toISOString() : null; }
        function notesIdentifierFromCoreDataID(coreDataURL) {
          const m = /\/ICNote\/p(\d+)$/.exec(coreDataURL);
          if (!m) return null;
          const pk = m[1];
          const home = $.getenv('HOME').toString();
          const db = home + "/Library/Group Containers/group.com.apple.notes/NoteStore.sqlite";
          const cmd = `/usr/bin/sqlite3 -readonly -noheader "${db}" "SELECT ZIDENTIFIER FROM ZICCLOUDSYNCINGOBJECT WHERE Z_PK = ${pk}"`;
          try {
            const app = Application.currentApplication();
            app.includeStandardAdditions = true;
            const out = app.doShellScript(cmd).trim();
            return out.length ? out : null;
          } catch (e) { return null; }
        }
        function deepLinkForNote(coreID) {
          const ident = notesIdentifierFromCoreDataID(coreID);
          return ident ? `notes://showNote?identifier=${ident}` : "";
        }

        function getFolder(accountName, parts){
          const acc = Notes.accounts.byName(accountName);
          if (!acc.exists()) throw new Error("Account not found: " + accountName);
          let container = acc;
          parts.forEach(name => {
            container = container.folders.byName(name);
            if (!container.exists()) throw new Error("Folder not found in path segment: " + name);
          });
          return container;
        }

        const folder = getFolder(accountName, folderPath);
        let note = folder.notes.byName(noteTitle);
        if (!note.exists()) throw new Error("Note not found: " + noteTitle);
        note.body = note.body() + htmlToAppend;

        const coreID = note.id();
        const link   = deepLinkForNote(coreID);

        JSON.stringify({
          id: coreID,
          title: note.name(),
          account: accountName,
          folderPath,
          modificationDate: iso(note.modificationDate()),
          link: link
        });
        """#
        .replacingOccurrences(of: "%(account)s", with: json(account))
        .replacingOccurrences(of: "%(folderPath)s", with: json(folderPath))
        .replacingOccurrences(of: "%(title)s", with: json(title))
        .replacingOccurrences(of: "%(html)s", with: json(htmlToAppend))

        return try runJXA(jxa, as: ANoteSummary.self)
    }

    /// Overwrite a note’s entire HTML body (by exact title). Throws if not found.
    static func setNoteBody(account: String = "iCloud",
                            folderPath: [String],
                            title: String,
                            htmlBody: String) throws -> ANoteSummary {
        let jxa = #"""
        const Notes = Application('Notes');
        const accountName = %(account)s;
        const folderPath  = %(folderPath)s;
        const noteTitle   = %(title)s;
        const htmlBody    = %(html)s;

        // === Helpers for deep link ===
        ObjC.import('stdlib');
        function iso(d){ return d ? d.toISOString() : null; }
        function notesIdentifierFromCoreDataID(coreDataURL) {
          const m = /\/ICNote\/p(\d+)$/.exec(coreDataURL);
          if (!m) return null;
          const pk = m[1];
          const home = $.getenv('HOME').toString();
          const db = home + "/Library/Group Containers/group.com.apple.notes/NoteStore.sqlite";
          const cmd = `/usr/bin/sqlite3 -readonly -noheader "${db}" "SELECT ZIDENTIFIER FROM ZICCLOUDSYNCINGOBJECT WHERE Z_PK = ${pk}"`;
          try {
            const app = Application.currentApplication();
            app.includeStandardAdditions = true;
            const out = app.doShellScript(cmd).trim();
            return out.length ? out : null;
          } catch (e) { return null; }
        }
        function deepLinkForNote(coreID) {
          const ident = notesIdentifierFromCoreDataID(coreID);
          return ident ? `notes://showNote?identifier=${ident}` : "";
        }

        function getFolder(accountName, parts){
          const acc = Notes.accounts.byName(accountName);
          if (!acc.exists()) throw new Error("Account not found: " + accountName);
          let container = acc;
          parts.forEach(name => {
            container = container.folders.byName(name);
            if (!container.exists()) throw new Error("Folder not found: " + name);
          });
          return container;
        }

        const folder = getFolder(accountName, folderPath);
        let note = folder.notes.byName(noteTitle);
        if (!note.exists()) throw new Error("Note not found: " + noteTitle);
        note.body = htmlBody;

        const coreID = note.id();
        const link   = deepLinkForNote(coreID);

        JSON.stringify({
          id: coreID,
          title: note.name(),
          account: accountName,
          folderPath,
          modificationDate: iso(note.modificationDate()),
          link: link
        });
        """#
        .replacingOccurrences(of: "%(account)s", with: json(account))
        .replacingOccurrences(of: "%(folderPath)s", with: json(folderPath))
        .replacingOccurrences(of: "%(title)s", with: json(title))
        .replacingOccurrences(of: "%(html)s", with: json(htmlBody))

        return try runJXA(jxa, as: ANoteSummary.self)
    }

    /// Read a note’s details and HTML body (by exact title).
    static func readNote(account: String = "iCloud",
                         folderPath: [String],
                         title: String) throws -> ANoteDetail {
        let jxa = #"""
        const Notes = Application('Notes');
        const accountName = %(account)s;
        const folderPath  = %(folderPath)s;
        const noteTitle   = %(title)s;

        // === Helpers for deep link ===
        ObjC.import('stdlib');
        function iso(d){ return d ? d.toISOString() : null; }
        function notesIdentifierFromCoreDataID(coreDataURL) {
          const m = /\/ICNote\/p(\d+)$/.exec(coreDataURL);
          if (!m) return null;
          const pk = m[1];
          const home = $.getenv('HOME').toString();
          const db = home + "/Library/Group Containers/group.com.apple.notes/NoteStore.sqlite";
          const cmd = `/usr/bin/sqlite3 -readonly -noheader "${db}" "SELECT ZIDENTIFIER FROM ZICCLOUDSYNCINGOBJECT WHERE Z_PK = ${pk}"`;
          try {
            const app = Application.currentApplication();
            app.includeStandardAdditions = true;
            const out = app.doShellScript(cmd).trim();
            return out.length ? out : null;
          } catch (e) { return null; }
        }
        function deepLinkForNote(coreID) {
          const ident = notesIdentifierFromCoreDataID(coreID);
          return ident ? `notes://showNote?identifier=${ident}` : "";
        }

        function getFolder(accountName, parts){
          const acc = Notes.accounts.byName(accountName);
          if (!acc.exists()) throw new Error("Account not found: " + accountName);
          let container = acc;
          parts.forEach(name => {
            container = container.folders.byName(name);
            if (!container.exists()) throw new Error("Folder not found: " + name);
          });
          return container;
        }

        const folder = getFolder(accountName, folderPath);
        let note = folder.notes.byName(noteTitle);
        if (!note.exists()) throw new Error("Note not found: " + noteTitle);

        const coreID = note.id();
        const out = {
          id: coreID,
          title: note.name(),
          account: accountName,
          folderPath,
          bodyHTML: note.body(),
          creationDate: iso(note.creationDate()),
          modificationDate: iso(note.modificationDate()),
          link: deepLinkForNote(coreID)
        };

        JSON.stringify(out);
        """#
        .replacingOccurrences(of: "%(account)s", with: json(account))
        .replacingOccurrences(of: "%(folderPath)s", with: json(folderPath))
        .replacingOccurrences(of: "%(title)s", with: json(title))

        return try runJXA(jxa, as: ANoteDetail.self)
    }

    /// List notes in a folder (summaries, no body).
    static func listNotes(account: String = "iCloud",
                          folderPath: [String]) throws -> [ANoteSummary] {
        let jxa = #"""
        const Notes = Application('Notes');
        const accountName = %(account)s;
        const folderPath  = %(folderPath)s;

        // === Helpers for deep link ===
        ObjC.import('stdlib');
        function iso(d){ return d ? d.toISOString() : null; }
        function notesIdentifierFromCoreDataID(coreDataURL) {
          const m = /\/ICNote\/p(\d+)$/.exec(coreDataURL);
          if (!m) return null;
          const pk = m[1];
          const home = $.getenv('HOME').toString();
          const db = home + "/Library/Group Containers/group.com.apple.notes/NoteStore.sqlite";
          const cmd = `/usr/bin/sqlite3 -readonly -noheader "${db}" "SELECT ZIDENTIFIER FROM ZICCLOUDSYNCINGOBJECT WHERE Z_PK = ${pk}"`;
          try {
            const app = Application.currentApplication();
            app.includeStandardAdditions = true;
            const out = app.doShellScript(cmd).trim();
            return out.length ? out : null;
          } catch (e) { return null; }
        }
        function deepLinkForNote(coreID) {
          const ident = notesIdentifierFromCoreDataID(coreID);
          return ident ? `notes://showNote?identifier=${ident}` : "";
        }

        function getFolder(accountName, parts){
          const acc = Notes.accounts.byName(accountName);
          if (!acc.exists()) throw new Error("Account not found: " + accountName);
          let container = acc;
          parts.forEach(name => {
            container = container.folders.byName(name);
            if (!container.exists()) throw new Error("Folder not found: " + name);
          });
          return container;
        }

        const folder = getFolder(accountName, folderPath);
        const arr = folder.notes().map(n => {
          const coreID = n.id();
          return {
            id: coreID,
            title: n.name(),
            account: accountName,
            folderPath,
            modificationDate: iso(n.modificationDate()),
            link: deepLinkForNote(coreID)
          };
        });

        JSON.stringify(arr);
        """#
        .replacingOccurrences(of: "%(account)s", with: json(account))
        .replacingOccurrences(of: "%(folderPath)s", with: json(folderPath))

        return try runJXA(jxa, as: [ANoteSummary].self)
    }

    /// Delete a note (by exact title). Returns true if deleted, false if not found.
    @discardableResult
    static func deleteNote(account: String = "iCloud",
                           folderPath: [String],
                           title: String) throws -> Bool {
        let jxa = #"""
        const Notes = Application('Notes');
        const accountName = %(account)s;
        const folderPath  = %(folderPath)s;
        const noteTitle   = %(title)s;

        function getFolder(accountName, parts){
          const acc = Notes.accounts.byName(accountName);
          if (!acc.exists()) throw new Error("Account not found: " + accountName);
          let container = acc;
          parts.forEach(name => {
            container = container.folders.byName(name);
            if (!container.exists()) throw new Error("Folder not found: " + name);
          });
          return container;
        }

        const folder = getFolder(accountName, folderPath);
        let note = folder.notes.byName(noteTitle);
        if (!note.exists()) { JSON.stringify(false); }
        else {
          note.delete();
          JSON.stringify(true);
        }
        """#
        .replacingOccurrences(of: "%(account)s", with: json(account))
        .replacingOccurrences(of: "%(folderPath)s", with: json(folderPath))
        .replacingOccurrences(of: "%(title)s", with: json(title))

        return try runJXA(jxa, as: Bool.self)
    }

    // MARK: - Fallback opener (when link == "")
    static func revealNoteByCoreDataID(_ coreDataID: String) {
        // AppleScript is more reliable than JXA here.
        let script = """
        tell application "Notes"
            activate
            try
                show note id \(coreDataID.appleScriptLiteral)
            on error errMsg number errNum
                error "Notes reveal failed: " & errMsg
            end try
        end tell
        """
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/osascript")
        process.arguments = ["-e", script]

        let err = Pipe()
        process.standardError = err
        do {
            try process.run()
            process.waitUntilExit()
            if process.terminationStatus != 0 {
                let e = String(data: err.fileHandleForReading.readDataToEndOfFile(), encoding: .utf8) ?? ""
                print("❌ AppleScript reveal failed:", e)
            }
        } catch {
            print("❌ Could not launch osascript:", error.localizedDescription)
        }
    }

    // Helper: safely quote Core Data ID for AppleScript
    private static func debugAppleScriptEscape(_ s: String) -> String {
        // escape backslashes and quotes
        return s
            .replacingOccurrences(of: "\\", with: "\\\\")
            .replacingOccurrences(of: "\"", with: "\\\"")
    }

    // MARK: - JXA runner
    private static func runJXA<T: Decodable>(_ jxa: String, as type: T.Type) throws -> T {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/osascript")
        process.arguments = ["-l", "JavaScript", "-e", jxa]

        let out = Pipe()
        let err = Pipe()
        process.standardOutput = out
        process.standardError  = err

        try process.run()
        process.waitUntilExit()

        if process.terminationStatus != 0 {
            let e = String(data: err.fileHandleForReading.readDataToEndOfFile(), encoding: .utf8) ?? "Unknown error"
            throw NSError(domain: "AppleNotesService", code: Int(process.terminationStatus),
                          userInfo: [NSLocalizedDescriptionKey: "osascript failed: \(e)"])
        }

        let data = out.fileHandleForReading.readDataToEndOfFile()
        let dec = JSONDecoder()
        return try dec.decode(T.self, from: data)
    }

    // MARK: - JSON injection helper
    private static func json<T: Encodable>(_ value: T) -> String {
        let data = try! JSONEncoder().encode(value)
        return String(data: data, encoding: .utf8)!
    }
}

private extension String {
    /// Wrap a Swift string as a valid AppleScript string literal.
    var appleScriptLiteral: String {
        let escaped = self
            .replacingOccurrences(of: "\\", with: "\\\\")
            .replacingOccurrences(of: "\"", with: "\\\"")
        return "\"\(escaped)\""
    }
}
