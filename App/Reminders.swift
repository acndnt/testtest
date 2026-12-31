import Foundation
import UserNotifications
import WidgetKit

/// Rings when a tile on the timeline is due, before midnight when something is still open, and for whatever else is turned on. The page sends everything that's coming each time, and it replaces what was set before.
@MainActor
final class Reminders: NSObject, UNUserNotificationCenterDelegate {
    static let shared = Reminders()

    /// The tile whose alert was tapped, until the page has opened it.
    private var tapped: String?
    private let center = UNUserNotificationCenter.current()
    private static let planned = "due."
    private static let snoozed = "later."

    /// Has to run while the app is starting, or iOS drops a tap that opened the app.
    func start() {
        center.delegate = self
        let done = UNNotificationAction(identifier: "done", title: "Done")
        let later = UNNotificationAction(identifier: "later", title: "In 30 minutes")
        center.setNotificationCategories([
            UNNotificationCategory(identifier: "check", actions: [done, later], intentIdentifiers: []),
            UNNotificationCategory(identifier: "log", actions: [later], intentIdentifiers: []),
        ])
    }

    func allowed() async throws -> Bool {
        try await center.requestAuthorization(options: [.alert, .sound])
    }

    func takeTapped() -> String? {
        defer { tapped = nil }
        return tapped
    }

    private var latest = 0

    func replace(with list: [[String: Any]], sound: Bool) async throws {
        // Two lists can arrive close together. Only the newer one is finished.
        latest += 1
        let mine = latest
        let old = await center.pendingNotificationRequests().map(\.identifier).filter { $0.hasPrefix(Self.planned) }
        guard mine == latest else { return }
        center.removePendingNotificationRequests(withIdentifiers: old)
        for item in list {
            guard let id = item["id"] as? String, let day = item["day"] as? String, let title = item["title"] as? String,
                  let at = item["at"] as? Double else { continue }
            let wait = at / 1000 - Date().timeIntervalSince1970
            guard wait > 1 else { continue }
            let content = UNMutableNotificationContent()
            content.title = title
            content.body = item["body"] as? String ?? ""
            content.sound = sound ? .default : nil
            content.categoryIdentifier = item["check"] as? Bool == true ? "check" : "log"
            content.userInfo = ["id": id, "day": day]
            // A task can have more than one on the same day.
            let turn = (item["n"] as? Int).map { ".\($0)" } ?? ""
            try await add(content, after: wait, name: Self.planned + day + "." + id + turn)
            guard mine == latest else { return }
        }
    }

    private func add(_ content: UNNotificationContent, after wait: TimeInterval, name: String) async throws {
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: wait, repeats: false)
        try await center.add(UNNotificationRequest(identifier: name, content: content, trigger: trigger))
    }

    /// Alerts show while the app is open too.
    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter, willPresent notification: UNNotification
    ) async -> UNNotificationPresentationOptions {
        [.banner, .sound]
    }

    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse
    ) async {
        let content = response.notification.request.content
        guard let id = content.userInfo["id"] as? String, let day = content.userInfo["day"] as? String else { return }
        await answer(response.actionIdentifier, id: id, day: day, content: content)
    }

    private func answer(_ action: String, id: String, day: String, content: UNNotificationContent) async {
        switch action {
        case "done":
            // Kept the same way as a tick on a widget. The app takes it in the next time it opens.
            guard !WidgetBox.isDone(id, day: day) else { return }
            try? WidgetBox.add(WidgetBox.Tick(day: day, id: id, on: true))
            WidgetCenter.shared.reloadAllTimelines()
            NotificationCenter.default.post(name: .squaresTapped, object: nil)
        case "later":
            try? await add(content, after: 30 * 60, name: Self.snoozed + day + "." + id)
        case UNNotificationDefaultActionIdentifier:
            tapped = id
            NotificationCenter.default.post(name: .squaresDue, object: nil)
        default:
            break
        }
    }
}
