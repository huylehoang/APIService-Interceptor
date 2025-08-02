import Foundation

protocol TokenProviderType {
    func getAccessToken() throws -> String
    func refreshAccessToken() async throws
}

final class TokenProvider: TokenProviderType {
    private let requester: TargetRequesterType
    private let keychain: KeychainType
    private let accessTokenKey = "access_token"
    private let refreshTokenKey = "refresh_token"
    private let defaultError = ApiError.requiredAccessToken

    init(requester: TargetRequesterType, keychain: KeychainType) {
        self.requester = requester
        self.keychain = keychain
    }

    func getAccessToken() throws -> String {
        do {
            return try keychain.retrieve(for: accessTokenKey, as: String.self)
        } catch {
            throw defaultError
        }
    }

    func refreshAccessToken() async throws {
        do {
            let refreshToken = try keychain.retrieve(for: refreshTokenKey, as: String.self)
            let targetType = RefreshTokenTarget.self
            let parameters = targetType.Parameters(refreshToken: refreshToken)
            let target = targetType.init(parameters: parameters)
            guard let response = try await requester.request(target: target).response else {
                throw defaultError
            }
            try keychain.save(value: response.accessToken, for: accessTokenKey)
            try keychain.save(value: response.refreshToken, for: refreshTokenKey)
        } catch {
            throw defaultError
        }
    }
}

struct RefreshTokenTarget: TargetType {
    struct Parameters: ParametersType {
        let refreshToken: String
    }

    struct DataType: Decodable {
        let accessToken, refreshToken: String
    }

    var scheme = Self.defaultScheme()
    var host = Self.defaultHost()
    var path = Self.defaultPath()
    var method = Self.defaultMethod()
    var parameters = Self.defaultParameters()
    var body = Self.defaultBody()
    var headers = Self.defaultHeaders()

    init(parameters: Parameters) {
        let encoder = JSONEncoder()
        encoder.keyEncodingStrategy = .convertToSnakeCase
        body = .parameters(parameters.toParameters(encoder: encoder))
    }
}
