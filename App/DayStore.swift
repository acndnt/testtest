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

    // MARK: Progress photos, one file for each day

    private func photo(_ day: String) throws -> URL {
        guard day.range(of: #"^\d{4}-\d{2}-\d{2}(_\d{1,3})?$"#, options: .regularExpression) != nil else {
            throw CocoaError(.fileWriteInvalidFileName)
        }
        let folder = try file().deletingLastPathComponent().appendingPathComponent("photos", isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        return folder.appendingPathComponent(day + ".jpg")
    }

    func savePhoto(day: String, data: Data) throws {
        try data.write(to: photo(day), options: .atomic)
    }

    func loadPhoto(day: String) throws -> Data? {
        let url = try photo(day)
        return FileManager.default.fileExists(atPath: url.path) ? try Data(contentsOf: url) : nil
    }

    func deletePhoto(day: String) throws {
        let url = try photo(day)
        if FileManager.default.fileExists(atPath: url.path) { try FileManager.default.removeItem(at: url) }
    }
}
