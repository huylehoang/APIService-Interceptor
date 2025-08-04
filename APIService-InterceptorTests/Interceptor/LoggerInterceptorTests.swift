import XCTest
@testable import APIService_Interceptor

final class LoggerInterceptorTests: XCTestCase {
    
    private var mockLogClosure: MockLogClosure!
    private var interceptor: LoggerInterceptor!
    
    override func setUp() {
        super.setUp()
        mockLogClosure = MockLogClosure()
        interceptor = LoggerInterceptor(logClosure: mockLogClosure.log)
    }
    
    override func tearDown() {
        mockLogClosure = nil
        interceptor = nil
        super.tearDown()
    }
    
    func testInterceptTarget_LogsTargetInformation() async throws {
        var target = MockTargetType()
        target.method = .get
        target.path = "/test"
        let result = try await interceptor.intercept(target: target)
        XCTAssertEqual(result.method, target.method)
        XCTAssertEqual(result.path, target.path)
        XCTAssertEqual(mockLogClosure.loggedMessages.count, 1)
        let loggedMessage = mockLogClosure.loggedMessages.first!
        XCTAssertTrue(loggedMessage.contains("MockTargetType"))
        XCTAssertTrue(loggedMessage.contains("GET"))
        XCTAssertTrue(loggedMessage.contains("/test"))
    }
    
    func testInterceptTarget_WithParameters_LogsParameters() async throws {
        var target = MockTargetType()
        target.parameters = ["key": "value"]
        let result = try await interceptor.intercept(target: target)
        XCTAssertEqual(result.parameters?["key"] as? String, "value")
        XCTAssertEqual(mockLogClosure.loggedMessages.count, 1)
        let loggedMessage = mockLogClosure.loggedMessages.first!
        XCTAssertTrue(loggedMessage.contains("Parameters:"))
        XCTAssertTrue(loggedMessage.contains("key"))
        XCTAssertTrue(loggedMessage.contains("value"))
    }
    
    func testInterceptTarget_WithHeaders_LogsHeaders() async throws {
        var target = MockTargetType()
        target.headers = ["Content-Type": "application/json"]
        let result = try await interceptor.intercept(target: target)
        XCTAssertEqual(result.headers, target.headers)
        XCTAssertEqual(mockLogClosure.loggedMessages.count, 1)
        let loggedMessage = mockLogClosure.loggedMessages.first!
        XCTAssertTrue(loggedMessage.contains("Headers:"))
        XCTAssertTrue(loggedMessage.contains("Content-Type"))
        XCTAssertTrue(loggedMessage.contains("application/json"))
    }
    
    func testInterceptTarget_WithBody_LogsBody() async throws {
        var target = MockTargetType()
        target.body = .parameters(["test": "data"])
        let result = try await interceptor.intercept(target: target)
        XCTAssertEqual(result.body?.data, target.body?.data)
        XCTAssertEqual(mockLogClosure.loggedMessages.count, 1)
        let loggedMessage = mockLogClosure.loggedMessages.first!
        XCTAssertTrue(loggedMessage.contains("HTTP Body:"))
        XCTAssertTrue(loggedMessage.contains("test"))
        XCTAssertTrue(loggedMessage.contains("data"))
    }
    
    func testInterceptTarget_WithEncryptedBody_LogsEncrypted() async throws {
        var target = MockEncryptedTargetType()
        target.body = .data("encrypted".data(using: .utf8)!)
        let result = try await interceptor.intercept(target: target)
        XCTAssertEqual(result.body?.data, target.body?.data)
        XCTAssertEqual(mockLogClosure.loggedMessages.count, 1)
        let loggedMessage = mockLogClosure.loggedMessages.first!
        XCTAssertTrue(loggedMessage.contains("HTTP Body: Encrypted"))
    }
    
    func testInterceptTarget_WithoutBody_LogsNone() async throws {
        var target = MockTargetType()
        target.body = nil
        let result = try await interceptor.intercept(target: target)
        XCTAssertNil(result.body)
        XCTAssertEqual(mockLogClosure.loggedMessages.count, 1)
        let loggedMessage = mockLogClosure.loggedMessages.first!
        XCTAssertTrue(loggedMessage.contains("Body: None"))
    }
    
    func testInterceptResponse_LogsResponseInformation() async throws {
        let target = MockTargetType()
        let response = TargetResponse<String>(
            response: "test response",
            data: "test data".data(using: .utf8),
            statusCode: 200
        )
        let result = try await interceptor.intercept(response: response, target: target)
        XCTAssertEqual(result.response, response.response)
        XCTAssertEqual(result.data, response.data)
        XCTAssertEqual(result.statusCode, response.statusCode)
        XCTAssertEqual(mockLogClosure.loggedMessages.count, 1)
        let loggedMessage = mockLogClosure.loggedMessages.first!
        XCTAssertTrue(loggedMessage.contains("MockTargetType"))
        XCTAssertTrue(loggedMessage.contains("StatusCode: 200"))
        XCTAssertTrue(loggedMessage.contains("Data:"))
    }
    
    func testInterceptResponse_WithoutData_LogsNone() async throws {
        let target = MockTargetType()
        let response = TargetResponse<String>(
            response: nil,
            data: nil,
            statusCode: 404
        )
        let result = try await interceptor.intercept(response: response, target: target)
        XCTAssertNil(result.response)
        XCTAssertNil(result.data)
        XCTAssertEqual(result.statusCode, response.statusCode)
        XCTAssertEqual(mockLogClosure.loggedMessages.count, 1)
        let loggedMessage = mockLogClosure.loggedMessages.first!
        XCTAssertTrue(loggedMessage.contains("Data: None"))
        XCTAssertTrue(loggedMessage.contains("Response: None"))
    }
    
    func testInterceptResult_Success_LogsSuccessInformation() async {
        let target = MockTargetType()
        let successResult: Result<String, Error> = .success("test data")
        let result = await interceptor.intercept(
            result: successResult,
            target: target,
            retryClosure: nil
        )
        switch (result, successResult) {
        case (.success(let response1), .success(let response2)):
            XCTAssertEqual(response1, response2)
        default:
            XCTFail()
        }
        XCTAssertEqual(mockLogClosure.loggedMessages.count, 1)
        let loggedMessage = mockLogClosure.loggedMessages.first!
        XCTAssertTrue(loggedMessage.contains("MockTargetType"))
        XCTAssertTrue(loggedMessage.contains("Result Success Debug"))
        XCTAssertTrue(loggedMessage.contains("Data: test data"))
    }
    
    func testInterceptResult_Failure_LogsErrorInformation() async {
        let target = MockTargetType()
        let failureResult: Result<String, Error> = .failure(ApiError.unknown)
        let result = await interceptor.intercept(
            result: failureResult,
            target: target,
            retryClosure: nil
        )
        switch result {
        case .failure(let error1):
            XCTAssertEqual(error1.localizedDescription, ApiError.unknown.localizedDescription)
        default:
            XCTFail()
        }
        XCTAssertEqual(mockLogClosure.loggedMessages.count, 1)
        let loggedMessage = mockLogClosure.loggedMessages.first!
        XCTAssertTrue(loggedMessage.contains("MockTargetType"))
        XCTAssertTrue(loggedMessage.contains("Result Error Debug"))
        XCTAssertTrue(loggedMessage.contains("Something Went Wrong!!!"))
    }
}

// MARK: - Mock Objects

private class MockLogClosure {
    var loggedMessages: [String] = []
    
    func log(_ message: String) {
        loggedMessages.append(message)
    }
}
