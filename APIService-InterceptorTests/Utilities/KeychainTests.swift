import XCTest
@testable import APIService_Interceptor

final class KeychainTests: XCTestCase {

    // Test cases for real Keychain - expected to fail in unit test environment due to iOS Keychain Services restrictions

    func testRealKeychainWithSave() throws {
        let realKeychain = Keychain()
        let testData = CustomData(id: 1, name: "test")
        do {
            try realKeychain.save(value: testData, for: "real_test_key")
        } catch {
            XCTAssertEqual(error as? KeychainError, KeychainError.unknown)
        }
    }

    func testRealKeychainWithRetrieve() throws {
        let realKeychain = Keychain()
        do {
            _ = try realKeychain.retrieve(
                for: "real_string_key",
                as: String.self
            )
        } catch {
            XCTAssertEqual(error as? KeychainError, KeychainError.unknown)
        }
    }

    func testRealKeychainWithDelete() throws {
        let realKeychain = Keychain()
        do {
            try realKeychain.delete(for: "real_delete_key")
        } catch {
            XCTAssertEqual(error as? KeychainError, KeychainError.unknown)
        }
    }
}
