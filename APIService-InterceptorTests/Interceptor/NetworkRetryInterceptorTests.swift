import XCTest
import Network
@testable import APIService_Interceptor

final class NetworkRetryInterceptorTests: XCTestCase {
    private var mockWaiter: MockNetworkConnectivityWaiter!
    private var interceptor: NetworkRetryInterceptor!

    override func setUp() {
        super.setUp()
        mockWaiter = MockNetworkConnectivityWaiter()
        interceptor = NetworkRetryInterceptor(
            maxRetries: 2,
            delayBetweenRetries: 0.1,
            connectivityWaiter: mockWaiter
        )
    }

    override func tearDown() {
        mockWaiter = nil
        interceptor = nil
        super.tearDown()
    }

    func testIntercept_WithSuccessResult_ReturnsOriginalResult() async {
        let successResult: Result<String, Error> = .success("test")
        let target = MockTargetType()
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
    }

    func testIntercept_WithNonNetworkError_ReturnsOriginalResult() async {
        let error = NSError(domain: "TestDomain", code: 100, userInfo: nil)
        let failureResult: Result<String, Error> = .failure(error)
        let target = MockTargetType()
        let result = await interceptor.intercept(
            result: failureResult,
            target: target,
            retryClosure: nil
        )
        switch (result, failureResult) {
        case (.failure(let error1), .failure(let error2)):
            XCTAssertEqual(error1.localizedDescription, error2.localizedDescription)
        default:
            XCTFail()
        }
    }

    func testIntercept_WithNetworkError_NoRetryClosure_ReturnsOriginalResult() async {
        let networkError = NSError(
            domain: NSURLErrorDomain,
            code: NSURLErrorNotConnectedToInternet,
            userInfo: nil
        )
        let failureResult: Result<String, Error> = .failure(networkError)
        let target = MockTargetType()
        let result = await interceptor.intercept(
            result: failureResult,
            target: target,
            retryClosure: nil
        )
        switch (result, failureResult) {
        case (.failure(let error1), .failure(let error2)):
            XCTAssertEqual(error1.localizedDescription, error2.localizedDescription)
        default:
            XCTFail()
        }
    }

    func testIntercept_WithNetworkError_RetrySucceeds_ReturnsSuccessResult() async {
        let networkError = NSError(
            domain: NSURLErrorDomain,
            code: NSURLErrorNotConnectedToInternet,
            userInfo: nil
        )
        let failureResult: Result<String, Error> = .failure(networkError)
        let target = MockTargetType()
        let successResult: Result<String, Error> = .success("retry success")
        var retryCallCount = 0
        let retryClosure: () async throws -> Result<String, Error> = {
            retryCallCount += 1
            return successResult
        }
        let result = await interceptor.intercept(
            result: failureResult,
            target: target,
            retryClosure: retryClosure
        )
        switch result {
        case .success(let reponse):
            // Then
            XCTAssertEqual(reponse, "retry success")
        default:
            XCTFail()
        }
        XCTAssertEqual(retryCallCount, 1)
    }

    func testIntercept_WithNetworkError_AllRetriesFail_ReturnsLastError() async {
        let networkError = NSError(
            domain: NSURLErrorDomain,
            code: NSURLErrorNotConnectedToInternet,
            userInfo: nil
        )
        let failureResult: Result<String, Error> = .failure(networkError)
        let target = MockTargetType()
        var retryCallCount = 0
        let retryClosure: () async throws -> Result<String, Error> = {
            retryCallCount += 1
            return .failure(ApiError.message("retry error"))
        }
        let result = await interceptor.intercept(
            result: failureResult,
            target: target,
            retryClosure: retryClosure
        )
        switch result {
        case .failure(let error):
            XCTAssertEqual(error.localizedDescription, "retry error")
        default:
            XCTFail()
        }
        XCTAssertEqual(retryCallCount, 1)
    }

    func testIntercept_WithNetworkError_ConnectivityWaiterThrows_ReturnsError() async {
        let networkError = NSError(
            domain: NSURLErrorDomain,
            code: NSURLErrorNotConnectedToInternet,
            userInfo: nil
        )
        let failureResult: Result<String, Error> = .failure(networkError)
        let target = MockTargetType()

        let failingWaiter = MockNetworkConnectivityWaiter(shouldSucceed: false)
        let failingInterceptor = NetworkRetryInterceptor(
            maxRetries: 1,
            connectivityWaiter: failingWaiter
        )

        let retryClosure: () async throws -> Result<String, Error> = {
            return .success("should not reach here")
        }

        let result = await failingInterceptor.intercept(
            result: failureResult,
            target: target,
            retryClosure: retryClosure
        )

        switch result {
        case .failure(let error):
            XCTAssertEqual(
                error.localizedDescription,
                ApiError.networkRetryTimeout.localizedDescription
            )
        default:
            XCTFail()
        }
    }

    func testIntercept_WithNetworkError_RetryClosureThrows_ReturnsError() async {
        let networkError = NSError(
            domain: NSURLErrorDomain,
            code: NSURLErrorNotConnectedToInternet,
            userInfo: nil
        )
        let failureResult: Result<String, Error> = .failure(networkError)
        let target = MockTargetType()
        let retryError = NSError(domain: "RetryError", code: 500, userInfo: nil)

        let retryClosure: () async throws -> Result<String, Error> = {
            throw retryError
        }
        let result = await interceptor.intercept(
            result: failureResult,
            target: target,
            retryClosure: retryClosure
        )
        switch result {
        case .failure(let error):
            XCTAssertEqual(error.localizedDescription, retryError.localizedDescription)
        default:
            XCTFail()
        }
    }

    func testIntercept_WithNetworkError_ZeroMaxRetries_ReturnsOriginalResult() async {
        let networkError = NSError(
            domain: NSURLErrorDomain,
            code: NSURLErrorNotConnectedToInternet,
            userInfo: nil
        )
        let failureResult: Result<String, Error> = .failure(networkError)
        let target = MockTargetType()
        let zeroRetryInterceptor = NetworkRetryInterceptor(
            maxRetries: 0,
            connectivityWaiter: mockWaiter
        )
        let retryClosure: () async throws -> Result<String, Error> = {
            return .success("should not reach here")
        }
        let result = await zeroRetryInterceptor.intercept(
            result: failureResult,
            target: target,
            retryClosure: retryClosure
        )
        switch (result, failureResult) {
        case (.failure(let error1), .failure(let error2)):
            XCTAssertEqual(error1.localizedDescription, error2.localizedDescription)
        default:
            XCTFail()
        }
    }

    func testIntercept_WithNetworkError_OneMaxRetry_RetryFails_ReturnsError() async {
        let networkError = NSError(
            domain: NSURLErrorDomain,
            code: NSURLErrorNotConnectedToInternet,
            userInfo: nil
        )
        let failureResult: Result<String, Error> = .failure(networkError)
        let target = MockTargetType()
        let retryError = NSError(domain: "RetryError", code: 500, userInfo: nil)

        let oneRetryInterceptor = NetworkRetryInterceptor(
            maxRetries: 1,
            connectivityWaiter: mockWaiter
        )
        var retryCallCount = 0
        let retryClosure: () async throws -> Result<String, Error> = {
            retryCallCount += 1
            return .failure(retryError)
        }
        let result = await oneRetryInterceptor.intercept(
            result: failureResult,
            target: target,
            retryClosure: retryClosure
        )
        switch result {
        case .failure(let error):
            XCTAssertEqual(error.localizedDescription, retryError.localizedDescription)
        default:
            XCTFail()
        }
        XCTAssertEqual(retryCallCount, 1)
    }
}

// MARK: - Mock Objects

private class MockNetworkConnectivityWaiter: NetworkConnectivityWaiterType {
    private let shouldSucceed: Bool
    private let delay: TimeInterval

    init(shouldSucceed: Bool = true, delay: TimeInterval = 0) {
        self.shouldSucceed = shouldSucceed
        self.delay = delay
    }

    func waitForNetworkConnectivity() async throws {
        if delay > 0 {
            try await Task.sleep(nanoseconds: UInt64(delay * 1_000_000_000))
        }
        if shouldSucceed {
            return
        } else {
            throw ApiError.networkRetryTimeout
        }
    }
}
