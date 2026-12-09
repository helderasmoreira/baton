import Foundation
import Security

enum Keychain {
    private static var query: [String: Any] {
        [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: "Baton",
            kSecAttrAccount as String: "intervals.icu API key",
        ]
    }

    static var apiKey: String? {
        var item: CFTypeRef?
        var search = query
        search[kSecReturnData as String] = true
        guard SecItemCopyMatching(search as CFDictionary, &item) == errSecSuccess, let data = item as? Data else { return nil }
        return String(decoding: data, as: UTF8.self)
    }

    static func save(apiKey: String) {
        SecItemDelete(query as CFDictionary)
        guard !apiKey.isEmpty else { return }
        var item = query
        item[kSecValueData as String] = Data(apiKey.utf8)
        SecItemAdd(item as CFDictionary, nil)
    }
}
