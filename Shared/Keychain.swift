import Foundation
import Security

/// A few small items kept in the iPhone's keychain, for a certificate without an App Group.
/// A signing app such as Feather gives the app and its widgets the same rights, and so the same default keychain group. No group is
/// named here for that reason: an item one of them adds lands in that group, and a search looks through every group it may read.
enum Keychain {
    struct Failure: Error {
        let status: OSStatus
    }

    /// Whether the signature lets this copy use the keychain at all.
    static var works: Bool {
        let status = SecItemCopyMatching(query("75Tracker.state") as CFDictionary, nil)
        return status != errSecMissingEntitlement && status != errSecNotAvailable
    }

    static func read(_ service: String, _ name: String) -> Data? {
        var find = query(service, name)
        find[kSecReturnData as String] = true
        var found: CFTypeRef?
        guard SecItemCopyMatching(find as CFDictionary, &found) == errSecSuccess else { return nil }
        return found as? Data
    }

    static func write(_ data: Data, _ service: String, _ name: String) throws {
        let item = query(service, name)
        // Widgets also draw while the iPhone is locked, and nothing here should leave with a backup.
        let value: [String: Any] = [
            kSecValueData as String: data,
            kSecAttrAccessible as String: kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
        ]
        var status = SecItemUpdate(item as CFDictionary, value as CFDictionary)
        if status == errSecItemNotFound {
            status = SecItemAdd(item.merging(value) { $1 } as CFDictionary, nil)
        }
        guard status == errSecSuccess else { throw Failure(status: status) }
    }

    static func names(_ service: String) -> [String] {
        var find = query(service)
        find[kSecMatchLimit as String] = kSecMatchLimitAll
        find[kSecReturnAttributes as String] = true
        var found: CFTypeRef?
        guard SecItemCopyMatching(find as CFDictionary, &found) == errSecSuccess,
              let items = found as? [[String: Any]] else { return [] }
        return items.compactMap { $0[kSecAttrAccount as String] as? String }
    }

    static func remove(_ service: String, _ name: String) {
        _ = SecItemDelete(query(service, name) as CFDictionary)
    }

    private static func query(_ service: String, _ name: String? = nil) -> [String: Any] {
        var query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service
        ]
        if let name {
            query[kSecAttrAccount as String] = name
        }
        return query
    }
}
