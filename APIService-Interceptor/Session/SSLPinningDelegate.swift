import Foundation
import CommonCrypto

protocol SSLPinningDataItem {
    var data: Data { get }
    var validator: SSLPinningValidatorType.Type { get }
}

protocol SSLPinningValidatorType {
    func validate(serverTrust: SecTrust, data: Data) -> Bool
}

private extension SSLPinningValidatorType {
    static var identifier: String {
        String(describing: Self.self)
    }
}

final class SSLPinningDelegate: NSObject, URLSessionDelegate {
    private(set) var isPinningEnabled = true
    private var pinnedDataItems = [SSLPinningDataItem]()
    private var validators = [String: SSLPinningValidatorType] ()

    static var defaultValidators: [SSLPinningValidatorType] {
        [
            CertificatePinningValidator(),
            PublicKeyPinningValidator(),
            SHAPinningValidator()
        ]
    }

    init(validators: [SSLPinningValidatorType] = SSLPinningDelegate.defaultValidators) {
        super.init()
        addValidators(validators)
    }

    func set(isPinningEnabled: Bool) {
        self.isPinningEnabled = isPinningEnabled
    }

    // Method to add a single pinned data item
    func addPinnedDataItem(_ item: SSLPinningDataItem) {
        pinnedDataItems.append(item)
    }

    // Method to add multiple pinned data items
    func addPinnedDataItems(_ items: [SSLPinningDataItem]) {
        for item in items {
            addPinnedDataItem(item)
        }
    }

    // Method to update validator
    func updateValidators(_ validators: [SSLPinningValidatorType]) {
        self.validators.removeAll()
        addValidators(validators)
    }

    // Method to add a single validator
    func addValidator(_ validator: SSLPinningValidatorType) {
        let identifer = type(of: validator).identifier
        validators[identifer] = validator
    }

    // Method to add a multiple validators
    func addValidators(_ validators: [SSLPinningValidatorType]) {
        for validator in validators {
            addValidator(validator)
        }
    }

    func urlSession(
        _ session: URLSession,
        didReceive challenge: URLAuthenticationChallenge,
        completionHandler: @escaping (URLSession.AuthChallengeDisposition, URLCredential?) -> Void
    ) {
        guard isPinningEnabled, let serverTrust = getServerTrust(from: challenge) else {
            return completionHandler(.performDefaultHandling, nil)
        }
        for item in pinnedDataItems {
            if validate(serverTrust: serverTrust, item: item) {
                let credential = URLCredential(trust: serverTrust)
                return completionHandler(.useCredential, credential)
            }
        }
        completionHandler(.cancelAuthenticationChallenge, nil)
    }

    private func getServerTrust(from challenge: URLAuthenticationChallenge) -> SecTrust? {
        guard
            challenge.protectionSpace.authenticationMethod == NSURLAuthenticationMethodServerTrust,
            let serverTrust = challenge.protectionSpace.serverTrust
        else {
            return nil
        }
        return serverTrust
    }

    private func validate(serverTrust: SecTrust, item: SSLPinningDataItem) -> Bool {
        guard let validator = validators[item.validator.identifier] else {
            return false
        }
        return validator.validate(serverTrust: serverTrust, data: item.data)
    }
}

// MARK: - Certificate Pinning

struct CertificatePinningDataItem: SSLPinningDataItem {
    let data: Data

    var validator: SSLPinningValidatorType.Type {
        CertificatePinningValidator.self
    }

    init(data: Data) {
        self.data = data
    }
}

struct CertificatePinningValidator: SSLPinningValidatorType {
    init() {}

    func validate(serverTrust: SecTrust, data: Data) -> Bool {
        if let serverCerts = SecTrustCopyCertificateChain(serverTrust) as? [SecCertificate] {
            for serverCert in serverCerts {
                let serverCertData = SecCertificateCopyData(serverCert) as Data
                if serverCertData == data {
                    return true
                }
            }
        }
        return false
    }
}

// MARK: - Key Pinning

struct PublicKeyPinningDataItem: SSLPinningDataItem {
    let data: Data

    var validator: SSLPinningValidatorType.Type {
        PublicKeyPinningValidator.self
    }

    init(data: Data) {
        self.data = data
    }
}

struct PublicKeyPinningValidator: SSLPinningValidatorType {
    init() {}

    func validate(serverTrust: SecTrust, data: Data) -> Bool {
        if let serverCerts = SecTrustCopyCertificateChain(serverTrust) as? [SecCertificate] {
            for serverCert in serverCerts {
                if let publicKey = SecCertificateCopyKey(serverCert),
                   let publicKeyData = SecKeyCopyExternalRepresentation(publicKey, nil) as Data?,
                   publicKeyData == data {
                    return true
                }
            }
        }
        return false
    }
}

// MARK: - SHA Pinning

struct SHAPinningDataItem: SSLPinningDataItem {
    let data: Data

    var validator: SSLPinningValidatorType.Type {
        SHAPinningValidator.self
    }

    init(data: Data) {
        self.data = data
    }
}

struct SHAPinningValidator: SSLPinningValidatorType {
    init() {}

    func validate(serverTrust: SecTrust, data: Data) -> Bool {
        if let serverCerts = SecTrustCopyCertificateChain(serverTrust) as? [SecCertificate] {
            for serverCert in serverCerts {
                let serverCertData = SecCertificateCopyData(serverCert) as Data
                if sha256(data: serverCertData) == data {
                    return true
                }
            }
        }
        return false
    }

    private func sha256(data: Data) -> Data {
        var hash = [UInt8](repeating: 0, count: Int(CC_SHA256_DIGEST_LENGTH))
        data.withUnsafeBytes {
            _ = CC_SHA256($0.baseAddress, CC_LONG(data.count), &hash)
        }
        return Data(hash)
    }
}
