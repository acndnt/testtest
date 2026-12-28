import Foundation

/// A tap on a task in a widget, as the link that brings it to the app: seventyfivetracker://tick?day=2026-12-28&task=skin&on=1
/// It says what the task should become, so the same tap arriving twice changes nothing.
struct Tap {
    let day: String
    let task: String
    let on: Bool

    init(day: String, task: String, on: Bool) {
        self.day = day
        self.task = task
        self.on = on
    }

    var url: URL {
        var link = URLComponents()
        link.scheme = "seventyfivetracker"
        link.host = "tick"
        link.queryItems = [.init(name: "day", value: day), .init(name: "task", value: task), .init(name: "on", value: on ? "1" : "0")]
        return link.url ?? URL(string: "seventyfivetracker://open")!
    }

    init?(_ url: URL) {
        guard url.scheme == "seventyfivetracker", url.host == "tick",
              let items = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems else { return nil }
        func value(_ name: String) -> String { items.first { $0.name == name }?.value ?? "" }
        guard value("day").range(of: #"^\d{4}-\d{2}-\d{2}$"#, options: .regularExpression) != nil, !value("task").isEmpty else { return nil }
        self.init(day: value("day"), task: value("task"), on: value("on") == "1")
    }
}
