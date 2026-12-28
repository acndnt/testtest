import Foundation

/// What 75Tracker and its widgets share. The app keeps its settings and days here, and a widget leaves ticks here.
/// With an App Group on the certificate that signed the app, it's a folder, and the group's name is looked up rather than fixed.
/// Many certificates have no App Group. The same things then go in the keychain, which every certificate allows.
enum WidgetBox {
    struct Tick: Codable {
        var day: String
        var id: String
        var on: Bool
    }

    private static let stateItems = "75Tracker.state"
    private static let tickItems = "75Tracker.ticks"
    private static let noteItems = "75Tracker.notes"

    /// Whether the app and its widgets have any way to share.
    static var works: Bool { folder != nil || Keychain.works }

    static let folder: URL? = {
        let files = FileManager.default
        for group in groups() {
            guard let root = files.containerURL(forSecurityApplicationGroupIdentifier: group) else { continue }
            let box = root.appendingPathComponent("75Tracker", isDirectory: true)
            do {
                try files.createDirectory(at: box.appendingPathComponent("ticks"), withIntermediateDirectories: true)
                return box
            } catch {
                continue
            }
        }
        return nil
    }()

    /// Every group the signature might allow, in an order the app and its widgets agree on.
    private static func groups() -> [String] {
        // A widget lives in 75Tracker.app/PlugIns/Widgets.appex, and both read the app's own profile.
        var app = Bundle.main.bundleURL
        if app.pathExtension == "appex" {
            app = app.deletingLastPathComponent().deletingLastPathComponent()
        }
        var names = ["group.com.challengesquares.daily"]
        if let extra = Bundle(url: app)?.object(forInfoDictionaryKey: "ALTAppGroups") as? [String] {
            names += extra.sorted()
        }
        names += profileGroups(app.appendingPathComponent("embedded.mobileprovision"))
        names += profileGroups(Bundle.main.bundleURL.appendingPathComponent("embedded.mobileprovision"))
        return names
    }

    /// A provisioning profile is a signed file with a property list inside.
    private static func profileGroups(_ url: URL) -> [String] {
        guard let data = try? Data(contentsOf: url),
              let start = data.range(of: Data("<?xml".utf8)),
              let end = data.range(of: Data("</plist>".utf8), in: start.lowerBound..<data.endIndex),
              let list = try? PropertyListSerialization.propertyList(
                from: data.subdata(in: start.lowerBound..<end.upperBound), format: nil) as? [String: Any],
              let rights = list["Entitlements"] as? [String: Any],
              let names = rights["com.apple.security.application-groups"] as? [String]
        else { return [] }
        return names.filter { !$0.contains("*") }.sorted()
    }

    // MARK: What the app shares

    /// The settings and this run's days, exactly as the app's page wrote them.
    static func state() -> String? {
        guard let url = folder?.appendingPathComponent("state.json") else {
            return Keychain.read(stateItems, "state").map { String(decoding: $0, as: UTF8.self) }
        }
        return try? String(contentsOf: url, encoding: .utf8)
    }

    static func save(state: String) throws {
        guard let url = folder?.appendingPathComponent("state.json") else {
            return try Keychain.write(Data(state.utf8), stateItems, "state")
        }
        try Data(state.utf8).write(to: url, options: .atomic)
    }

    // MARK: Ticks

    /// Ticks the app hasn't taken in yet, oldest first, with the name each one is kept under.
    static func ticks() -> [(name: String, tick: Tick)] {
        let dir = folder?.appendingPathComponent("ticks")
        let names = dir.map { (try? FileManager.default.contentsOfDirectory(atPath: $0.path)) ?? [] } ?? Keychain.names(tickItems)
        return names.filter { $0.hasSuffix(".json") }.sorted().compactMap { name in
            let saved = dir.map { try? Data(contentsOf: $0.appendingPathComponent(name)) } ?? Keychain.read(tickItems, name)
            guard let data = saved,
                  let tick = try? JSONDecoder().decode(Tick.self, from: data) else { return nil }
            return (name, tick)
        }
    }

    private static let naming = NSLock()
    nonisolated(unsafe) private static var lastTime = 0

    static func add(_ tick: Tick) throws {
        // Names sort by time, so two ticks never share one.
        naming.lock()
        lastTime = max(Int(Date().timeIntervalSince1970 * 1000), lastTime + 1)
        let time = String(format: "%015ld", lastTime)
        naming.unlock()
        let name = time + "-" + UUID().uuidString + ".json"
        let data = try JSONEncoder().encode(tick)
        guard let dir = folder?.appendingPathComponent("ticks") else {
            return try Keychain.write(data, tickItems, name)
        }
        try data.write(to: dir.appendingPathComponent(name), options: .atomic)
    }

    private static let flipping = NSLock()

    /// Turns a task on or off for a day. It reads the shared file directly, without the widgets' script, so a tap never waits for a
    /// widget that is being drawn. Two quick taps are taken one after the other.
    static func flip(_ task: String, day: String) throws {
        flipping.lock()
        defer { flipping.unlock() }
        try add(Tick(day: day, id: task, on: !isDone(task, day: day)))
    }

    /// Whether a task is done on a day, with the ticks still waiting for the app counted in.
    static func isDone(_ task: String, day: String) -> Bool {
        if let last = ticks().last(where: { $0.tick.day == day && $0.tick.id == task }) { return last.tick.on }
        guard let text = state(),
              let all = try? JSONSerialization.jsonObject(with: Data(text.utf8)) as? [String: Any],
              let days = all["D"] as? [String: Any],
              let value = (days[day] as? [String: Any])?[task] as? String else { return false }
        return value == "done" || value == "rest"
    }

    /// The same ticks as text for the widgets' script.
    static func waiting() -> String {
        (try? JSONEncoder().encode(ticks().map(\.tick))).map { String(decoding: $0, as: UTF8.self) } ?? "[]"
    }

    static func remove(ticks names: [String]) {
        let dir = folder?.appendingPathComponent("ticks")
        for name in names where name.range(of: #"^[A-Za-z0-9-]+\.json$"#, options: .regularExpression) != nil {
            if let dir {
                try? FileManager.default.removeItem(at: dir.appendingPathComponent(name))
            } else {
                Keychain.remove(tickItems, name)
            }
        }
    }

    // MARK: Notes

    /// A few words about the last time something happened. Losing one doesn't matter, so nothing is thrown.
    static func note(_ name: String, _ what: [String: Any]) {
        guard let data = try? JSONSerialization.data(withJSONObject: what) else { return }
        if let folder {
            try? data.write(to: folder.appendingPathComponent(name + "-note.json"), options: .atomic)
        } else {
            try? Keychain.write(data, noteItems, name)
        }
    }

    static func note(_ name: String) -> [String: Any]? {
        let saved = folder.map { try? Data(contentsOf: $0.appendingPathComponent(name + "-note.json")) } ?? Keychain.read(noteItems, name)
        return saved.flatMap { try? JSONSerialization.jsonObject(with: $0) as? [String: Any] }
    }

    static func key(_ date: Date) -> String {
        let parts = Calendar(identifier: .gregorian).dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", parts.year ?? 0, parts.month ?? 0, parts.day ?? 0)
    }
}
