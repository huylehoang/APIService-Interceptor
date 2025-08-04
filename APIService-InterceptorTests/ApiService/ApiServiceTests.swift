import XCTest
@testable import APIService_Interceptor

final class ApiServiceTests: XCTestCase {
    private var apiService: ApiService!
    private var mockRequester: MockTargetRequester!
    private var mockInterceptorPipeline: MockInterceptorPipeline!
    private var mockTarget: MockTargetType!

    override func setUp() {
        super.setUp()
        apiService = ApiService.shared
        mockRequester = MockTargetRequester()
        mockInterceptorPipeline = MockInterceptorPipeline()
        mockTarget = MockTargetType()
    }

    override func tearDown() {
        apiService = nil
        mockRequester = nil
        mockInterceptorPipeline = nil
        mockTarget = nil
        super.tearDown()
    }

    func testRequestSuccess() async {
        apiService.set(requester: mockRequester)
        apiService.set(interceptorPipeline: mockInterceptorPipeline)
        let expectedResponse = "test response"
        mockRequester.mockResponse = TargetResponse(
            response: expectedResponse,
            data: nil,
            statusCode: 200
        )
        let result = await apiService.request(target: mockTarget)
        switch result {
        case .success(let response):
            XCTAssertEqual(response, expectedResponse)
        case .failure:
            XCTFail("Expected success result")
        }
        XCTAssertTrue(mockInterceptorPipeline.interceptTargetCalled)
        XCTAssertTrue(mockInterceptorPipeline.interceptResponseCalled)
        XCTAssertTrue(mockInterceptorPipeline.interceptResultCalled)
    }

    func testRequestNoDataFound() async {
        apiService.set(requester: mockRequester)
        apiService.set(interceptorPipeline: mockInterceptorPipeline)
        mockRequester.mockResponse = TargetResponse<String>(
            response: nil,
            data: nil,
            statusCode: 200
        )
        let result = await apiService.request(target: mockTarget)
        switch result {
        case .success:
            XCTFail("Expected failure result")
        case .failure(let error):
            XCTAssertEqual(error as? ApiError, ApiError.noDataFound)
        }
        XCTAssertTrue(mockInterceptorPipeline.interceptTargetCalled)
        XCTAssertTrue(mockInterceptorPipeline.interceptResponseCalled)
        XCTAssertTrue(mockInterceptorPipeline.interceptResultCalled)
    }

    func testRequestRequesterThrowsError() async {
        apiService.set(requester: mockRequester)
        apiService.set(interceptorPipeline: mockInterceptorPipeline)
        let expectedError = ApiError.invalidURL
        mockRequester.mockError = expectedError
        let result = await apiService.request(target: mockTarget)
        switch result {
        case .success:
            XCTFail("Expected failure result")
        case .failure(let error):
            XCTAssertEqual(error as? ApiError, expectedError)
        }
        XCTAssertTrue(mockInterceptorPipeline.interceptTargetCalled)
        XCTAssertFalse(mockInterceptorPipeline.interceptResponseCalled)
        XCTAssertTrue(mockInterceptorPipeline.interceptResultCalled)
    }

    func testRetryRequestSuccess() async {
        apiService.set(requester: mockRequester)
        apiService.set(interceptorPipeline: mockInterceptorPipeline)
        let expectedResponse = "retry response"
        mockRequester.mockResponse = TargetResponse(
            response: expectedResponse,
            data: nil,
            statusCode: 200
        )
        mockInterceptorPipeline.shouldCallRetryClosure = true
        
        let result = await apiService.request(target: mockTarget)
        
        XCTAssertTrue(mockInterceptorPipeline.retryClosureCalled)
        switch result {
        case .success(let response):
            XCTAssertEqual(response, expectedResponse)
        case .failure:
            XCTFail("Expected success result")
        }
    }

    func testRetryRequestNoDataFound() async {
        apiService.set(requester: mockRequester)
        apiService.set(interceptorPipeline: mockInterceptorPipeline)
        mockRequester.mockResponse = TargetResponse<String>(
            response: nil,
            data: nil,
            statusCode: 200
        )
        mockInterceptorPipeline.shouldCallRetryClosure = true
        
        let result = await apiService.request(target: mockTarget)
        
        XCTAssertTrue(mockInterceptorPipeline.retryClosureCalled)
        switch result {
        case .success:
            XCTFail("Expected failure result")
        case .failure(let error):
            XCTAssertEqual(error as? ApiError, ApiError.noDataFound)
        }
    }

    func testRetryRequestThrowsError() async {
        apiService.set(requester: mockRequester)
        apiService.set(interceptorPipeline: mockInterceptorPipeline)
        let expectedError = ApiError.networkRetryTimeout
        mockRequester.mockError = expectedError
        mockInterceptorPipeline.shouldCallRetryClosure = true
        
        let result = await apiService.request(target: mockTarget)
        
        XCTAssertTrue(mockInterceptorPipeline.retryClosureCalled)
        switch result {
        case .success:
            XCTFail("Expected failure result")
        case .failure(let error):
            XCTAssertEqual(error as? ApiError, expectedError)
        }
    }
}

// MARK: - Mock Objects

private class MockTargetRequester: TargetRequesterType {
    var mockResponse: TargetResponse<String>?
    var mockError: Error?

    func request<T: TargetType>(target: T) async throws -> TargetResponse<T.DataType> {
        if let error = mockError {
            throw error
        }
        if let response = mockResponse as? TargetResponse<T.DataType> {
            return response
        }
        throw ApiError.unknown
    }
}

private class MockInterceptorPipeline: InterceptorType {
    var interceptTargetCalled = false
    var interceptResponseCalled = false
    var interceptResultCalled = false
    var shouldCallRetryClosure = false
    var retryClosureCalled = false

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
        
        if shouldCallRetryClosure, let retryClosure = retryClosure {
            retryClosureCalled = true
            do {
                return try await retryClosure()
            } catch {
                return .failure(error)
            }
        }
        
        return result
    }
}
