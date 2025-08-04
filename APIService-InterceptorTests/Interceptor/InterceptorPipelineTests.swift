import XCTest
@testable import APIService_Interceptor

final class InterceptorPipelineTests: XCTestCase {

    private var interceptorPipeline: InterceptorPipeline!
    private var mockInterceptor1: MockInterceptorType1!
    private var mockInterceptor2: MockInterceptorType2!
    private var mockTarget: MockTargetType!

    override func setUp() {
        super.setUp()
        interceptorPipeline = InterceptorPipeline()
        mockInterceptor1 = MockInterceptorType1()
        mockInterceptor2 = MockInterceptorType2()
        mockTarget = MockTargetType()
    }

    override func tearDown() {
        interceptorPipeline = nil
        mockInterceptor1 = nil
        mockInterceptor2 = nil
        mockTarget = nil
        super.tearDown()
    }

    func testAddInterceptor() async throws {
        interceptorPipeline.add(interceptor: mockInterceptor1)
        let result = try! await interceptorPipeline.intercept(target: mockTarget)
        XCTAssertTrue(mockInterceptor1.interceptTargetCalled)
        XCTAssertEqual(try! result.createRequest(), try! mockTarget.createRequest())
    }

    func testAddInterceptors() async throws {
        interceptorPipeline.add(interceptors: [mockInterceptor1, mockInterceptor2])
        let result = try! await interceptorPipeline.intercept(target: mockTarget)
        XCTAssertTrue(mockInterceptor1.interceptTargetCalled)
        XCTAssertTrue(mockInterceptor2.interceptTargetCalled)
        XCTAssertEqual(try! result.createRequest(), try! mockTarget.createRequest())
    }

    func testAddDuplicateInterceptor() async throws {
        interceptorPipeline.add(interceptor: mockInterceptor1)
        interceptorPipeline.add(interceptor: mockInterceptor1)
        let result = try! await interceptorPipeline.intercept(target: mockTarget)
        XCTAssertTrue(mockInterceptor1.interceptTargetCalled)
        XCTAssertEqual(try! result.createRequest(), try! mockTarget.createRequest())
    }

    func testInterceptTarget() async throws {
        interceptorPipeline.add(interceptors: [mockInterceptor1, mockInterceptor2])
        let result = try await interceptorPipeline.intercept(target: mockTarget)
        XCTAssertTrue(mockInterceptor1.interceptTargetCalled)
        XCTAssertTrue(mockInterceptor2.interceptTargetCalled)
        XCTAssertEqual(try! result.createRequest(), try! mockTarget.createRequest())
    }

    func testInterceptResponse() async throws {
        let response = TargetResponse<String>(response: "test", data: nil, statusCode: 200)
        interceptorPipeline.add(interceptors: [mockInterceptor1, mockInterceptor2])
        let result = try await interceptorPipeline.intercept(response: response, target: mockTarget)
        XCTAssertTrue(mockInterceptor1.interceptResponseCalled)
        XCTAssertTrue(mockInterceptor2.interceptResponseCalled)
        XCTAssertEqual(result.response, response.response)
    }

    func testInterceptResult() async {
        let result = Result<String, Error>.success("test")
        interceptorPipeline.add(interceptors: [mockInterceptor1, mockInterceptor2])
        let finalResult = await interceptorPipeline.intercept(
            result: result,
            target: mockTarget,
            retryClosure: nil
        )
        XCTAssertTrue(mockInterceptor1.interceptResultCalled)
        XCTAssertTrue(mockInterceptor2.interceptResultCalled)
        switch (result, finalResult) {
        case (.success(let response1), .success(let response2)):
            XCTAssertEqual(response1, response2)
        default:
            XCTFail()
        }
    }

    func testInterceptResultWithRetryClosure() async {
        let result = Result<String, Error>.success("test")
        interceptorPipeline.add(interceptors: [mockInterceptor1, mockInterceptor2])
        let finalResult = await interceptorPipeline.intercept(
            result: result,
            target: mockTarget,
            retryClosure: { .success("retry") }
        )
        XCTAssertTrue(mockInterceptor1.interceptResultCalled)
        XCTAssertTrue(mockInterceptor2.interceptResultCalled)
        switch (result, finalResult) {
        case (.success(let response1), .success(let response2)):
            XCTAssertEqual(response1, response2)
        default:
            XCTFail()
        }
    }
}

// MARK: - Mock Objects

private class MockInterceptorType1: InterceptorType {
    var interceptTargetCalled = false
    var interceptResponseCalled = false
    var interceptResultCalled = false

    func intercept<T: TargetType>(target: T) async throws -> T {
        interceptTargetCalled = true
        return target
    }

    func intercept<T: TargetType>(
        response: TargetResponse<T.DataType>,
        target: T
    ) async throws -> TargetResponse<T.DataType> {
        interceptResponseCalled = true
        return response
    }

    func intercept<T: TargetType>(
        result: Result<T.DataType, Error>,
        target: T,
        retryClosure: (() async throws -> Result<T.DataType, Error>)?
    ) async -> Result<T.DataType, Error> {
        interceptResultCalled = true
        return result
    }
}

private class MockInterceptorType2: InterceptorType {
    var interceptTargetCalled = false
    var interceptResponseCalled = false
    var interceptResultCalled = false

    func intercept<T: TargetType>(target: T) async throws -> T {
        interceptTargetCalled = true
        return target
    }

    func intercept<T: TargetType>(
        response: TargetResponse<T.DataType>,
        target: T
    ) async throws -> TargetResponse<T.DataType> {
        interceptResponseCalled = true
        return response
    }

    func intercept<T: TargetType>(
        result: Result<T.DataType, Error>,
        target: T,
        retryClosure: (() async throws -> Result<T.DataType, Error>)?
    ) async -> Result<T.DataType, Error> {
        interceptResultCalled = true
        return result
    }
}
