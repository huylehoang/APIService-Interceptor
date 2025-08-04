import XCTest
@testable import APIService_Interceptor

final class AccessTokenInterceptorTests: XCTestCase {
    private var accessTokenInterceptor: AccessTokenInterceptor!
    private var mockTokenProvider: MockTokenProvider!
    private var mockRequester: MockStringTargetRequester!
    private var mockTarget: MockTargetType!
    private var mockAuthorizableTarget: MockAuthorizableTarget!
    
    override func setUp() {
        super.setUp()
        mockTokenProvider = MockTokenProvider()
        mockRequester = MockStringTargetRequester()
        accessTokenInterceptor = AccessTokenInterceptor(
            tokenProvider: mockTokenProvider,
            requester: mockRequester
        )
        mockTarget = MockTargetType()
        mockAuthorizableTarget = MockAuthorizableTarget()
    }
    
    override func tearDown() {
        accessTokenInterceptor = nil
        mockTokenProvider = nil
        mockRequester = nil
        mockTarget = nil
        mockAuthorizableTarget = nil
        super.tearDown()
    }
    
    func testInterceptTargetNotAuthorizable() async throws {
        let result = try await accessTokenInterceptor.intercept(target: mockTarget)
        XCTAssertFalse(mockTokenProvider.getAccessTokenCalled)
        XCTAssertEqual(try! result.createRequest(), try! mockTarget.createRequest())
    }
    
    func testInterceptTargetAuthorizableNoAuthorizationType() async throws {
        mockAuthorizableTarget.authorizationType = nil
        let result = try await accessTokenInterceptor.intercept(target: mockAuthorizableTarget)
        XCTAssertFalse(mockTokenProvider.getAccessTokenCalled)
        XCTAssertEqual(try! result.createRequest(), try! mockAuthorizableTarget.createRequest())
    }
    
    func testInterceptTargetAuthorizableWithBearerToken() async throws {
        mockAuthorizableTarget.authorizationType = .bearer
        mockTokenProvider.mockAccessToken = "test-token"
        let result = try await accessTokenInterceptor.intercept(target: mockAuthorizableTarget)
        XCTAssertTrue(mockTokenProvider.getAccessTokenCalled)
        XCTAssertEqual(result.headers?["Authorization"], "Bearer test-token")
    }
    
    func testInterceptTargetAuthorizableWithCustomToken() async throws {
        mockAuthorizableTarget.authorizationType = .custom("Custom")
        mockTokenProvider.mockAccessToken = "test-token"
        let result = try await accessTokenInterceptor.intercept(target: mockAuthorizableTarget)
        XCTAssertTrue(mockTokenProvider.getAccessTokenCalled)
        XCTAssertEqual(result.headers?["Authorization"], "Custom test-token")
    }
    
    func testInterceptResponseNot401() async throws {
        let response = TargetResponse<String>(response: "test", data: nil, statusCode: 200)
        let result = try await accessTokenInterceptor
            .intercept(response: response, target: mockTarget)
        XCTAssertEqual(result.response, response.response)
    }
    
    func testInterceptResponse401NotAuthorizable() async {
        let response = TargetResponse<String>(response: nil, data: nil, statusCode: 401)
        do {
            _ = try await accessTokenInterceptor.intercept(response: response, target: mockTarget)
            XCTFail("Expected error to be thrown")
        } catch {
            XCTAssertEqual(error as? ApiError, ApiError.requiredAccessToken)
        }
    }
    
    func testInterceptResponse401AuthorizableNoAuthorizationType() async {
        let response = TargetResponse<String>(response: nil, data: nil, statusCode: 401)
        mockAuthorizableTarget.authorizationType = nil
        do {
            _ = try await accessTokenInterceptor
                .intercept(response: response, target: mockAuthorizableTarget)
            XCTFail("Expected error to be thrown")
        } catch {
            XCTAssertEqual(error as? ApiError, ApiError.requiredAccessToken)
        }
    }
    
    func testInterceptResponse401Success() async throws {
        let response = TargetResponse<String>(response: "refreshed", data: nil, statusCode: 200)
        mockRequester.mockResponse = response
        mockTokenProvider.mockAccessToken = "new-token"
        let originalResponse = TargetResponse<String>(response: nil, data: nil, statusCode: 401)
        let result = try await accessTokenInterceptor
            .intercept(response: originalResponse, target: mockAuthorizableTarget)
        XCTAssertTrue(mockTokenProvider.refreshAccessTokenCalled)
        XCTAssertEqual(result.response, response.response)
    }
    
    func testInterceptResponse401WhenAlreadyRefreshing() async throws {
        let response = TargetResponse<String>(response: "refreshed", data: nil, statusCode: 200)
        mockRequester.mockResponse = response
        mockTokenProvider.mockAccessToken = "new-token"
        let originalResponse = TargetResponse<String>(response: nil, data: nil, statusCode: 401)
        
        // Create two different targets to avoid race condition
        let firstTarget = MockAuthorizableTarget()
        let secondTarget = MockAuthorizableTarget()
        
        // Start first request to trigger refresh (covers line 76-78)
        let firstRequest = Task {
            try await accessTokenInterceptor
                .intercept(response: originalResponse, target: firstTarget)
        }
        // Small delay to ensure first request starts refresh
        try await Task.sleep(nanoseconds: 100_000) // 0.1ms
        // Start second request while refresh is in progress (covers line 79-85)
        let secondRequest = Task {
            try await accessTokenInterceptor
                .intercept(response: originalResponse, target: secondTarget)
        }
        let result1 = try await firstRequest.value
        let result2 = try await secondRequest.value
        XCTAssertTrue(mockTokenProvider.refreshAccessTokenCalled)
        XCTAssertEqual(result1.response, response.response)
        XCTAssertEqual(result2.response, response.response)
    }
    
    func testInterceptResponse401QueueRequestWhenRefreshInProgress() async throws {
        let response = TargetResponse<String>(response: "refreshed", data: nil, statusCode: 200)
        mockRequester.mockResponse = response
        mockTokenProvider.mockAccessToken = "new-token"
        let originalResponse = TargetResponse<String>(response: nil, data: nil, statusCode: 401)
        // Create a slow token provider to ensure refresh takes time
        let slowTokenProvider = MockSlowTokenProvider()
        let slowInterceptor = AccessTokenInterceptor(
            tokenProvider: slowTokenProvider,
            requester: mockRequester
        )
        // Create two different targets to avoid race condition
        let firstTarget = MockAuthorizableTarget()
        let secondTarget = MockAuthorizableTarget()
        // Start first request to trigger refresh
        let firstRequest = Task {
            try await slowInterceptor
                .intercept(response: originalResponse, target: firstTarget)
        }
        // Wait a bit for first request to start refresh
        try await Task.sleep(nanoseconds: 500_000) // 0.5ms
        // Start second request while refresh is definitely in progress
        let secondRequest = Task {
            try await slowInterceptor
                .intercept(response: originalResponse, target: secondTarget)
        }
        let result1 = try await firstRequest.value
        let result2 = try await secondRequest.value
        XCTAssertTrue(slowTokenProvider.refreshAccessTokenCalled)
        XCTAssertEqual(result1.response, response.response)
        XCTAssertEqual(result2.response, response.response)
    }
    
    func testInterceptResponse401RefreshTokenFails() async {
        let originalResponse = TargetResponse<String>(response: nil, data: nil, statusCode: 401)
        mockTokenProvider.mockError = ApiError.requiredAccessToken
        do {
            _ = try await accessTokenInterceptor
                .intercept(response: originalResponse, target: mockAuthorizableTarget)
            XCTFail("Expected error to be thrown")
        } catch {
            XCTAssertTrue(mockTokenProvider.refreshAccessTokenCalled)
            XCTAssertEqual(error as? ApiError, ApiError.requiredAccessToken)
        }
    }
    
    func testInterceptResponse401RequesterFails() async {
        let originalResponse = TargetResponse<String>(response: nil, data: nil, statusCode: 401)
        mockRequester.mockError = ApiError.invalidURL
        do {
            _ = try await accessTokenInterceptor
                .intercept(response: originalResponse, target: mockAuthorizableTarget)
            XCTFail("Expected error to be thrown")
        } catch {
            XCTAssertTrue(mockTokenProvider.refreshAccessTokenCalled)
            XCTAssertEqual(error as? ApiError, ApiError.invalidURL)
        }
    }
}

// MARK: - Mock Objects

private class MockTokenProvider: TokenProviderType {
    var getAccessTokenCalled = false
    var refreshAccessTokenCalled = false
    var mockAccessToken = "test-token"
    var mockError: Error?
    
    func getAccessToken() throws -> String {
        getAccessTokenCalled = true
        if let error = mockError {
            throw error
        }
        return mockAccessToken
    }
    
    func refreshAccessToken() async throws {
        refreshAccessTokenCalled = true
        if let error = mockError {
            throw error
        }
    }
}

private class MockSlowTokenProvider: TokenProviderType {
    var getAccessTokenCalled = false
    var refreshAccessTokenCalled = false
    var mockAccessToken = "test-token"
    var mockError: Error?
    
    func getAccessToken() throws -> String {
        getAccessTokenCalled = true
        if let error = mockError {
            throw error
        }
        return mockAccessToken
    }
    
    func refreshAccessToken() async throws {
        refreshAccessTokenCalled = true
        if let error = mockError {
            throw error
        }
        // Add delay to ensure refresh takes time
        try await Task.sleep(nanoseconds: 2_000_000) // 2ms
    }
}

class MockStringTargetRequester: TargetRequesterType {
    var requestCalled = false
    var mockResponse: TargetResponse<String>?
    var mockError: Error?
    
    func request<T: TargetType>(target: T) async throws -> TargetResponse<T.DataType> {
        requestCalled = true
        if let error = mockError {
            throw error
        }
        if let response = mockResponse as? TargetResponse<T.DataType> {
            return response
        }
        return TargetResponse<T.DataType>(response: nil, data: nil, statusCode: 200)
    }
}

private class MockAuthorizableTarget: TargetType, AccessTokenAuthorizationType {
    typealias DataType = String
    var scheme: String = "https"
    var host: String = "api.example.com"
    var path: String = "/test"
    var method: HTTPMethod = .get
    var parameters: [String: Any]?
    var body: HTTPBody?
    var headers: [String: String]?
    var authorizationType: AuthorizationType? = .bearer
}

private class MockFailingAuthorizableTarget: TargetType, AccessTokenAuthorizationType {
    typealias DataType = String
    var scheme: String = "https"
    var host: String = "api.example.com"
    var path: String = "/test"
    var method: HTTPMethod = .get
    var parameters: [String: Any]?
    var body: HTTPBody?
    var headers: [String: String]?
    var authorizationType: AuthorizationType? = .bearer
    
    func createRequest() throws -> URLRequest {
        throw ApiError.unknown
    }
}
