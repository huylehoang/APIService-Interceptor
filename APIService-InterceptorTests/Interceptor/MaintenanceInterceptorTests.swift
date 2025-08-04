import XCTest
@testable import APIService_Interceptor

final class MaintenanceInterceptorTests: XCTestCase {
    private var maintenanceInterceptor: MaintenanceInterceptor!
    private var mockIsMaintenanceClosure: MockIsMaintenanceClosure!
    private var mockTarget: MockTargetType!

    override func setUp() {
        super.setUp()
        mockIsMaintenanceClosure = MockIsMaintenanceClosure()
        maintenanceInterceptor = MaintenanceInterceptor(
            isMaintenanceClosure: mockIsMaintenanceClosure.closure
        )
        mockTarget = MockTargetType()
    }

    override func tearDown() {
        maintenanceInterceptor = nil
        mockIsMaintenanceClosure = nil
        mockTarget = nil
        super.tearDown()
    }

    func testInterceptTargetNotInMaintenance() async throws {
        mockIsMaintenanceClosure.mockIsMaintenance = false
        let result = try await maintenanceInterceptor.intercept(target: mockTarget)
        XCTAssertTrue(mockIsMaintenanceClosure.called)
        XCTAssertEqual(try! result.createRequest(), try! mockTarget.createRequest())
    }

    func testInterceptTargetInMaintenance() async {
        mockIsMaintenanceClosure.mockIsMaintenance = true
        do {
            _ = try await maintenanceInterceptor.intercept(target: mockTarget)
            XCTFail("Expected error to be thrown")
        } catch {
            XCTAssertTrue(mockIsMaintenanceClosure.called)
            XCTAssertEqual(error as? ApiError, ApiError.requestIsCancelled)
        }
    }
}

// MARK: - Mock Objects

private class MockIsMaintenanceClosure {
    var called = false
    var mockIsMaintenance = false

    var closure: () async -> Bool {
        return {
            self.called = true
            return self.mockIsMaintenance
        }
    }
}
