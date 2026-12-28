import Foundation
import JavaScriptCore

/// Runs engine.js, the part of the app's own page that works out what a widget looks like, on what the app last shared.
///
/// iOS gives all the widgets of an app 30 MB together, and closes them without a word when they need more. They then stay as they
/// were, or empty, and taps are lost. So the script only lives while it's needed, and it's gone before any picture is drawn.
final class Engine: @unchecked Sendable {
    static let shared = Engine()

    // The system can ask for several widgets at once. They take turns, so only one needs memory at a time.
    private let lock = NSLock()
    private var offered: (state: Int, all: [String: Any])?

    /// One widget on each of these days.
    func draw(_ id: String, days: [String], picks: String) -> [Picture?] {
        lock.lock()
        defer { lock.unlock() }
        LastTime.drawing(id)
        let shapes = run { call in days.map { call("widget", [id, $0, picks]) } }
        let pictures = days.indices.map { i in
            autoreleasepool { shapes?[i].flatMap(object).flatMap(Drawing.picture) }
        }
        LastTime.drew(id, all: pictures.allSatisfy { $0 != nil })
        return pictures
    }

    /// What the app can offer for "value", "task", "theme" or "icon", after the choice that leaves it to the app.
    func choices(_ kind: String) -> [(id: String, name: String)] {
        var list = [(id: unset, name: "Set in the app")]
        if kind == "theme" { list.append((id: "app", name: "App theme")) }
        if kind == "task" { list.append((id: "no", name: "Nothing")) }
        for pair in offer()[kind] as? [[String]] ?? [] where pair.count == 2 {
            list.append((id: pair[0], name: pair[1]))
        }
        return list
    }

    /// An edit sheet asks for the same choices many times, so they're kept until the app shares something new.
    private func offer() -> [String: Any] {
        lock.lock()
        defer { lock.unlock() }
        let state = (WidgetBox.state() ?? "").hashValue
        if let offered, offered.state == state { return offered.all }
        guard let all = run({ call in call("choices", []) }).flatMap({ $0 }).flatMap(object) else { return [:] }
        offered = (state, all)
        return all
    }

    private func object(_ text: String) -> [String: Any]? {
        try? JSONSerialization.jsonObject(with: Data(text.utf8)) as? [String: Any]
    }

    /// Starts the script, gives it what the app shared, and lets it go again. Only text comes out. Call it with the lock held.
    private func run<T>(_ work: ((String, [Any]) -> String?) -> T) -> T? {
        autoreleasepool {
            guard let file = Bundle.main.url(forResource: "engine", withExtension: "js"),
                  let code = try? String(contentsOf: file, encoding: .utf8),
                  let script = JSContext() else { return nil }
            // Only the lettering a widget uses is read, one font at a time.
            let glyphs: @convention(block) (String) -> String? = { name in
                Bundle.main.url(forResource: name, withExtension: "json", subdirectory: "Glyphs")
                    .flatMap { try? String(contentsOf: $0, encoding: .utf8) }
            }
            script.setObject(glyphs, forKeyedSubscript: "glyphs" as NSString)
            script.evaluateScript(code)
            guard script.exception == nil else { return nil }
            script.objectForKeyedSubscript("load")?.call(withArguments: [WidgetBox.state() ?? "{}", WidgetBox.waiting()])
            guard script.exception == nil else { return nil }
            return work { name, arguments in
                script.exception = nil
                guard let value = script.objectForKeyedSubscript(name)?.call(withArguments: arguments),
                      script.exception == nil, value.isString else { return nil }
                return value.toString()
            }
        }
    }
}
