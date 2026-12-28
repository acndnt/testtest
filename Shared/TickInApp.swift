import AppIntents
import WidgetKit

/// Ticks a task from a widget without opening the app.
///
/// This file has to be in both targets. The widgets need it for their buttons, and the app is where it runs: iOS starts the app in
/// the background for a LiveActivityIntent. No Live Activity is involved. A plain AppIntent runs inside the widgets, and ticks made
/// there got lost on an iPhone where the app was signed with Feather.
struct TickInApp: LiveActivityIntent {
    static let title: LocalizedStringResource = "Tick a task"
    static let isDiscoverable: Bool = false

    @Parameter(title: "Day") var day: String
    @Parameter(title: "Task") var task: String

    init() {}

    init(day: String, task: String) {
        self.day = day
        self.task = task
    }

    /// The tick is kept until the app is next opened, and the widgets count it in from there. One that couldn't be kept isn't thrown:
    /// the widget redraws without it, and Settings says why.
    func perform() async throws -> some IntentResult {
        do {
            try WidgetBox.flip(task, day: day)
            LastTap.note("")
        } catch {
            LastTap.note((error as? Keychain.Failure).map { "code \($0.status)" } ?? error.localizedDescription)
        }
        // iOS redraws the widget that was tapped by itself. This is for the others.
        WidgetCenter.shared.reloadAllTimelines()
        return .result()
    }
}

/// When a tap last arrived, for Settings. It's in the app's own defaults, so it works even when a tick can't be kept.
enum LastTap {
    static func note(_ problem: String) {
        UserDefaults.standard.set(Date().timeIntervalSince1970 * 1000, forKey: "lastTap.time")
        UserDefaults.standard.set(problem, forKey: "lastTap.problem")
    }

    static var read: [String: Any] {
        ["at": UserDefaults.standard.double(forKey: "lastTap.time"), "error": UserDefaults.standard.string(forKey: "lastTap.problem") ?? ""]
    }
}
