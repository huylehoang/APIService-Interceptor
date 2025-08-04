import XCTest
@testable import APIService_Interceptor

final class ApiKeyInterceptorTests: XCTestCase {
    private var apiKeyInterceptor: ApiKeyInterceptor!
    private var mockKeyClosure: MockKeyClosure!
    private var mockTarget: MockTargetType!
    private var mockApiKeyTarget: MockApiKeyTarget!
    
    override func setUp() {
        super.setUp()
        mockKeyClosure = MockKeyClosure()
        apiKeyInterceptor = ApiKeyInterceptor(keyClosure: mockKeyClosure.closure)
        mockTarget = MockTargetType()
        mockApiKeyTarget = MockApiKeyTarget()
    }
    
    override func tearDown() {
        apiKeyInterceptor = nil
        mockKeyClosure = nil
        mockTarget = nil
        mockApiKeyTarget = nil
        super.tearDown()
    }
    
    func testInterceptTargetNotApiKeyRequired() async throws {
        _ = try await apiKeyInterceptor.intercept(target: mockTarget)
        XCTAssertFalse(mockKeyClosure.called)
    }
    
    func testInterceptTargetApiKeyRequiredSuccess() async throws {
        let expectedKey = "test-api-key"
        mockKeyClosure.mockKey = expectedKey
        let result = try await apiKeyInterceptor.intercept(target: mockApiKeyTarget)
        XCTAssertTrue(mockKeyClosure.called)
        XCTAssertEqual(result.parameters?["key"] as? String, expectedKey)
    }
    
    func testInterceptTargetApiKeyRequiredThrowsError() async {
        let expectedError = ApiError.missingApiKey
        mockKeyClosure.mockError = expectedError
        do {
            _ = try await apiKeyInterceptor.intercept(target: mockApiKeyTarget)
            XCTFail("Expected error to be thrown")
        } catch {
            XCTAssertEqual(error as? ApiError, expectedError)
        }
    }
}

// MARK: - Mock Objects

private class MockKeyClosure {
    var called = false
    var mockKey: String?
    var mockError: Error?
    
    var closure: () async throws -> String {
        return {
            self.called = true
            if let error = self.mockError {
                throw error
            }
            return self.mockKey ?? "default-key"
        }
    }
}

private class MockApiKeyTarget: TargetType, ApiKeyRequiredType {
    typealias DataType = String
    var scheme: String = "https"
    var host: String = "api.example.com"
    var path: String = "/test"
    var method: HTTPMethod = .get
    var parameters: [String: Any]?
    var body: HTTPBody?
    var headers: [String: String]?
}
