import XCTest
import Network
@testable import APIService_Interceptor

@MainActor
final class NetworkConnectivityWaiterTests: XCTestCase {
    private var mockMonitor: MockNetworkMonitor!
    private var waiter: NetworkConnectivityWaiter!
    
    override func setUp() {
        super.setUp()
        mockMonitor = MockNetworkMonitor()
        waiter = NetworkConnectivityWaiter(
            timeoutDuration: 0.3,
            monitor: mockMonitor
        )
    }
    
    override func tearDown() {
        mockMonitor = nil
        waiter = nil
        super.tearDown()
    }
    
    func testWaitForNetworkConnectivity_NetworkAlreadyAvailable_ResumesImmediately() async throws {
        mockMonitor.currentPathStatus = .satisfied
        try await waiter.waitForNetworkConnectivity()
        XCTAssertFalse(mockMonitor.startCalled)
        XCTAssertFalse(mockMonitor.cancelCalled)
    }
    
    func testWaitForNetworkConnectivity_NetworkBecomesAvailable_ResumesSuccessfully() async throws {
        mockMonitor.currentPathStatus = .unsatisfied
        let expectation = XCTestExpectation(description: "Network becomes available")
        Task {
            try await waiter.waitForNetworkConnectivity()
            expectation.fulfill()
        }
        // Simulate network becoming available after a short delay
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) { [weak self] in
            self?.mockMonitor.simulateNetworkStatusChange(.satisfied)
        }
        await fulfillment(of: [expectation], timeout: 1.0)
        XCTAssertTrue(mockMonitor.startCalled)
        XCTAssertTrue(mockMonitor.cancelCalled)
    }
    
    func testWaitForNetworkConnectivity_NetworkRemainsUnavailable_ThrowsTimeoutError()
    async throws {
        mockMonitor.currentPathStatus = .unsatisfied
        do {
            try await waiter.waitForNetworkConnectivity()
            XCTFail("Expected timeout error")
        } catch {
            XCTAssertEqual(
                error.localizedDescription,
                ApiError.networkRetryTimeout.localizedDescription
            )
        }
        XCTAssertTrue(mockMonitor.startCalled)
        XCTAssertTrue(mockMonitor.cancelCalled)
    }
    
    func testWaitForNetworkConnectivity_NetworkStatusChangesMultipleTimes_ResumesOnFirstSatisfied()
    async throws {
        mockMonitor.currentPathStatus = .unsatisfied
        let expectation = XCTestExpectation(description: "Network becomes available")
        Task {
            try await waiter.waitForNetworkConnectivity()
            expectation.fulfill()
        }
        // Simulate multiple status changes
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.02) { [weak self] in
            self?.mockMonitor.simulateNetworkStatusChange(.unsatisfied)
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.04) { [weak self] in
            self?.mockMonitor.simulateNetworkStatusChange(.satisfied)
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.06) { [weak self] in
            self?.mockMonitor.simulateNetworkStatusChange(.unsatisfied)
        }
        await fulfillment(of: [expectation], timeout: 1.0)
        XCTAssertTrue(mockMonitor.startCalled)
        XCTAssertTrue(mockMonitor.cancelCalled)
    }
    
    func testWaitForNetworkConnectivity_Deinit_CancelsMonitor() async throws {
        XCTAssertFalse(mockMonitor.cancelCalled)
        waiter = nil
        XCTAssertTrue(mockMonitor.cancelCalled)
    }
}

// MARK: - Mock Objects

private class MockNetworkMonitor: NetworkMonitorType {
    var startCalled = false
    var cancelCalled = false
    var currentPathStatus: NWPath.Status = .unsatisfied
    var pathStatusUpdateHandler: ((NWPath.Status) -> Void)?
    
    func start(queue: DispatchQueue) {
        startCalled = true
    }
    
    func cancel() {
        cancelCalled = true
    }
    
    func simulateNetworkStatusChange(_ status: NWPath.Status) {
        currentPathStatus = status
        pathStatusUpdateHandler?(status)
    }
} 
