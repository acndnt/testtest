import Foundation

/// When a task was last tapped on a widget, and what went wrong if it couldn't be kept. Settings shows it under Widgets.
/// It's kept apart from the ticks, in the app's own defaults, so it still works when the ticks can't be saved.
enum LastTap {
    private static let time = "lastTap.time"
    private static let error = "lastTap.error"

    static func note(_ problem: String) {
        UserDefaults.standard.set(Date().timeIntervalSince1970 * 1000, forKey: time)
        UserDefaults.standard.set(problem, forKey: error)
    }

    /// Milliseconds, as the page counts time. Zero when no tap has arrived.
    static var read: [String: Any] {
        ["at": UserDefaults.standard.double(forKey: time), "error": UserDefaults.standard.string(forKey: error) ?? ""]
    }
}
