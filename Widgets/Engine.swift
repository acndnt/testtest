import Foundation
import JavaScriptCore

/// Runs engine.js, the part of the app's own page that works out what a widget looks like, on what the app last shared.
final class Engine: @unchecked Sendable {
    static let shared = Engine()

    // The system can ask for several widgets at once, and the script holds one state at a time.
    private let lock = NSLock()
    private var script: JSContext?

    /// One widget at a time, and what each one needed is let go before the next. A widget extension that takes too much memory is
    /// closed by the system, and its widgets then stay as they were.
    /// `minute` is the minute of the day it stands for.
    func draw(_ id: String, day: String, minute: Int) -> Picture? {
        lock.lock()
        defer { lock.unlock() }
        return autoreleasepool {
            let found: [String: Any]? = run("widget", [id, day, "{}", minute]).flatMap(object)
            if let script { JSGarbageCollect(script.jsGlobalContextRef) }
            return found.flatMap(Drawing.picture)
        }
    }

    /// The minutes of a day, after the given one, at which the summary names another task.
    func turns(day: String, after minute: Int) -> [Int] {
        lock.lock()
        defer { lock.unlock() }
        return autoreleasepool {
            guard let value = run("sayTurns", [day, minute]), value.isString, let text = value.toString() else { return [] }
            return (try? JSONDecoder().decode([Int].self, from: Data(text.utf8))) ?? []
        }
    }

    private func object(_ value: JSValue) -> [String: Any]? {
        guard value.isString, let text = value.toString() else { return nil }
        return try? JSONSerialization.jsonObject(with: Data(text.utf8)) as? [String: Any]
    }

    /// Only while the lock is held.
    private func run(_ name: String, _ arguments: [Any]) -> JSValue? {
        guard let script = script ?? start() else { return nil }
        self.script = script
        script.exception = nil
        script.objectForKeyedSubscript("load")?.call(withArguments: [WidgetBox.state() ?? "{}", WidgetBox.waiting()])
        let value = script.objectForKeyedSubscript(name)?.call(withArguments: arguments)
        if script.exception == nil { return value }
        // A script that failed once starts fresh the next time.
        self.script = nil
        return nil
    }

    private func start() -> JSContext? {
        guard let file = Bundle.main.url(forResource: "engine", withExtension: "js"),
              let code = try? String(contentsOf: file, encoding: .utf8),
              let script = JSContext() else { return nil }
        script.evaluateScript(code)
        return script.exception == nil ? script : nil
    }
}
