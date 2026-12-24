import UIKit
import WebKit

/// Hosts the infographic and gives it the iPhone features it needs:
/// running the sync shortcut, the share sheet, and storage on the phone. The page handles the swipe itself.
final class SquaresViewController: UIViewController, WKScriptMessageHandlerWithReply {
    private let store = DayStore()
    /// Runs the person's own shortcut, which reads Health and opens this app again with the numbers.
    private static let shortcut = "shortcuts://x-callback-url/run-shortcut?name=75Tracker"
        + "&x-success=seventyfivetracker%3A%2F%2Fsync"
        + "&x-cancel=seventyfivetracker%3A%2F%2Fcancel"
        + "&x-error=seventyfivetracker%3A%2F%2Ferror"
    private var web: WKWebView!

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
            self, selector: #selector(numbersArrived), name: .squaresIncoming, object: nil)
    }

    @objc private func numbersArrived() {
        web?.evaluateJavaScript("window.squaresIncoming && window.squaresIncoming()", completionHandler: nil)
    }

    @objc private func becameActive() {
        web?.evaluateJavaScript("window.squaresResume && window.squaresResume()", completionHandler: nil)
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
            case "shortcut":
                guard let url = URL(string: Self.shortcut) else { break }
                return (await UIApplication.shared.open(url), nil)
            case "incoming":
                defer { Incoming.url = nil }
                return (Incoming.url ?? "", nil)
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

    private func share(_ png: Data, name: String) throws {
        let file = FileManager.default.temporaryDirectory.appendingPathComponent(name)
        try png.write(to: file, options: .atomic)
        let sheet = UIActivityViewController(activityItems: [file], applicationActivities: nil)
        sheet.popoverPresentationController?.sourceView = view
        present(sheet, animated: true)
    }
}
