//
//  OmniFocusService.swift
//  Productivity App Demo
//
//  Created by Jiayou Tao on 9/25/25.
//
import AppKit

struct OFTask: Decodable {
    let id: String
    let name: String
    let note: String?
    let due: String?
    let deferDate: String?
    let tags: [String]
    let project: String?
    let flagged: Bool
    let completed: Bool
    let projectName: String?
    let parentTaskID: String?
    let parentTaskName: String?
    let isActionGroup: Bool?
    let url: String?
    
    // NEW: hierarchy hints
    let parent: String?        // parent task id (action group); nil if top-level in project
    let parentName: String?
    let level: Int?            // 0 = direct child of project, 1 = child of that, etc.
    let order: Int?            // index within its parent, preserving OmniFocus order
    
    private enum CodingKeys: String, CodingKey {
        case id, name, note, due, tags, project, flagged, completed, projectName, parentTaskID, parentTaskName, isActionGroup, url
        case deferDate = "defer"
        case parent, parentName, level, order
    }
}

final class TaskNode: Identifiable {
    let id: String
    let task: OFTask
    var children: [TaskNode] = []

    init(id: String, task: OFTask, children: [TaskNode] = []) {
        self.id = id
        self.task = task
        self.children = children
    }
}

struct OFProject: Codable, Identifiable {
    let id: String
    let name: String
    let status: String          // e.g. "active", "onHold", "completed", "dropped"
    let note: String?
    let flagged: Bool
    let completed: Bool
    let deferDate: String?
    let dueDate: String?
    let estimatedMinutes: Double?
    let tags: [String]
    let url: String
    let folderPath: String?
}

// Optional conveniences (only if you need them):
extension OFProject {
    var due: Date? {
        dueDate.flatMap { ISO8601DateFormatter().date(from: $0) }
    }
    var deferUntil: Date? {
        deferDate.flatMap { ISO8601DateFormatter().date(from: $0) }
    }
}

struct OFPerspective: Codable, Identifiable {
    let id: String
    let name: String
    let perspectiveKind: String
    let url: String?
}

private struct Payload: Decodable {
    let kind: String
    let type: String
    let version: Int
    let data: [OFTask]
}

enum OmniFocusService {
    static func runInlineOmniJS(_ js: String) -> Bool {
        // Percent-encode script for URL
        var allowed = CharacterSet.urlQueryAllowed
        allowed.remove(charactersIn: "+&?=%#")
        let encoded = js
            .addingPercentEncoding(withAllowedCharacters: allowed)?
            .replacingOccurrences(of: "\n", with: "%0A")
            .replacingOccurrences(of: "\r", with: "%0D")

        guard let encodedScript = encoded,
              let url = URL(string: "omnifocus:///omnijs-run?script=\(encodedScript)") else {
            NSLog("❌ Failed to encode inline JS")
            return false
        }

        return NSWorkspace.shared.open(url)
    }
    
    static func fetchInboxTasks() throws -> [OFTask] {
        let jxa = #"""
        const of = Application('OmniFocus');
        const doc = of.defaultDocument();
        const inbox = doc.inboxTasks();

        function iso(d) { return d ? d.toISOString() : null; }

        const result = inbox.map(t => ({
          id: t.id(),
          name: t.name(),
          note: t.note() || null,
          flagged: t.flagged(),
          completed: t.completed(),
          deferDate: iso(t.deferDate()),
          dueDate: iso(t.dueDate()),
          tags: (t.tags ? t.tags().map(tag => tag.name()) : [])
        }));

        JSON.stringify(result);
        """#
        return try runJXA(jxa, as: [OFTask].self)
    }
    
    // fetch All active projects
static func fetchActiveProjects() throws -> [OFProject] {
        let jxa = #"""
        const of = Application('OmniFocus');
        const doc = of.defaultDocument();
        const projects = doc.flattenedProjects();

        // Safe property getter
        function prop(o, key) {
          if (!o) return undefined;
          try { return o[key](); } catch (e1) {
            try { return o[key]; } catch (e2) { return undefined; }
          }
        }

        function iso(d) { return d ? d.toISOString() : null; }

        // --- REPLACED: super-simple, reliable folder path climb ---
        // Build "Work / Projects / ACME" from root → leaf.
        function folderPathOf(p) {
          const parts = [];
          let f = prop(p, 'folder');              // immediate folder (or undefined)
          let safety = 0;

          // tiny helper to call a method without throwing
          function call(fn) { try { return fn(); } catch (e) { return undefined; } }

          while (f && safety++ < 50) {
            const nm = prop(f, 'name');
            if (nm) parts.unshift(String(nm));

            // go up one level
            const parent = call(() => f.container());
            // If parent has no name, it's (almost surely) the document → stop.
            const parentName = prop(parent, 'name');
            if (!parent || typeof parentName === 'undefined') break;

            f = parent;
          }
          return parts.length ? parts.join('/') : null;    // use "/" (or change to " › ")
        }
        // --- end replacement ---

        function getStableID(p) {
          const candidates = [
            prop(p, 'id'),
            prop(p, 'persistentIdentifier'),
            prop(p, 'objectIdentifier'),
            prop(p, 'taskIdentifier')
          ].filter(Boolean);
          if (candidates.length) return String(candidates[0]);
          const name = String(prop(p, 'name') || 'Unnamed');
          const due  = prop(p, 'dueDate') ? prop(p, 'dueDate').toISOString() : '';
          const defr = prop(p, 'deferDate') ? prop(p, 'deferDate').toISOString() : '';
          return `fallback:${name}:${due}:${defr}`;
        }

        function tagNamesOf(p) {
          const tagsVal = prop(p, 'tags');
          if (!tagsVal) return [];
          return Array.from(tagsVal).map(t => String(prop(t, 'name') || ''));
        }

        const result = Array.from(projects)
          .filter(p => !prop(p, 'completed'))
          .map(p => ({
            id: getStableID(p),
            name: String(prop(p, 'name') || ''),
            status: String(prop(p, 'status') || ''),
            note: prop(p, 'note') || null,
            flagged: !!prop(p, 'flagged'),
            completed: !!prop(p, 'completed'),
            deferDate: iso(prop(p, 'deferDate')),
            dueDate: iso(prop(p, 'dueDate')),
            tags: tagNamesOf(p),
            folderPath: folderPathOf(p),                     // <-- now accurate
            url: "omnifocus:///task/" + String(prop(p, 'id') || getStableID(p))
          }));

        JSON.stringify(result);
        """#
        return try runJXA(jxa, as: [OFProject].self)
    }
    
    static func fetchActiveProjects(inPath path: String,
                                        includeDescendants: Bool = true) throws -> [OFProject] {
        let all = try fetchActiveProjects()
        let target = path.lowercased()

        return all.filter { project in
            guard let fp = project.folderPath?.lowercased() else { return false }
            if includeDescendants {
                return fp == target || fp.hasPrefix(target + " / ")
            } else {
                return fp == target
            }
        }
    }
    
    
    
    // will return all tasks in flatten order. no hierarchy relationship
    static func fetchTasks(inProjectID projectID: String) throws -> [OFTask] {
        // JXA emits keys exactly as your OFTask expects:
        // id, name, note, due, defer, tags, project, flagged, completed
        let jxa = #"""
        const of = Application('OmniFocus');
        const doc = of.defaultDocument();

        function iso(d) { return d ? d.toISOString() : null; }

        // ----- input from Swift -----
        const wantedID = "%@";

        // Find project by id (preferred) or exact name (fallback)
        const allProjects = (typeof doc.flattenedProjects === 'function')
          ? doc.flattenedProjects() : doc.projects();

        function matchProject(p, target) {
          try {
            if (p.id && p.id() && String(p.id()) === target) return true;
          } catch(e) {}
          try {
            if (p.persistentIdentifier && p.persistentIdentifier() && String(p.persistentIdentifier()) === target) return true;
          } catch(e) {}
          try {
            if (p.objectIdentifier && p.objectIdentifier() && String(p.objectIdentifier()) === target) return true;
          } catch(e) {}
          try {
            if (String(p.name()) === target) return true;
          } catch(e) {}
          return false;
        }

        const proj = Array.from(allProjects).find(p => matchProject(p, wantedID));
        if (!proj) {
          JSON.stringify([]); // not found → empty list
        } else {
          const projID = (proj.id && proj.id()) ? String(proj.id()) : (
                          (proj.persistentIdentifier && proj.persistentIdentifier()) ? String(proj.persistentIdentifier()) :
                          (proj.objectIdentifier && proj.objectIdentifier()) ? String(proj.objectIdentifier()) : "");
          const projName = String(proj.name ? proj.name() : "");

          const allTasks = (typeof doc.flattenedTasks === 'function') ? doc.flattenedTasks() : doc.tasks();

          // Keep only tasks whose containingProject is our target project
          const tasks = Array.from(allTasks).filter(t => {
            try {
              const cp = t.containingProject ? t.containingProject() : null;
              if (!cp) return false;
              // Match by id or name
              const cid = (cp.id && cp.id()) ? String(cp.id()) :
                          (cp.persistentIdentifier && cp.persistentIdentifier()) ? String(cp.persistentIdentifier()) :
                          (cp.objectIdentifier && cp.objectIdentifier()) ? String(cp.objectIdentifier()) : "";
              if (cid && projID && cid === projID) return true;
              const cname = String(cp.name ? cp.name() : "");
              return cname === projName;
            } catch(e) { return false; }
          });

          const result = tasks.map(t => {
            let id = "";
            try { id = String(t.id()); } catch(e) {}
            if (!id) {
              try { id = String(t.persistentIdentifier()); } catch(e) {}
            }
            if (!id) {
              try { id = String(t.objectIdentifier()); } catch(e) {}
            }
            if (!id) { id = "fallback:" + String(t.name ? t.name() : ""); }

            const tagNames = [];
            try {
              const ts = t.tags ? t.tags() : [];
              Array.from(ts).forEach(tag => {
                try { tagNames.push(String(tag.name())); } catch(e) {}
              });
            } catch(e) {}

            return {
              id: id,
              name: String(t.name ? t.name() : ""),
              note: (t.note ? t.note() : null),
              due: iso(t.dueDate ? t.dueDate() : null),
              defer: iso(t.deferDate ? t.deferDate() : null),
              tags: tagNames,
              project: projName,
              flagged: !!(t.flagged && t.flagged()),
              completed: !!(t.completed && t.completed())
            };
          });

          JSON.stringify(result);
        }
        """#
        .replacingOccurrences(of: "%@", with: projectID.replacingOccurrences(of: "\"", with: "\\\""))

        return try runJXA(jxa, as: [OFTask].self)
    }
    
    static func fetchHierarchicalTasks(inProjectID projectID: String) throws -> [OFTask] {
        let jxa = #"""
        const of = Application('OmniFocus');
        const doc = of.defaultDocument();

        function iso(d) { return d ? d.toISOString() : null; }
        function sid(o) {
          try { if (o.id) return String(o.id()); } catch(e){}
          try { if (o.persistentIdentifier) return String(o.persistentIdentifier()); } catch(e){}
          try { if (o.objectIdentifier) return String(o.objectIdentifier()); } catch(e){}
          return "";
        }

        const wantedID = "%@";

        // find project by id or exact name (fallback)
        const projs = (typeof doc.flattenedProjects === 'function') ? doc.flattenedProjects() : doc.projects();
        const proj = Array.from(projs).find(p => {
          const ids = [sid(p)];
          return ids.includes(wantedID) || String(p.name ? p.name() : "") === wantedID;
        });

        if (!proj) { JSON.stringify([]); } else {
          const projName = String(proj.name ? proj.name() : "");
          const out = [];

          // depth-first traversal preserving OmniFocus order
          function walk(tasks, parentID, parentName, level) {
            const arr = Array.from(tasks || []);
            for (let i = 0; i < arr.length; i++) {
              const t = arr[i];
              const id = sid(t) || ("fallback:" + String(t.name ? t.name() : ""));
              // collect tag names
              const tagNames = [];
              try {
                const ts = t.tags ? t.tags() : [];
                Array.from(ts).forEach(tag => { try { tagNames.push(String(tag.name())); } catch(e){} });
              } catch(e){}

              out.push({
                id: id,
                name: String(t.name ? t.name() : ""),
                note: (t.note ? t.note() : null),
                due: iso(t.dueDate ? t.dueDate() : null),
                defer: iso(t.deferDate ? t.deferDate() : null),
                tags: tagNames,
                project: projName,
                flagged: !!(t.flagged && t.flagged()),
                completed: !!(t.completed && t.completed()),
                parent: parentID || null,
                parentName: parentName || null,
                level: level,
                order: i
              });

              // recurse into children (action group’s subtasks)
              try {
                const children = t.tasks ? t.tasks() : [];
                if (children && Array.from(children).length > 0) {
                  walk(children, id, String(t.name ? t.name() : ""), level + 1);
                }
              } catch(e){}
            }
          }

          // start from the project's top-level tasks in defined order
          walk(proj.tasks ? proj.tasks() : [], null, null, 0);
          JSON.stringify(out);
        }
        """#
        .replacingOccurrences(of: "%@", with: projectID.replacingOccurrences(of: "\"", with: "\\\""))

        return try runJXA(jxa, as: [OFTask].self)
    }
    
    static func buildTaskTree(from flat: [OFTask]) -> [TaskNode] {
        var nodesByID: [String: TaskNode] = [:]
        for t in flat {
            nodesByID[t.id] = TaskNode(id: t.id, task: t)
        }

        // Attach children
        for t in flat {
            if let pid = t.parent, let parent = nodesByID[pid], let child = nodesByID[t.id] {
                parent.children.append(child)   // reference mutation propagates
            }
        }

        // Roots = those without a parent
        var roots = flat.compactMap { $0.parent == nil ? nodesByID[$0.id] : nil }

        // Sort siblings (and their descendants)
        func sortRec(_ arr: inout [TaskNode]) {
            arr.sort {
                let a = $0.task.order ?? Int.max
                let b = $1.task.order ?? Int.max
                if a != b { return a < b }
                return $0.task.name.localizedCaseInsensitiveCompare($1.task.name) == .orderedAscending
            }
            for i in 0..<arr.count { sortRec(&arr[i].children) }
        }
        sortRec(&roots)
        return roots
    }

    static func printTaskTree(_ nodes: [TaskNode], indent: String = "") {
        for node in nodes {
            let t = node.task
            let check = t.completed ? "✓" : "•"
            print("\(indent)\(check) \(t.name)")
            // Recurse into children (any depth)
            if !node.children.isEmpty {
                printTaskTree(node.children, indent: indent + "    ")
            }
        }
    }
    
    // helper func
    private static func runJXA<T: Decodable>(_ jxa: String, as type: T.Type) throws -> T {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/osascript")
        process.arguments = ["-l", "JavaScript", "-e", jxa]

        let outPipe = Pipe()
        let errPipe = Pipe()
        process.standardOutput = outPipe
        process.standardError = errPipe

        try process.run()
        process.waitUntilExit()

        if process.terminationStatus != 0 {
            let err = String(data: errPipe.fileHandleForReading.readDataToEndOfFile(), encoding: .utf8) ?? "Unknown error"
            throw NSError(
                domain: "OmniFocusService",
                code: Int(process.terminationStatus),
                userInfo: [NSLocalizedDescriptionKey: "osascript failed: \(err)"]
            )
        }

        let data = outPipe.fileHandleForReading.readDataToEndOfFile()
        return try JSONDecoder().decode(T.self, from: data)
    }
    
    
    
}
