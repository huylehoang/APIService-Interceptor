import XCTest
@testable import APIService_Interceptor

final class TargetRequesterTests: XCTestCase {
    var targetRequester: TargetRequester!
    var mockHandlerProvider: MockTargetHandlerProvider!
    var mockTarget: MockCustomTarget!

    override func setUp() {
        super.setUp()
        mockHandlerProvider = MockTargetHandlerProvider()
        targetRequester = TargetRequester(handlerProvider: mockHandlerProvider)
        mockTarget = MockCustomTarget()
    }

    override func tearDown() {
        targetRequester = nil
        mockHandlerProvider = nil
        mockTarget = nil
        super.tearDown()
    }

    func testTargetRequesterInitialization() {
        let defaultRequester = TargetRequester()
        XCTAssertNotNil(defaultRequester)
        let customRequester = TargetRequester(handlerProvider: mockHandlerProvider)
        XCTAssertNotNil(customRequester)
    }

    func testTargetRequesterWithValidTarget() async throws {
        let expectedResponse = TargetResponse<CustomData>(
            response: CustomData(id: 1, name: "test"),
            data: Data(),
            statusCode: 200
        )
        mockHandlerProvider.mockHandler.expectedCustomResponse = expectedResponse
        let result = try await targetRequester.request(target: mockTarget)
        XCTAssertEqual(result.response?.id, expectedResponse.response?.id)
        XCTAssertEqual(result.response?.name, expectedResponse.response?.name)
        XCTAssertTrue(mockHandlerProvider.mockHandler.handleCalled)
    }
}
