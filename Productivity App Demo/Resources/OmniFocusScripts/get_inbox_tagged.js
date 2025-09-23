// get_inbox_tagged.js
// Usage examples:
//   osascript -l JavaScript get_inbox_tagged.js
//   osascript -l JavaScript get_inbox_tagged.js Errands "Home stuff"

function run(argv) {
  const of = Application('OmniFocus');
  const doc = of.defaultDocument;

  // If you pass tag names as args, we filter by them; otherwise "any tag".
  const wantNames = (argv || []).map(String);
  const wantByName = new Set(wantNames);

  const tasks = doc.inboxTasks();
  const filtered = tasks.filter(t => {
    const tags = t.tags();
    if (tags.length === 0) return false;
    if (wantByName.size === 0) return true; // "any tag"
    // specific tag names:
    const names = tags.map(x => x.name());
    return names.some(n => wantByName.has(n));
  });

  const rows = filtered.map(t => ({
    id: String(t.id()),
    name: t.name(),
    tagNames: t.tags().map(x => x.name()),
    due: t.dueDate() ? t.dueDate().toString() : null,
    flagged: !!t.flagged()
  }));

  // Print PURE JSON to stdout (no logs, no headers).
  $.NSFileHandle.fileHandleWithStandardOutput
    .writeData($(JSON.stringify(rows)).dataUsingEncoding($.NSUTF8StringEncoding));
}
