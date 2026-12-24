import SwiftUI

@main
struct ChallengeSquaresApp: App {
    @Environment(\.scenePhase) private var phase

    var body: some Scene {
        WindowGroup {
            SquaresScreen()
                .ignoresSafeArea()
                .background(Color.black)
                .onOpenURL { url in
                    Incoming.url = url.absoluteString
                    NotificationCenter.default.post(name: .squaresIncoming, object: nil)
                }
        }
        .onChange(of: phase) { _, now in
            if now == .active {
                NotificationCenter.default.post(name: .squaresBecameActive, object: nil)
            }
        }
    }
}

/// What the shortcut sent back, held until the page has loaded and asks for it.
@MainActor enum Incoming {
    static var url: String?
}

extension Notification.Name {
    static let squaresIncoming = Notification.Name("squaresIncoming")
    static let squaresBecameActive = Notification.Name("squaresBecameActive")
}

struct SquaresScreen: UIViewControllerRepresentable {
    func makeUIViewController(context: Context) -> SquaresViewController { SquaresViewController() }
    func updateUIViewController(_ controller: SquaresViewController, context: Context) {}
}
