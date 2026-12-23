// Calls a Service by menu title, as the context menu does, then confirms in
// Aura's log that the whole text arrived. NSPerformService alone is not enough:
// it can return true even when Aura found no text on the pasteboard.
// Usage: swift scripts/check-service.swift "Summarize in Vietnamese" "some text"
import AppKit

let args = CommandLine.arguments
guard args.count == 3 else { print("usage: check-service.swift <menu title> <text>"); exit(2) }
let actions = ["Translate to Vietnamese": "translate", "Summarize in Vietnamese": "summarize"]
guard let action = actions[args[1]] else { print("unknown menu title"); exit(2) }

func auraLog(since start: Date) throws -> String {
    let format = DateFormatter()
    format.locale = Locale(identifier: "en_US_POSIX")
    format.dateFormat = "yyyy-MM-dd HH:mm:ss"
    let process = Process()
    let pipe = Pipe()
    process.executableURL = URL(fileURLWithPath: "/usr/bin/log")
    process.arguments = ["show", "--style", "compact", "--start", format.string(from: start),
                         "--predicate", "subsystem == \"local.aura.Aura\""]
    process.standardOutput = pipe
    try process.run()
    let data = pipe.fileHandleForReading.readDataToEndOfFile()
    process.waitUntilExit()
    return String(decoding: data, as: UTF8.self)
}

_ = NSApplication.shared
let pboard = NSPasteboard.withUniqueName()
pboard.clearContents()
pboard.setString(args[2], forType: .string)
let start = Date()
let dispatched = NSPerformService(args[1], pboard)
Thread.sleep(forTimeInterval: 1.5)
let log = try auraLog(since: start)
pboard.releaseGlobally()

let ok = dispatched && log.contains("\(action): received \(args[2].count) characters")
print(ok ? "PASS" : "FAIL", args[1], "(dispatched: \(dispatched))")
if !ok { print(log) }
exit(ok ? 0 : 1)
