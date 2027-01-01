import Foundation
import Intents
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
    private static let sample = "test"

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

    func replace(with list: [[String: Any]], pictures: [String: String] = [:], sound: Bool) async throws {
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
            let logo = (item["pic"] as? String).flatMap { pictures[$0] }.flatMap { Data(base64Encoded: $0) }
            try await add(content, logo: logo, after: wait, name: Self.planned + day + "." + id + turn)
            guard mine == latest else { return }
        }
    }

    /// One that rings in five seconds, to see what they look like. It stands for no task, so ticking it off changes nothing.
    /// Answers whether the day's icon can be its logo.
    func test(title: String, text: String, check: Bool, picture: String?, sound: Bool) async throws -> Bool {
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = text
        content.sound = sound ? .default : nil
        content.categoryIdentifier = check ? "check" : "log"
        content.userInfo = ["id": Self.sample, "day": ""]
        return try await add(content, logo: picture.flatMap { Data(base64Encoded: $0) }, after: 5, name: Self.sample)
    }

    /// iOS always draws the app's icon as the logo, except on a message, which has its sender's picture there. So each one is sent as a message from the
    /// app, with the day's icon as the sender. That needs a permission in the certificate's profile. Without it the logo is the app's icon.
    private static let canSetLogo: Bool = {
        guard let file = Bundle.main.url(forResource: "embedded", withExtension: "mobileprovision"),
              let profile = try? Data(contentsOf: file) else { return true }
        return profile.range(of: Data("com.apple.developer.usernotifications.communication".utf8)) != nil
    }()

    private static var told: Set<Data> = []

    private static func message(_ content: UNNotificationContent, logo: Data) -> UNNotificationContent? {
        // The sender's name stands where the title would.
        let sender = INPerson(
            personHandle: INPersonHandle(value: "lock.in", type: .unknown), nameComponents: nil, displayName: content.title,
            image: INImage(imageData: logo), contactIdentifier: nil, customIdentifier: nil)
        let intent = INSendMessageIntent(
            recipients: nil, outgoingMessageType: .outgoingMessageText, content: content.body, speakableGroupName: nil,
            conversationIdentifier: "lock.in", serviceName: nil, sender: sender, attachments: nil)
        // iOS wants to hear of the message as well. One for each icon is enough, and each takes the last one's place.
        if told.insert(logo).inserted {
            let interaction = INInteraction(intent: intent, response: nil)
            interaction.direction = .incoming
            interaction.identifier = "lock.in"
            interaction.donate(completion: nil)
        }
        return try? content.updating(from: intent)
    }

    @discardableResult
    private func add(_ content: UNNotificationContent, logo: Data? = nil, after wait: TimeInterval, name: String) async throws -> Bool {
        func send(_ content: UNNotificationContent) async throws {
            let trigger = UNTimeIntervalNotificationTrigger(timeInterval: wait, repeats: false)
            try await center.add(UNNotificationRequest(identifier: name, content: content, trigger: trigger))
        }
        if Self.canSetLogo, let logo, let message = Self.message(content, logo: logo), (try? await send(message)) != nil { return true }
        try await send(content)
        return false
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
            guard id != Self.sample, !WidgetBox.isDone(id, day: day) else { return }
            try? WidgetBox.add(WidgetBox.Tick(day: day, id: id, on: true))
            WidgetCenter.shared.reloadAllTimelines()
            NotificationCenter.default.post(name: .squaresTapped, object: nil)
        case "later":
            _ = try? await add(content, after: 30 * 60, name: Self.snoozed + day + "." + id)
        case UNNotificationDefaultActionIdentifier:
            tapped = id
            NotificationCenter.default.post(name: .squaresDue, object: nil)
        default:
            break
        }
    }
}
