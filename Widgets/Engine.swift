import Foundation
import JavaScriptCore

/// Runs engine.js, the part of the app's own page that works out what a widget looks like, on what the app last shared.
final class Engine: @unchecked Sendable {
    static let shared = Engine()

    // The system can ask for several widgets at once, and the script holds one state at a time.
    private let lock = NSLock()
    private var script: JSContext?

    func draw(_ id: String, day: String, picks: String) -> Picture? {
        let found: [String: Any]? = run("widget", [id, day, picks]).flatMap(object)
        return found.flatMap(Drawing.picture)
    }

    /// Whether a task is done on a day, with the ticks still waiting for the app counted in.
    func isDone(_ task: String, day: String) -> Bool? {
        run("isDone", [task, day]).map { $0.toBool() }
    }

    /// What the app can offer for "value", "task", "theme" or "icon", after the choice that leaves it to the app.
    func choices(_ kind: String) -> [(id: String, name: String)] {
        var list = [(id: unset, name: "Set in the app")]
        if kind == "theme" { list.append((id: "app", name: "App theme")) }
        if kind == "task" { list.append((id: "no", name: "Nothing")) }
        let all = run("choices", []).flatMap(object)
        for pair in all?[kind] as? [[String]] ?? [] where pair.count == 2 {
            list.append((id: pair[0], name: pair[1]))
        }
        return list
    }

    private func object(_ value: JSValue) -> [String: Any]? {
        guard value.isString, let text = value.toString() else { return nil }
        return try? JSONSerialization.jsonObject(with: Data(text.utf8)) as? [String: Any]
    }

    private func run(_ name: String, _ arguments: [Any]) -> JSValue? {
        lock.lock()
        defer { lock.unlock() }
        guard let script = script ?? start() else { return nil }
        self.script = script
        script.exception = nil
        script.objectForKeyedSubscript("load")?.call(withArguments: [WidgetBox.state() ?? "{}", WidgetBox.waiting()])
        let value = script.objectForKeyedSubscript(name)?.call(withArguments: arguments)
        return script.exception == nil ? value : nil
    }

    private func start() -> JSContext? {
        guard let file = Bundle.main.url(forResource: "engine", withExtension: "js"),
              let code = try? String(contentsOf: file, encoding: .utf8),
              let script = JSContext() else { return nil }
        script.evaluateScript(code)
        return script.exception == nil ? script : nil
    }
}
