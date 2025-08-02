import Foundation
@testable import APIService_Interceptor

final class MockKeychain: KeychainType {
    private var storage: [String: Data] = [:]
    private let jsonEncoder: JSONEncoder
    private let jsonDecoder: JSONDecoder

    init(jsonEncoder: JSONEncoder = JSONEncoder(), jsonDecoder: JSONDecoder = JSONDecoder()) {
        self.jsonEncoder = jsonEncoder
        self.jsonDecoder = jsonDecoder
    }

    func save<T: Encodable>(value: T, for key: String) throws {
        guard let data = try? jsonEncoder.encode(value) else {
            throw KeychainError.unknown
        }
        storage[key] = data
    }

    func retrieve<T: Decodable>(for key: String, as type: T.Type) throws -> T {
        guard let data = storage[key] else {
            throw KeychainError.itemNotFound
        }
        guard let value = try? jsonDecoder.decode(T.self, from: data) else {
            throw KeychainError.unknown
        }
        return value
    }

    func delete(for key: String) throws {
        guard storage.removeValue(forKey: key) != nil else {
            throw KeychainError.itemNotFound
        }
    }
}
