import AppIntents
import Foundation
import WidgetKit

/// Ticks a task right inside the widget, without starting the app. The tick is kept until the app is next opened, and the widgets
/// count it in until then. One that couldn't be kept throws, and iOS puts the widget back as it was.
struct TickInWidget: AppIntent {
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

    /// iOS redraws the tapped widget by itself as soon as this returns.
    func perform() async throws -> some IntentResult {
        try WidgetBox.flip(task, day: day)
        Tapped.note(widget)
        return .result()
    }
}

/// The widget that was tapped last, until it has been redrawn.
enum Tapped {
    private static let lock = NSLock()
    nonisolated(unsafe) private static var widget: String?

    static func note(_ id: String) {
        lock.withLock { widget = id }
    }

    /// True once for the widget that was tapped.
    static func take(_ id: String) -> Bool {
        lock.withLock {
            guard widget == id else { return false }
            widget = nil
            return true
        }
    }

    static func reloadOthers(_ id: String) {
        for other in ["say", "two", "m1", "d6", "g0", "a2x", "a2", "c8", "c7", "r2"] where other != id {
            WidgetCenter.shared.reloadTimelines(ofKind: "mirror." + other)
        }
    }
}
