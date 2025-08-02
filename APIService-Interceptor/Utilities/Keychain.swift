import Foundation

protocol KeychainType {
    func save<T: Encodable>(value: T, for key: String) throws
    func retrieve<T: Decodable>(for key: String, as type: T.Type) throws -> T
    func delete(for key: String) throws
}

enum KeychainError: Error, LocalizedError, Equatable {
    case itemNotFound
    case duplicateItem
    case authenticationFailed
    case unknown

    init(status: OSStatus) {
        switch status {
        case errSecItemNotFound:
            self = .itemNotFound
        case errSecDuplicateItem:
            self = .duplicateItem
        case errSecAuthFailed:
            self = .authenticationFailed
        default:
            self = .unknown
        }
    }

    var errorDescription: String? {
        switch self {
        case .itemNotFound: "Keychain - Item Not Found"
        case .duplicateItem: "Keychain - Duplicate Item"
        case .authenticationFailed: "Keychain - Authentication Failed"
        case .unknown: "Keychain - Something Went Wrong!!!"
        }
    }
}

struct Keychain: KeychainType {
    private let jsonEncoder: JSONEncoder
    private let jsonDecoder: JSONDecoder

    init(
        jsonEncoder: JSONEncoder = JSONEncoder(),
        jsonDecoder: JSONDecoder = JSONDecoder()
    ) {
        self.jsonEncoder = jsonEncoder
        self.jsonDecoder = jsonDecoder
    }

    func save<T: Encodable>(value: T, for key: String) throws {
        // Encode the value to Data
        guard let data = try? jsonEncoder.encode(value) else {
            throw KeychainError.unknown
        }
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrAccount as String: key,
            kSecValueData as String: data,
            kSecAttrAccessible as String: kSecAttrAccessibleWhenUnlockedThisDeviceOnly
        ]
        // Delete any existing item with the same key
        SecItemDelete(query as CFDictionary)
        let status = SecItemAdd(query as CFDictionary, nil)
        if status != errSecSuccess {
            throw KeychainError(status: status)
        }
    }

    func retrieve<T: Decodable>(for key: String, as type: T.Type) throws -> T {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrAccount as String: key,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne,
            kSecAttrAccessible as String: kSecAttrAccessibleWhenUnlockedThisDeviceOnly
        ]
        var dataTypeRef: AnyObject? = nil
        let status = SecItemCopyMatching(query as CFDictionary, &dataTypeRef)
        if status != errSecSuccess {
            throw KeychainError(status: status)
        }
        guard
            let data = dataTypeRef as? Data,
            let value = try? jsonDecoder.decode(T.self, from: data)
        else {
            throw KeychainError.unknown
        }
        return value
    }

    func delete(for key: String) throws {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrAccount as String: key,
            kSecAttrAccessible as String: kSecAttrAccessibleWhenUnlockedThisDeviceOnly
        ]
        let status = SecItemDelete(query as CFDictionary)
        if status != errSecSuccess {
            throw KeychainError(status: status)
        }
    }
}
