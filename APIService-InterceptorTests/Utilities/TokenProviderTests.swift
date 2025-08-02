import XCTest
@testable import APIService_Interceptor

struct MockRefreshTokenTargetRequester: TargetRequesterType {
    let shouldSucceed: Bool
    let mockResponse: TargetResponse<RefreshTokenTarget.DataType>?

    func request<T: TargetType>(target: T) async throws -> TargetResponse<T.DataType> {
        if shouldSucceed {
            guard let mockResponse = mockResponse as? TargetResponse<T.DataType> else {
                throw ApiError.unknown
            }
            return mockResponse
        } else {
            throw ApiError.unknown
        }
    }
}

final class TokenProviderTests: XCTestCase {
    func testGetAccessTokenSuccess() throws {
        let mockKeychain = MockKeychain()
        try mockKeychain.save(value: "test_access_token", for: "access_token")
        let mockRequester = MockRefreshTokenTargetRequester(shouldSucceed: true, mockResponse: nil)
        let tokenProvider = TokenProvider(requester: mockRequester, keychain: mockKeychain)
        let accessToken = try tokenProvider.getAccessToken()
        XCTAssertEqual(accessToken, "test_access_token")
    }

    func testGetAccessTokenFailure() {
        let mockKeychain = MockKeychain()
        let mockRequester = MockRefreshTokenTargetRequester(shouldSucceed: true, mockResponse: nil)
        let tokenProvider = TokenProvider(requester: mockRequester, keychain: mockKeychain)
        do {
            let _ = try tokenProvider.getAccessToken()
            XCTFail("Expected error to be thrown")
        } catch let error as ApiError {
            XCTAssertEqual(error, ApiError.requiredAccessToken)
        } catch {
            XCTFail("Expected ApiError but got \(error)")
        }
    }

    func testRefreshAccessTokenSuccess() async throws {
        let mockResponse = TargetResponse<RefreshTokenTarget.DataType>(
            response: RefreshTokenTarget.DataType(
                accessToken: "new_access_token",
                refreshToken: "new_refresh_token"
            ),
            data: Data(),
            statusCode: 200
        )
        let mockKeychain = MockKeychain()
        try mockKeychain.save(value: "old_refresh_token", for: "refresh_token")
        let mockRequester = MockRefreshTokenTargetRequester(
            shouldSucceed: true,
            mockResponse: mockResponse
        )
        let tokenProvider = TokenProvider(requester: mockRequester, keychain: mockKeychain)
        try await tokenProvider.refreshAccessToken()
        let newAccessToken = try mockKeychain.retrieve(for: "access_token", as: String.self)
        let newRefreshToken = try mockKeychain.retrieve(for: "refresh_token", as: String.self)
        XCTAssertEqual(newAccessToken, "new_access_token")
        XCTAssertEqual(newRefreshToken, "new_refresh_token")
    }

    func testRefreshAccessTokenSuccessButMissingRespose() async throws {
        let mockResponse = TargetResponse<RefreshTokenTarget.DataType>(
            response: nil,
            data: Data(),
            statusCode: 200
        )
        let mockKeychain = MockKeychain()
        try mockKeychain.save(value: "old_refresh_token", for: "refresh_token")
        let mockRequester = MockRefreshTokenTargetRequester(
            shouldSucceed: true,
            mockResponse: mockResponse
        )
        let tokenProvider = TokenProvider(requester: mockRequester, keychain: mockKeychain)
        do {
            try await tokenProvider.refreshAccessToken()
            XCTFail("Expected error to be thrown")
        } catch let error as ApiError {
            XCTAssertEqual(error, ApiError.requiredAccessToken)
        } catch {
            XCTFail("Expected ApiError but got \(error)")
        }
    }

    func testRefreshAccessTokenWithKeychainFailure() async {
        let mockKeychain = MockKeychain()
        let mockRequester = MockRefreshTokenTargetRequester(shouldSucceed: true, mockResponse: nil)
        let tokenProvider = TokenProvider(requester: mockRequester, keychain: mockKeychain)
        do {
            try await tokenProvider.refreshAccessToken()
            XCTFail("Expected error to be thrown")
        } catch let error as ApiError {
            XCTAssertEqual(error, ApiError.requiredAccessToken)
        } catch {
            XCTFail("Expected ApiError but got \(error)")
        }
    }

    func testRefreshAccessTokenWithRequesterFailure() async {
        let mockKeychain = MockKeychain()
        try! mockKeychain.save(value: "old_refresh_token", for: "refresh_token")
        let mockRequester = MockRefreshTokenTargetRequester(shouldSucceed: false, mockResponse: nil)
        let tokenProvider = TokenProvider(requester: mockRequester, keychain: mockKeychain)
        do {
            try await tokenProvider.refreshAccessToken()
            XCTFail("Expected error to be thrown")
        } catch let error as ApiError {
            XCTAssertEqual(error, ApiError.requiredAccessToken)
        } catch {
            XCTFail("Expected ApiError but got \(error)")
        }
    }

    func testRefreshAccessTokenWithNilResponse() async {
        let mockKeychain = MockKeychain()
        try! mockKeychain.save(value: "old_refresh_token", for: "refresh_token")
        let mockRequester = MockRefreshTokenTargetRequester(shouldSucceed: true, mockResponse: nil)
        let tokenProvider = TokenProvider(requester: mockRequester, keychain: mockKeychain)
        do {
            try await tokenProvider.refreshAccessToken()
            XCTFail("Expected error to be thrown")
        } catch let error as ApiError {
            XCTAssertEqual(error, ApiError.requiredAccessToken)
        } catch {
            XCTFail("Expected ApiError but got \(error)")
        }
    }

    func testRefreshTokenTargetInitialization() {
        let parameters = RefreshTokenTarget.Parameters(refreshToken: "test_refresh_token")
        let target = RefreshTokenTarget(parameters: parameters)
        XCTAssertEqual(target.scheme, "https")
        XCTAssertEqual(target.host, "api.worldweatheronline.com")
        XCTAssertEqual(target.path, "")
        XCTAssertEqual(target.method, .get)
        XCTAssertNotNil(target.body)
        XCTAssertNil(target.headers)
    }

    func testRefreshTokenTargetParameters() {
        let parameters = RefreshTokenTarget.Parameters(refreshToken: "test_refresh_token")
        let parametersDict = parameters.toParameters()
        XCTAssertEqual(parametersDict["refreshToken"] as? String, "test_refresh_token")
    }

    func testRefreshTokenTargetDataType() {
        let jsonData = """
        {
            "access_token": "new_access_token",
            "refresh_token": "new_refresh_token"
        }
        """.data(using: .utf8)!
        do {
            let decoder = JSONDecoder()
            decoder.keyDecodingStrategy = .convertFromSnakeCase
            let dataType = try decoder.decode(RefreshTokenTarget.DataType.self, from: jsonData)
            XCTAssertEqual(dataType.accessToken, "new_access_token")
            XCTAssertEqual(dataType.refreshToken, "new_refresh_token")
        } catch {
            XCTFail("Failed to decode RefreshTokenTarget.DataType: \(error)")
        }
    }
}
