import XCTest
import CommonCrypto
@testable import APIService_Interceptor

final class AES256EncryptorTests: XCTestCase {
    func testAES256EncryptorInitializationSuccess() throws {
        let key = Data(repeating: 1, count: kCCKeySizeAES128)
        let iv = Data(repeating: 2, count: kCCBlockSizeAES128)
        let encryptor = try AES256Encryptor(key: key, iv: iv)
        XCTAssertNotNil(encryptor)
    }
    
    func testAES256EncryptorInitializationWithInvalidKeySize() {
        let invalidKey = Data(repeating: 1, count: 8)
        let iv = Data(repeating: 2, count: kCCBlockSizeAES128)
        do {
            let _ = try AES256Encryptor(key: invalidKey, iv: iv)
            XCTFail("Expected error to be thrown")
        } catch let error as AES256EncryptorError {
            XCTAssertEqual(error, AES256EncryptorError.invalidInput)
        } catch {
            XCTFail("Expected AES256EncryptorError but got \(error)")
        }
    }
    
    func testAES256EncryptorInitializationWithInvalidIVSize() {
        let key = Data(repeating: 1, count: kCCKeySizeAES128)
        let invalidIV = Data(repeating: 2, count: 8)
        do {
            let _ = try AES256Encryptor(key: key, iv: invalidIV)
            XCTFail("Expected error to be thrown")
        } catch let error as AES256EncryptorError {
            XCTAssertEqual(error, AES256EncryptorError.invalidInput)
        } catch {
            XCTFail("Expected AES256EncryptorError but got \(error)")
        }
    }
    
    func testEncryptAndDecryptSimpleData() throws {
        let key = Data(repeating: 1, count: kCCKeySizeAES128)
        let iv = Data(repeating: 2, count: kCCBlockSizeAES128)
        let encryptor = try AES256Encryptor(key: key, iv: iv)
        let originalData = "Hello, World!".data(using: .utf8)!
        let encryptedData = try encryptor.encrypt(originalData)
        let decryptedData = try encryptor.decrypt(encryptedData)
        XCTAssertEqual(decryptedData, originalData)
    }
    
    func testEncryptAndDecryptEmptyData() throws {
        let key = Data(repeating: 1, count: kCCKeySizeAES128)
        let iv = Data(repeating: 2, count: kCCBlockSizeAES128)
        let encryptor = try AES256Encryptor(key: key, iv: iv)
        let originalData = Data()
        let encryptedData = try encryptor.encrypt(originalData)
        let decryptedData = try encryptor.decrypt(encryptedData)
        XCTAssertEqual(decryptedData, originalData)
    }
    
    func testEncryptAndDecryptLargeData() throws {
        let key = Data(repeating: 1, count: kCCKeySizeAES128)
        let iv = Data(repeating: 2, count: kCCBlockSizeAES128)
        let encryptor = try AES256Encryptor(key: key, iv: iv)
        let originalData = Data(repeating: 42, count: 1000)
        let encryptedData = try encryptor.encrypt(originalData)
        let decryptedData = try encryptor.decrypt(encryptedData)
        XCTAssertEqual(decryptedData, originalData)
    }
    
    func testEncryptAndDecryptUnicodeData() throws {
        let key = Data(repeating: 1, count: kCCKeySizeAES128)
        let iv = Data(repeating: 2, count: kCCBlockSizeAES128)
        let encryptor = try AES256Encryptor(key: key, iv: iv)
        let originalData = "Hello, 世界! 🌍".data(using: .utf8)!
        let encryptedData = try encryptor.encrypt(originalData)
        let decryptedData = try encryptor.decrypt(encryptedData)
        XCTAssertEqual(decryptedData, originalData)
    }
    
    func testEncryptAndDecryptJSONData() throws {
        let key = Data(repeating: 1, count: kCCKeySizeAES128)
        let iv = Data(repeating: 2, count: kCCBlockSizeAES128)
        let encryptor = try AES256Encryptor(key: key, iv: iv)
        let jsonObject: [String: Any] = ["name": "John", "age": 30, "city": "New York"]
        let originalData = try JSONSerialization.data(withJSONObject: jsonObject)
        let encryptedData = try encryptor.encrypt(originalData)
        let decryptedData = try encryptor.decrypt(encryptedData)
        let decryptedJSON = try JSONSerialization.jsonObject(with: decryptedData) as? [String: Any]
        XCTAssertEqual(decryptedJSON?["name"] as? String, "John")
        XCTAssertEqual(decryptedJSON?["age"] as? Int, 30)
        XCTAssertEqual(decryptedJSON?["city"] as? String, "New York")
    }
    
    func testEncryptAndDecryptWithDifferentKeyIV() throws {
        let key1 = Data(repeating: 1, count: kCCKeySizeAES128)
        let iv1 = Data(repeating: 2, count: kCCBlockSizeAES128)
        let key2 = Data(repeating: 3, count: kCCKeySizeAES128)
        let iv2 = Data(repeating: 4, count: kCCBlockSizeAES128)
        let encryptor1 = try AES256Encryptor(key: key1, iv: iv1)
        let encryptor2 = try AES256Encryptor(key: key2, iv: iv2)
        let originalData = "Test data".data(using: .utf8)!
        let encryptedData1 = try encryptor1.encrypt(originalData)
        let encryptedData2 = try encryptor2.encrypt(originalData)
        XCTAssertNotEqual(encryptedData1, encryptedData2)
        let decryptedData1 = try encryptor1.decrypt(encryptedData1)
        let decryptedData2 = try encryptor2.decrypt(encryptedData2)
        XCTAssertEqual(decryptedData1, originalData)
        XCTAssertEqual(decryptedData2, originalData)
    }
    
    func testEncryptAndDecryptWithRandomKeyIV() throws {
        let key = Data((0..<kCCKeySizeAES128).map { _ in UInt8.random(in: 0...255) })
        let iv = Data((0..<kCCBlockSizeAES128).map { _ in UInt8.random(in: 0...255) })
        let encryptor = try AES256Encryptor(key: key, iv: iv)
        let originalData = "Random test data".data(using: .utf8)!
        let encryptedData = try encryptor.encrypt(originalData)
        let decryptedData = try encryptor.decrypt(encryptedData)
        XCTAssertEqual(decryptedData, originalData)
    }
    
    func testEncryptAndDecryptWithSpecialCharacters() throws {
        let key = Data(repeating: 1, count: kCCKeySizeAES128)
        let iv = Data(repeating: 2, count: kCCBlockSizeAES128)
        let encryptor = try AES256Encryptor(key: key, iv: iv)
        let originalData = "Special chars: @#$%^&*()_+-=[]{}|;':\",./<>?".data(using: .utf8)!
        let encryptedData = try encryptor.encrypt(originalData)
        let decryptedData = try encryptor.decrypt(encryptedData)
        XCTAssertEqual(decryptedData, originalData)
    }
    
    func testEncryptAndDecryptWithBinaryData() throws {
        let key = Data(repeating: 1, count: kCCKeySizeAES128)
        let iv = Data(repeating: 2, count: kCCBlockSizeAES128)
        let encryptor = try AES256Encryptor(key: key, iv: iv)
        let originalData = Data([0x00, 0xFF, 0x01, 0xFE, 0x02, 0xFD, 0x03, 0xFC])
        let encryptedData = try encryptor.encrypt(originalData)
        let decryptedData = try encryptor.decrypt(encryptedData)
        XCTAssertEqual(decryptedData, originalData)
    }
    
    func testAES256EncryptorErrorDescriptions() {
        XCTAssertEqual(
            AES256EncryptorError.keyGenerationFailed.errorDescription,
            "AES256 - Key Generation Failed"
        )
        XCTAssertEqual(
            AES256EncryptorError.encryptionFailed.errorDescription,
            "AES256 - Encryption Failed"
        )
        XCTAssertEqual(
            AES256EncryptorError.decryptionFailed.errorDescription,
            "AES256 - Decryption Failed"
        )
        XCTAssertEqual(
            AES256EncryptorError.invalidInput.errorDescription,
            "AES256 - Invalid Input"
        )
    }
    
    func testAES256EncryptorErrorEquatable() {
        XCTAssertEqual(
            AES256EncryptorError.keyGenerationFailed,
            AES256EncryptorError.keyGenerationFailed
        )
        XCTAssertEqual(AES256EncryptorError.encryptionFailed, AES256EncryptorError.encryptionFailed)
        XCTAssertEqual(AES256EncryptorError.decryptionFailed, AES256EncryptorError.decryptionFailed)
        XCTAssertEqual(AES256EncryptorError.invalidInput, AES256EncryptorError.invalidInput)
        XCTAssertNotEqual(
            AES256EncryptorError.keyGenerationFailed,
            AES256EncryptorError.encryptionFailed
        )
    }
} 
