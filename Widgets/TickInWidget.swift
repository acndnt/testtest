import AppIntents
import WidgetKit

/// Ticks a task right inside the widget, without starting the app. The tick is kept until the app is next opened, and the widgets
/// count it in until then. One that couldn't be kept throws, and iOS puts the widget back as it was.
struct TickInWidget: AppIntent {
    static let title: LocalizedStringResource = "Tick a task"
    static let isDiscoverable: Bool = false

    @Parameter(title: "Day") var day: String
    @Parameter(title: "Task") var task: String

    init() {}

    init(day: String, task: String) {
        self.day = day
        self.task = task
    }

    func perform() async throws -> some IntentResult {
        try WidgetBox.flip(task, day: day)
        // iOS redraws the widget that was tapped by itself. This is for the others.
        WidgetCenter.shared.reloadAllTimelines()
        return .result()
    }
}
