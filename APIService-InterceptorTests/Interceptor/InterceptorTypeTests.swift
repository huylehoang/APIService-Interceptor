import XCTest
@testable import APIService_Interceptor

final class InterceptorTypeTests: XCTestCase {
    func testInterceptTargetDefaultImplementation() async throws {
        let interceptor = MockDefaultInterceptor()
        let target = MockTargetType()
        let result = try await interceptor.intercept(target: target)
        let actualRequest = try! result.createRequest()
        let expectedRequest = try! target.createRequest()
        XCTAssertEqual(actualRequest, expectedRequest)
    }
    
    func testInterceptResponseDefaultImplementation() async throws {
        let interceptor = MockDefaultInterceptor()
        let target = MockTargetType()
        let response = TargetResponse<String>(response: "test", data: nil, statusCode: 200)
        let result = try await interceptor.intercept(response: response, target: target)
        XCTAssertEqual(result.response, response.response)
        XCTAssertEqual(result.data, response.data)
        XCTAssertEqual(result.statusCode, response.statusCode)
    }
    
    func testInterceptResultDefaultImplementation() async {
        let interceptor = MockDefaultInterceptor()
        let target = MockTargetType()
        let result: Result<String, Error> = .success("test result")
        let interceptedResult = await interceptor.intercept(
            result: result,
            target: target,
            retryClosure: nil
        )
        switch interceptedResult {
        case .success(let value):
            XCTAssertEqual(value, "test result")
        case .failure:
            XCTFail("Expected success result")
        }
    }
}
