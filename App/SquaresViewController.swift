import Photos
import UIKit
import WebKit
import WidgetKit

/// Hosts the infographic and gives it the iPhone features it needs:
/// Apple Health numbers, the share sheet, and storage on the phone. The page handles the swipe itself.
final class SquaresViewController: UIViewController, WKScriptMessageHandlerWithReply {
    private let store = DayStore()
    private let health = HealthReader()
    private var web: WKWebView!
    private var widgetTime = UIBackgroundTaskIdentifier.invalid

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .black

        let config = WKWebViewConfiguration()
        config.userContentController.addScriptMessageHandler(self, contentWorld: .page, name: "squares")
        web = WKWebView(frame: view.bounds, configuration: config)
        web.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        web.isOpaque = false
        web.backgroundColor = .clear
        web.scrollView.bounces = false
        web.scrollView.contentInsetAdjustmentBehavior = .never
        web.scrollView.keyboardDismissMode = .interactive
        view.addSubview(web)

        if let page = Bundle.main.url(forResource: "index", withExtension: "html", subdirectory: "Web") {
            web.loadFileURL(page, allowingReadAccessTo: page.deletingLastPathComponent())
        }
        NotificationCenter.default.addObserver(
            self, selector: #selector(becameActive), name: .squaresBecameActive, object: nil)
        NotificationCenter.default.addObserver(
            self, selector: #selector(leaving), name: UIApplication.willResignActiveNotification, object: nil)
        NotificationCenter.default.addObserver(
            self, selector: #selector(tapped), name: .squaresTapped, object: nil)
        NotificationCenter.default.addObserver(
            self, selector: #selector(due), name: .squaresDue, object: nil)
    }

    @objc private func tapped() {
        web?.evaluateJavaScript("window.squaresTapped && window.squaresTapped()", completionHandler: nil)
    }

    @objc private func due() {
        web?.evaluateJavaScript("window.squaresDue && window.squaresDue()", completionHandler: nil)
    }

    @objc private func becameActive() {
        web?.evaluateJavaScript("window.squaresResume && window.squaresResume()", completionHandler: nil)
    }

    /// Gives the page a few more seconds to send its widgets the last changes.
    @objc private func leaving() {
        guard widgetTime == .invalid else { return }
        widgetTime = UIApplication.shared.beginBackgroundTask { [weak self] in self?.endWidgetTime() }
        web?.evaluateJavaScript("window.squaresPause && window.squaresPause()", completionHandler: nil)
        DispatchQueue.main.asyncAfter(deadline: .now() + 12) { [weak self] in self?.endWidgetTime() }
    }

    private func endWidgetTime() {
        guard widgetTime != .invalid else { return }
        UIApplication.shared.endBackgroundTask(widgetTime)
        widgetTime = .invalid
    }

    // MARK: Messages from the page

    func userContentController(
        _ controller: WKUserContentController, didReceive message: WKScriptMessage
    ) async -> (Any?, String?) {
        guard let body = message.body as? [String: Any], let op = body["op"] as? String else {
            return (nil, "Unknown request")
        }
        do {
            switch op {
            case "load":
                return (try store.loadJSON(), nil)
            case "save":
                guard let id = body["id"] as? String, let value = body["value"] as? String else { break }
                try store.save(id: id, value: value)
                return (true, nil)
            case "photoSave":
                guard let day = body["day"] as? String, let text = body["data"] as? String,
                      let data = Data(base64Encoded: text) else { break }
                try store.savePhoto(day: day, data: data)
                return (true, nil)
            case "photoLoad":
                guard let day = body["day"] as? String else { break }
                return (try store.loadPhoto(day: day)?.base64EncodedString() ?? "", nil)
            case "photoDelete":
                guard let day = body["day"] as? String else { break }
                try store.deletePhoto(day: day)
                return (true, nil)
            case "health":
                guard let day = body["day"] as? String else { break }
                return (try await health.readJSON(
                    day: day, mayAsk: body["ask"] as? Bool ?? false, again: body["again"] as? Bool ?? false,
                    sleepOnly: body["sleep"] as? Bool ?? false, stepsFrom: body["steps"] as? String ?? ""), nil)
            case "stepApps":
                guard let day = body["day"] as? String else { break }
                return (try await health.stepAppsJSON(day: day), nil)
            case "body":
                guard let from = body["from"] as? String, let to = body["to"] as? String else { break }
                return (try await health.bodyJSON(from: from, to: to, mayAsk: body["ask"] as? Bool ?? false), nil)
            case "icon":
                let name = body["name"] as? String ?? ""
                try await UIApplication.shared.setAlternateIconName(name.isEmpty ? nil : name)
                return (true, nil)
            case "widgets":
                return (["shared": WidgetBox.works, "tap": LastTap.read], nil)
            case "widgetState":
                guard let value = body["value"] as? String else { break }
                try WidgetBox.save(state: value)
                WidgetCenter.shared.reloadAllTimelines()
                return (true, nil)
            case "taps":
                defer { Taps.waiting = [] }
                return (Taps.waiting.map { ["day": $0.day, "id": $0.task, "on": $0.on] as [String: Any] }, nil)
            case "ticks":
                // Ticked on a widget while the app was closed.
                let ticks = WidgetBox.ticks()
                LastTap.note(ticks.map(\.name))
                return (ticks.map { item -> [String: Any] in
                    ["name": item.name, "day": item.tick.day, "id": item.tick.id, "on": item.tick.on]
                }, nil)
            case "ticked":
                WidgetBox.remove(ticks: body["names"] as? [String] ?? [])
                return (true, nil)
            case "haptic":
                if body["kind"] as? String == "tick" {
                    UISelectionFeedbackGenerator().selectionChanged()
                } else {
                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                }
                return (true, nil)
            case "alertsAllowed":
                return (try await Reminders.shared.allowed(), nil)
            case "dueTapped":
                return (Reminders.shared.takeTapped(), nil)
            case "alerts":
                try await Reminders.shared.replace(with: body["list"] as? [[String: Any]] ?? [], pictures: body["pics"] as? [String: String] ?? [:], sound: body["sound"] as? Bool ?? true)
                return (true, nil)
            case "alertTest":
                return (try await Reminders.shared.test(
                    title: body["title"] as? String ?? "", text: body["body"] as? String ?? "",
                    check: body["check"] as? Bool ?? false, picture: body["pic"] as? String, sound: body["sound"] as? Bool ?? true), nil)
            case "toPhotos":
                guard let text = body["data"] as? String, let data = Data(base64Encoded: text) else { break }
                return (try await savePhoto(data), nil)
            case "share":
                guard let name = body["name"] as? String,
                      let text = body["data"] as? String,
                      let data = Data(base64Encoded: text) else { break }
                try share(data, name: name)
                return (true, nil)
            default:
                break
            }
            return (nil, "Unknown request")
        } catch {
            return (nil, error.localizedDescription)
        }
    }

    /// Puts the picture in Photos. Returns false when LOCK.IN isn't allowed to add to it.
    private func savePhoto(_ png: Data) async throws -> Bool {
        let leave = await PHPhotoLibrary.requestAuthorization(for: .addOnly)
        guard leave == .authorized || leave == .limited else { return false }
        try await PHPhotoLibrary.shared().performChanges {
            PHAssetCreationRequest.forAsset().addResource(with: .photo, data: png, options: nil)
        }
        return true
    }

    private func share(_ png: Data, name: String) throws {
        let file = FileManager.default.temporaryDirectory.appendingPathComponent(name)
        try png.write(to: file, options: .atomic)
        let sheet = UIActivityViewController(activityItems: [file], applicationActivities: nil)
        sheet.popoverPresentationController?.sourceView = view
        present(sheet, animated: true)
    }
}
