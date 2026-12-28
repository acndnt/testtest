import SwiftUI

@main
struct ChallengeSquaresApp: App {
    @Environment(\.scenePhase) private var phase

    init() {
        Reminders.shared.start()
    }

    var body: some Scene {
        WindowGroup {
            SquaresScreen()
                .ignoresSafeArea()
                .background(Color.black)
                .onOpenURL { url in
                    guard let tap = Tap(url) else { return }
                    Taps.waiting.append(tap)
                    NotificationCenter.default.post(name: .squaresTapped, object: nil)
                }
        }
        .onChange(of: phase) { _, now in
            if now == .active {
                NotificationCenter.default.post(name: .squaresBecameActive, object: nil)
            }
        }
    }
}

/// Tasks tapped on a widget that opened the app, held until the page has loaded and takes them in.
@MainActor enum Taps {
    static var waiting: [Tap] = []
}

extension Notification.Name {
    static let squaresTapped = Notification.Name("squaresTapped")
    static let squaresDue = Notification.Name("squaresDue")
    static let squaresBecameActive = Notification.Name("squaresBecameActive")
}

struct SquaresScreen: UIViewControllerRepresentable {
    func makeUIViewController(context: Context) -> SquaresViewController { SquaresViewController() }
    func updateUIViewController(_ controller: SquaresViewController, context: Context) {}
}
