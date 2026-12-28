import AppIntents
import WidgetKit

/// Every widget's id, the ones with tasks first.
let mirrors = ["a2", "a2x", "two", "m1", "d6", "g0", "c8", "c7", "r2"]

/// Leaves a tick for the app's page, which stays the one place where days are kept. The widgets count it in until the app opens.
///
/// This file has to be in both targets. The widgets need it for their buttons, and the app is where it runs: iOS starts the app in
/// the background for a LiveActivityIntent, without opening it. No Live Activity is involved. A plain AppIntent would run in the
/// widget extension, which has little memory and draws every widget, so a tap there could be dropped without a word.
struct TickTask: LiveActivityIntent {
    static let title: LocalizedStringResource = "Tick a task"
    static let isDiscoverable: Bool = false

    @Parameter(title: "Day") var day: String
    @Parameter(title: "Task") var task: String
    @Parameter(title: "Widget") var widget: String

    init() {}

    init(day: String, task: String, widget: String) {
        self.day = day
        self.task = task
        self.widget = widget
    }

    /// A tick that couldn't be kept isn't thrown. The widgets redraw without it, and Settings says why.
    func perform() async throws -> some IntentResult {
        do {
            try WidgetBox.flip(task, day: day)
            LastTap.note("")
        } catch {
            LastTap.note((error as? Keychain.Failure).map { "code \($0.status)" } ?? error.localizedDescription)
        }
        // The one that was tapped comes first, so its count doesn't wait for the others to be drawn.
        WidgetCenter.shared.reloadTimelines(ofKind: widget)
        for other in mirrors where other != widget { WidgetCenter.shared.reloadTimelines(ofKind: other) }
        return .result()
    }
}
