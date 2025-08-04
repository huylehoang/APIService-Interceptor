import Foundation
import Network

// Protocol to abstract network monitoring for testing
protocol NetworkMonitorType: AnyObject {
    var pathStatusUpdateHandler: ((NWPath.Status) -> Void)? { get set }
    var currentPathStatus: NWPath.Status { get }
    func start(queue: DispatchQueue)
    func cancel()
}

final class NetworkPathMonitor: NetworkMonitorType {
    var pathStatusUpdateHandler: ((NWPath.Status) -> Void)?

    var currentPathStatus: NWPath.Status {
        monitor.currentPath.status
    }

    private let monitor: NWPathMonitor

    init(monitor: NWPathMonitor = NWPathMonitor()) {
        self.monitor = monitor
        monitor.pathUpdateHandler = { [weak self] path in
            self?.pathStatusUpdateHandler?(path.status)
        }
    }

    func start(queue: DispatchQueue) {
        monitor.start(queue: queue)
    }

    func cancel() {
        monitor.cancel()
    }
}

// Protocol to abstract network connectivity waiting for testing
protocol NetworkConnectivityWaiterType {
    func waitForNetworkConnectivity() async throws
}

final class NetworkConnectivityWaiter: NetworkConnectivityWaiterType {
    private let monitor: NetworkMonitorType
    private let timeoutDuration: TimeInterval
    private let queue = DispatchQueue(label: "NetworkMonitorQueue")
    
    init(
        timeoutDuration: TimeInterval = 10,
        monitor: NetworkMonitorType = NetworkPathMonitor()
    ) {
        self.timeoutDuration = timeoutDuration
        self.monitor = monitor
    }
    
    deinit {
        monitor.cancel()
    }
    
    func waitForNetworkConnectivity() async throws {
        // Use withCheckedContinuation to wait until network is available
        typealias Continuation = CheckedContinuation<Void, Error>
        try await withCheckedThrowingContinuation { (continuation: Continuation) in
            // Check current network status first
            let currentPath = monitor.currentPathStatus
            if currentPath == .satisfied {
                // Network is already available, resume immediately
                continuation.resume()
                return
            }
            
            monitor.start(queue: queue)
            // Define a DispatchWorkItem for handling the timeout if network is unavailable
            let timeoutWorkItem = DispatchWorkItem { [weak self] in
                // Stop monitoring on timeout
                self?.monitor.pathStatusUpdateHandler = nil
                self?.monitor.cancel()
                continuation.resume(throwing: ApiError.networkRetryTimeout)
            }
            // Schedule the timeout work item to execute after the timeout duration
            queue.asyncAfter(deadline: .now() + timeoutDuration, execute: timeoutWorkItem)
            monitor.pathStatusUpdateHandler = { [weak self] status in
                if status == .satisfied {
                    self?.monitor.pathStatusUpdateHandler = nil
                    self?.monitor.cancel()
                    timeoutWorkItem.cancel() // Cancel the timeout work item
                    continuation.resume()
                }
            }
        }
    }
}

final class NetworkRetryInterceptor: InterceptorType {
    private let maxRetries: Int
    private let delayBetweenRetries: TimeInterval
    private let connectivityWaiter: NetworkConnectivityWaiterType

    init(
        maxRetries: Int = 1,
        delayBetweenRetries: TimeInterval = 1,
        connectivityWaiter: NetworkConnectivityWaiterType
    ) {
        self.maxRetries = maxRetries
        self.delayBetweenRetries = delayBetweenRetries
        self.connectivityWaiter = connectivityWaiter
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
        var lastError = error
        // Retry logic
        while attempts < maxRetries {
            attempts += 1
            do {
                // Wait for network connectivity
                try await connectivityWaiter.waitForNetworkConnectivity()
                // Wait before retrying (except for the first attempt)
                if attempts > 1 {
                    try await Task.sleep(nanoseconds: UInt64(delayBetweenRetries * 1_000_000_000))
                }
                // Attempt to execute the retry closure
                let retryResult = try await retryClosure()
                // If retry was successful, return the result
                return retryResult
            } catch {
                lastError = error
                // If we've exhausted all retries, return the last error
                if attempts >= maxRetries {
                    return .failure(lastError)
                }
                // Continue to next iteration for more retries
            }
        }
        // If we get here, all retries failed
        return .failure(lastError)
    }
}

private extension NetworkRetryInterceptor {
    func isNetworkError(_ error: Error) -> Bool {
        let nsError = error as NSError
        return nsError.domain == NSURLErrorDomain &&
        nsError.code == NSURLErrorNotConnectedToInternet
    }
}
