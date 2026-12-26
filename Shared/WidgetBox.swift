import Foundation

/// The folder 75Tracker and its widgets share. The app keeps its settings and days in it, and a widget leaves ticks in it.
/// Sharing needs an App Group from whichever certificate signed the app, so the group's name is looked up rather than fixed.
enum WidgetBox {
    struct Tick: Codable {
        var day: String
        var id: String
        var on: Bool
    }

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
        guard let url = folder?.appendingPathComponent("state.json") else { return nil }
        return try? String(contentsOf: url, encoding: .utf8)
    }

    static func save(state: String) throws {
        guard let url = folder?.appendingPathComponent("state.json") else { return }
        try Data(state.utf8).write(to: url, options: .atomic)
    }

    // MARK: Ticks

    /// Ticks the app hasn't taken in yet, oldest first, with the name of the file each one is in.
    static func ticks() -> [(name: String, tick: Tick)] {
        guard let dir = folder?.appendingPathComponent("ticks"),
              let names = try? FileManager.default.contentsOfDirectory(atPath: dir.path) else { return [] }
        return names.filter { $0.hasSuffix(".json") }.sorted().compactMap { name in
            guard let data = try? Data(contentsOf: dir.appendingPathComponent(name)),
                  let tick = try? JSONDecoder().decode(Tick.self, from: data) else { return nil }
            return (name, tick)
        }
    }

    static func add(_ tick: Tick) throws {
        guard let dir = folder?.appendingPathComponent("ticks") else { return }
        let time = String(format: "%015.0f", Date().timeIntervalSince1970 * 1000)
        let file = dir.appendingPathComponent(time + "-" + UUID().uuidString + ".json")
        try JSONEncoder().encode(tick).write(to: file, options: .atomic)
    }

    /// The same ticks as text for the widgets' script.
    static func waiting() -> String {
        (try? JSONEncoder().encode(ticks().map(\.tick))).map { String(decoding: $0, as: UTF8.self) } ?? "[]"
    }

    static func remove(ticks names: [String]) {
        guard let dir = folder?.appendingPathComponent("ticks") else { return }
        for name in names where name.range(of: #"^[A-Za-z0-9-]+\.json$"#, options: .regularExpression) != nil {
            try? FileManager.default.removeItem(at: dir.appendingPathComponent(name))
        }
    }

    static func key(_ date: Date) -> String {
        let parts = Calendar(identifier: .gregorian).dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", parts.year ?? 0, parts.month ?? 0, parts.day ?? 0)
    }
}
