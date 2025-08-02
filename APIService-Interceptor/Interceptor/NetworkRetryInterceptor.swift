import Foundation
import Network

// Protocol to abstract network monitoring for testing
protocol NetworkMonitorType: AnyObject {
    func start(queue: DispatchQueue)
    func cancel()
    var pathUpdateHandler: (@Sendable (NWPath) -> Void)? { get set }
}

extension NWPathMonitor: NetworkMonitorType {}

final class NetworkRetryInterceptor: InterceptorType {
    private let maxRetries: Int
    private let delayBetweenRetries: TimeInterval
    private let timeoutDuration: TimeInterval
    private let monitor: NetworkMonitorType
    private let queue = DispatchQueue(label: "NetworkMonitorQueue")

    init(
        maxRetries: Int = 1,
        delayBetweenRetries: TimeInterval = 1,
        timeoutDuration: TimeInterval = 10,
        monitor: NetworkMonitorType = NWPathMonitor()
    ) {
        self.maxRetries = maxRetries
        self.delayBetweenRetries = delayBetweenRetries
        self.timeoutDuration = timeoutDuration
        self.monitor = monitor
    }

    deinit {
        monitor.cancel()
    }

    func intercept<T: TargetType>(
        result: Result<T.DataType, Error>,
        target: T,
        retryClosure: (() async throws -> Result<T.DataType, Error>)?
    ) async -> Result<T.DataType, Error> {
        guard let retryClosure, case .failure(let error) = result, isNetworkError(error) else {
            // If there's no retry closure or it's not a network error, return the original result
            return result
        }
        var attempts = 0
        // Retry logic
        while attempts < maxRetries {
            attempts += 1
            do {
                // Wait for network connectivity
                try await waitForNetworkConnectivity()
                // Wait before retrying
                try await Task.sleep(nanoseconds: UInt64(delayBetweenRetries * 1_000_000_000))
                // Attempt to execute the retry closure
                return try await retryClosure()
            } catch {
                // Do not log the error; continue to the next retry attempt
                if attempts >= maxRetries {
                    // Return the failure only after all retries are exhausted
                    return .failure(error)
                }
            }
        }
        // If all retries failed, return the original result
        return result
    }
}

private extension NetworkRetryInterceptor {
    func isNetworkError(_ error: Error) -> Bool {
        let nsError = error as NSError
        return nsError.domain == NSURLErrorDomain &&
        nsError.code == NSURLErrorNotConnectedToInternet
    }

    func waitForNetworkConnectivity() async throws {
        // Use withCheckedContinuation to wait until network is available
        typealias Continuation = CheckedContinuation<Void, Error>
        try await withCheckedThrowingContinuation { (continuation: Continuation) in
            monitor.start(queue: queue)
            // Define a DispatchWorkItem for handling the timeout if network is unavailable
            let timeoutWorkItem = DispatchWorkItem { [weak self] in
                // Stop monitoring on timeout
                self?.monitor.pathUpdateHandler = nil
                self?.monitor.cancel()
                continuation.resume(throwing: ApiError.networkRetryTimeout)
            }
            // Schedule the timeout work item to execute after the timeout duration
            queue.asyncAfter(deadline: .now() + timeoutDuration, execute: timeoutWorkItem)
            monitor.pathUpdateHandler = { [weak self] path in
                if path.status == .satisfied {
                    self?.monitor.pathUpdateHandler = nil
                    self?.monitor.cancel()
                    timeoutWorkItem.cancel() // Cancel the timeout work item
                    continuation.resume()
                }
            }
        }
    }
}
