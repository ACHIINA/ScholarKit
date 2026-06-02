import Foundation
import Security

/// iOS Keychain への安全な読み書きラッパー
/// - kSecAttrAccessibleWhenUnlockedThisDeviceOnly:
///   ・デバイスがロック中は読めない
///   ・iCloudバックアップに含まれない
///   ・機種変更時に引き継がれない（意図的：APIキーは再設定してもらう）
struct KeychainService {

    private static let service = Bundle.main.bundleIdentifier ?? "com.haasus.ScholarKit"

    // MARK: - Write

    /// キーに対して文字列を保存する。既存値があれば上書き。
    @discardableResult
    static func save(_ value: String, for key: String) -> Bool {
        guard let data = value.data(using: .utf8) else { return false }

        // 既存アイテムがあれば更新、なければ新規追加
        if exists(key) {
            let query = baseQuery(for: key)
            let update: [CFString: Any] = [
                kSecValueData: data
            ]
            return SecItemUpdate(query as CFDictionary, update as CFDictionary) == errSecSuccess
        } else {
            var query = baseQuery(for: key)
            query[kSecValueData] = data
            query[kSecAttrAccessible] = kSecAttrAccessibleWhenUnlockedThisDeviceOnly
            return SecItemAdd(query as CFDictionary, nil) == errSecSuccess
        }
    }

    // MARK: - Read

    /// キーに対して保存された文字列を返す。存在しない場合は nil。
    static func read(_ key: String) -> String? {
        var query = baseQuery(for: key)
        query[kSecReturnData as CFString] = true
        query[kSecMatchLimit as CFString] = kSecMatchLimitOne

        var item: AnyObject?
        let status = SecItemCopyMatching(query as CFDictionary, &item)
        guard status == errSecSuccess,
              let data = item as? Data else { return nil }
        return String(data: data, encoding: .utf8)
    }

    // MARK: - Delete

    @discardableResult
    static func delete(_ key: String) -> Bool {
        let status = SecItemDelete(baseQuery(for: key) as CFDictionary)
        return status == errSecSuccess || status == errSecItemNotFound
    }

    // MARK: - Helpers

    static func exists(_ key: String) -> Bool {
        var query = baseQuery(for: key)
        query[kSecReturnData as CFString] = false
        return SecItemCopyMatching(query as CFDictionary, nil) == errSecSuccess
    }

    private static func baseQuery(for key: String) -> [CFString: Any] {
        [
            kSecClass:       kSecClassGenericPassword,
            kSecAttrService: service as AnyObject,
            kSecAttrAccount: key as AnyObject
        ]
    }
}

// MARK: - Keychain キー定数

extension KeychainService {
    enum Key {
        static let claudeAPIKey = "claude_api_key"
        static let openAIAPIKey = "openai_api_key"
    }
}
