import Foundation

/// When a tick from a widget last reached the app, for Settings.
enum LastTap {
    private static let key = "lastTap.time"

    /// A tick's name starts with the moment it was made, in milliseconds.
    static func note(_ names: [String]) {
        guard let time = names.compactMap({ Double($0.prefix(15)) }).max() else { return }
        UserDefaults.standard.set(time, forKey: key)
    }

    static var read: [String: Any] { ["at": UserDefaults.standard.double(forKey: key)] }
}
