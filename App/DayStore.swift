import Foundation

/// Keeps settings and days in one JSON file on the phone. It's part of the normal iPhone backup.
final class DayStore {
    private var items: [String: String]?

    private func file() throws -> URL {
        try FileManager.default.url(
            for: .applicationSupportDirectory, in: .userDomainMask, appropriateFor: nil, create: true
        ).appendingPathComponent("squares.json")
    }

    private func load() throws -> [String: String] {
        if let items { return items }
        let url = try file()
        guard FileManager.default.fileExists(atPath: url.path) else {
            items = [:]
            return [:]
        }
        // An unreadable file throws, so it is never replaced with an empty one.
        let saved = try JSONDecoder().decode([String: String].self, from: Data(contentsOf: url))
        items = saved
        return saved
    }

    func loadJSON() throws -> String {
        String(decoding: try JSONEncoder().encode(load()), as: UTF8.self)
    }

    func save(id: String, value: String) throws {
        var next = try load()
        next[id] = value
        try JSONEncoder().encode(next).write(to: file(), options: .atomic)
        items = next
    }
}
