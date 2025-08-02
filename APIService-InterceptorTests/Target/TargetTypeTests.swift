import XCTest
@testable import APIService_Interceptor

final class TargetTypeTests: XCTestCase {
    var mockTarget: MockTargetType!

    override func setUp() {
        super.setUp()
        mockTarget = MockTargetType()
    }

    override func tearDown() {
        mockTarget = nil
        super.tearDown()
    }

    func testDefaultScheme() {
        XCTAssertEqual(MockTargetType.defaultScheme(), "https")
    }

    func testDefaultHost() {
        XCTAssertEqual(MockTargetType.defaultHost(), Config.domain)
    }

    func testDefaultPath() {
        XCTAssertEqual(MockTargetType.defaultPath(), "")
    }

    func testDefaultMethod() {
        XCTAssertEqual(MockTargetType.defaultMethod(), .get)
    }

    func testDefaultParameters() {
        XCTAssertNil(MockTargetType.defaultParameters())
    }

    func testDefaultBody() {
        XCTAssertNil(MockTargetType.defaultBody())
    }

    func testDefaultHeaders() {
        XCTAssertNil(MockTargetType.defaultHeaders())
    }

    func testCreateRequestWithValidURL() throws {
        mockTarget.scheme = "https"
        mockTarget.host = "api.example.com"
        mockTarget.path = "/test"
        mockTarget.method = .get
        let request = try mockTarget.createRequest()
        XCTAssertEqual(request.url?.absoluteString, "https://api.example.com/test")
        XCTAssertEqual(request.httpMethod, "GET")
        XCTAssertEqual(request.cachePolicy, .reloadIgnoringLocalCacheData)
    }

    func testCreateRequestWithParameters() throws {
        mockTarget.scheme = "https"
        mockTarget.host = "api.example.com"
        mockTarget.path = "/test"
        mockTarget.parameters = ["key1": "value1"]
        let request = try mockTarget.createRequest()
        XCTAssertEqual(
            request.url?.absoluteString,
            "https://api.example.com/test?key1=value1"
        )
    }

    func testCreateRequestWithInvalidURL() {
        mockTarget.path = "test"
        XCTAssertThrowsError(try mockTarget.createRequest()) { error in
            XCTAssertEqual(error as? ApiError, .invalidURL)
        }
    }

    func testCreateRequestWithBodyParameters() throws {
        mockTarget.scheme = "https"
        mockTarget.host = "api.example.com"
        mockTarget.path = "/test"
        mockTarget.method = .post
        mockTarget.body = .parameters(["name": "test", "age": 25])
        let request = try mockTarget.createRequest()
        XCTAssertNotNil(request.httpBody)
        XCTAssertEqual(request.value(forHTTPHeaderField: "Content-Type"), "application/json")
    }

    func testCreateRequestWithBodyData() throws {
        let testData = "test data".data(using: .utf8)!
        mockTarget.scheme = "https"
        mockTarget.host = "api.example.com"
        mockTarget.path = "/test"
        mockTarget.method = .post
        mockTarget.body = .data(testData, contentType: "text/plain")
        let request = try mockTarget.createRequest()
        XCTAssertEqual(request.httpBody, testData)
        XCTAssertEqual(request.value(forHTTPHeaderField: "Content-Type"), "text/plain")
    }

    func testCreateRequestWithHeaders() throws {
        mockTarget.scheme = "https"
        mockTarget.host = "api.example.com"
        mockTarget.path = "/test"
        mockTarget.headers = ["Authorization": "Bearer token", "Accept": "application/json"]
        let request = try mockTarget.createRequest()
        XCTAssertEqual(request.value(forHTTPHeaderField: "Authorization"), "Bearer token")
        XCTAssertEqual(request.value(forHTTPHeaderField: "Accept"), "application/json")
    }

    func testSetValueForHeaderField() {
        mockTarget.setValue("Bearer token", forHeaderField: "Authorization")
        XCTAssertEqual(mockTarget.headers?["Authorization"], "Bearer token")
    }

    func testSetValueForHeaderFieldWhenHeadersIsNil() {
        mockTarget.headers = nil
        mockTarget.setValue("Bearer token", forHeaderField: "Authorization")
        XCTAssertEqual(mockTarget.headers?["Authorization"], "Bearer token")
    }

    func testSetValueForParameterField() {
        mockTarget.setValue("value1", forParameterField: "key1")
        XCTAssertEqual(mockTarget.parameters?["key1"] as? String, "value1")
    }

    func testSetValueForParameterFieldWhenParametersIsNil() {
        mockTarget.parameters = nil
        mockTarget.setValue("value1", forParameterField: "key1")
        XCTAssertEqual(mockTarget.parameters?["key1"] as? String, "value1")
    }

    func testSetValueForBodyParameterField() {
        mockTarget.setValue("test value", forBodyParameterField: "name")
        if case .parameters(let parameters, _) = mockTarget.body {
            XCTAssertEqual(parameters["name"] as? String, "test value")
        } else {
            XCTFail("Body should be parameters type")
        }
    }

    func testSetValueForBodyParameterFieldWhenBodyIsNil() {
        mockTarget.body = nil
        mockTarget.setValue("test value", forBodyParameterField: "name")
        if case .parameters(let parameters, _) = mockTarget.body {
            XCTAssertEqual(parameters["name"] as? String, "test value")
        } else {
            XCTFail("Body should be parameters type")
        }
    }

    func testHTTPBodyDataWithParameters() {
        let parameters: [String: Any] = ["name": "test", "age": 25]
        let body = HTTPBody.parameters(parameters)
        XCTAssertNotNil(body.data)
        XCTAssertEqual(body.contentType, "application/json")
    }

    func testHTTPBodyDataWithCustomContentType() {
        let parameters = ["name": "test"]
        let body = HTTPBody.parameters(parameters, contentType: "application/x-www-form-urlencoded")
        XCTAssertNotNil(body.data)
        XCTAssertEqual(body.contentType, "application/x-www-form-urlencoded")
    }

    func testHTTPBodyDataWithData() {
        let testData = "test data".data(using: .utf8)!
        let body = HTTPBody.data(testData, contentType: "text/plain")
        XCTAssertEqual(body.data, testData)
        XCTAssertEqual(body.contentType, "text/plain")
    }

    func testHTTPBodyDataWithDataDefaultContentType() {
        let testData = "test data".data(using: .utf8)!
        let body = HTTPBody.data(testData)
        XCTAssertEqual(body.data, testData)
        XCTAssertEqual(body.contentType, "application/json")
    }

    func testTargetResponseInitialization() {
        let testData = "test data".data(using: .utf8)!
        let response = TargetResponse<String>(response: "test", data: testData, statusCode: 200)
        XCTAssertEqual(response.response, "test")
        XCTAssertEqual(response.data, testData)
        XCTAssertEqual(response.statusCode, 200)
    }

    func testTargetResponseWithNilValues() {
        let response = TargetResponse<String>(statusCode: 404)
        XCTAssertNil(response.response)
        XCTAssertNil(response.data)
        XCTAssertEqual(response.statusCode, 404)
    }

    func testHTTPMethodRawValues() {
        XCTAssertEqual(HTTPMethod.get.rawValue, "get")
        XCTAssertEqual(HTTPMethod.post.rawValue, "post")
        XCTAssertEqual(HTTPMethod.put.rawValue, "put")
        XCTAssertEqual(HTTPMethod.delete.rawValue, "delete")
    }
}
