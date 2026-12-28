import Foundation
import os

/// What the widgets last did, for one line in Settings under Widgets. iOS says nothing when it closes a widget or drops a tap.
enum LastTime {
    private static var now: Double { Date().timeIntervalSince1970 * 1000 }

    /// Left before drawing starts. If it's still there later, the widgets were closed halfway.
    static func drawing(_ widget: String) {
        WidgetBox.note("draw", ["at": now, "widget": widget, "state": "started"])
    }

    static func drew(_ widget: String, all: Bool) {
        WidgetBox.note("draw", ["at": now, "widget": widget, "state": all ? "done" : "failed",
                                "free": Double(os_proc_available_memory() / 1_048_576)])
    }

    static func tapped(_ problem: String) {
        WidgetBox.note("tap", ["at": now, "error": problem])
    }

    static var read: [String: Any] {
        ["draw": WidgetBox.note("draw") ?? [:], "tap": WidgetBox.note("tap") ?? [:]]
    }
}
