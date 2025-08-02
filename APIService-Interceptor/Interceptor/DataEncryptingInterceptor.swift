import Foundation
import CryptoKit

protocol DataEncryptingRequiredType {}

protocol DataDecryptingRequiredType {}

final class DataEncryptingInterceptor: InterceptorType {
    private let encryptor: EncryptorType
    private let dataDecoder: DataDecoderType

    init(encryptor: EncryptorType, dataDecoder: DataDecoderType) {
        self.encryptor = encryptor
        self.dataDecoder = dataDecoder
    }

    func intercept<T: TargetType>(target: T) async throws -> T {
        guard target is DataEncryptingRequiredType else {
            return target
        }
        guard let data = target.body?.data else {
            throw ApiError.requiredEncryptingData
        }
        var target = target
        let encryptedData = try encryptor.encrypt(data)
        target.body = .data(encryptedData)
        return target
    }

    func intercept<T: TargetType>(
        response: TargetResponse<T.DataType>,
        target: T
    ) async throws -> TargetResponse<T.DataType> {
        guard target is DataDecryptingRequiredType else {
            return response
        }
        guard let data = response.data else {
            throw ApiError.requiredDecryptingData
        }
        let decryptedData = try encryptor.decrypt(data)
        return TargetResponse(
            response: try dataDecoder.decode(data: decryptedData),
            data: decryptedData,
            statusCode: response.statusCode
        )
    }
}
