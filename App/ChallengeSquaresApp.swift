import SwiftUI

@main
struct ChallengeSquaresApp: App {
    @Environment(\.scenePhase) private var phase

    var body: some Scene {
        WindowGroup {
            SquaresScreen()
                .ignoresSafeArea()
                .background(Color.black)
        }
        .onChange(of: phase) { _, now in
            if now == .active {
                NotificationCenter.default.post(name: .squaresBecameActive, object: nil)
            }
        }
    }
}

extension Notification.Name {
    static let squaresBecameActive = Notification.Name("squaresBecameActive")
}

struct SquaresScreen: UIViewControllerRepresentable {
    func makeUIViewController(context: Context) -> SquaresViewController { SquaresViewController() }
    func updateUIViewController(_ controller: SquaresViewController, context: Context) {}
}
