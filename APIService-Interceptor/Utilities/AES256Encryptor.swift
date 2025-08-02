import Foundation
import CommonCrypto

protocol EncryptorType {
    func encrypt(_ data: Data) throws -> Data
    func decrypt(_ data: Data) throws -> Data
}

final class AES256Encryptor: EncryptorType {
    private let key: Data
    private let iv: Data

    init(key: Data, iv: Data) throws {
        guard key.count == kCCKeySizeAES128, iv.count == kCCBlockSizeAES128 else {
            throw AES256EncryptorError.invalidInput
        }
        self.key = key
        self.iv = iv
    }

    func encrypt(_ data: Data) throws -> Data {
        try performCryptoOperation(data, operation: CCOperation(kCCEncrypt))
    }

    func decrypt(_ data: Data) throws -> Data {
        try performCryptoOperation(data, operation: CCOperation(kCCDecrypt))
    }
}

enum AES256EncryptorError: Swift.Error, LocalizedError, Equatable {
    case keyGenerationFailed
    case encryptionFailed
    case decryptionFailed
    case invalidInput

    var errorDescription: String? {
        switch self {
        case .keyGenerationFailed: "AES256 - Key Generation Failed"
        case .encryptionFailed: "AES256 - Encryption Failed"
        case .decryptionFailed: "AES256 - Decryption Failed"
        case .invalidInput: "AES256 - Invalid Input"
        }
    }
}

private extension AES256Encryptor {
    func performCryptoOperation(_ data: Data, operation: CCOperation) throws -> Data {
        var outLength = 0
        var outData = Data(count: data.count + kCCBlockSizeAES128)
        let outDataCount = outData.count
        let status = outData.withUnsafeMutableBytes { outBytes in
            data.withUnsafeBytes { inBytes in
                iv.withUnsafeBytes { ivBytes in
                    key.withUnsafeBytes { keyBytes in
                        CCCrypt(
                            operation,
                            CCAlgorithm(kCCAlgorithmAES),
                            CCOptions(kCCOptionPKCS7Padding),
                            keyBytes.baseAddress,
                            key.count,
                            ivBytes.baseAddress,
                            inBytes.baseAddress,
                            data.count,
                            outBytes.baseAddress,
                            outDataCount,
                            &outLength
                        )
                    }
                }
            }
        }
        guard status == kCCSuccess else {
            throw operation == kCCEncrypt ? 
            AES256EncryptorError.encryptionFailed :
            AES256EncryptorError.decryptionFailed
        }
        return outData.prefix(outLength)
    }
}
