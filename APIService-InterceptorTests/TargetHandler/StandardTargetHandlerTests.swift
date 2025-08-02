import XCTest
@testable import APIService_Interceptor

final class StandardTargetHandlerTests: XCTestCase {
    var standardHandler: StandardTargetHandler!
    var mockSessionProvider: MockSessionProvider!
    var mockDataDecoder: MockDataDecoder!
    var mockTarget: MockTargetType!

    override func setUp() {
        super.setUp()
        mockSessionProvider = MockSessionProvider()
        mockDataDecoder = MockDataDecoder()
        standardHandler = StandardTargetHandler(
            sessionProvider: mockSessionProvider,
            dataDecoder: mockDataDecoder
        )
        mockTarget = MockTargetType()
    }

    override func tearDown() {
        standardHandler = nil
        mockSessionProvider = nil
        mockDataDecoder = nil
        mockTarget = nil
        super.tearDown()
    }

    func testStandardTargetHandlerConformance() {
        XCTAssertNotNil(standardHandler)
        XCTAssertNil(standardHandler.next)
    }

    func testStandardTargetHandlerInitialization() {
        let handler = StandardTargetHandler()
        XCTAssertNotNil(handler)
    }

    func testStandardTargetHandlerWithValidTarget() async throws {
        let testData = "test data".data(using: .utf8)!
        let httpResponse = HTTPURLResponse(
            url: try mockTarget.createRequest().url!,
            statusCode: 200,
            httpVersion: nil,
            headerFields: nil
        )!
        mockSessionProvider.mockSession.mockDataResult = (testData, httpResponse)
        mockDataDecoder.mockDecodedData = CustomData(id: 1, name: "test")
        let response = try await standardHandler.handle(target: mockTarget)
        XCTAssertEqual(response.statusCode, 200)
        XCTAssertNil(response.response)
        XCTAssertNotNil(response.data)
    }

    func testStandardTargetHandlerWithSessionError() async throws {
        mockSessionProvider.mockSession.mockDataError = ApiError.unknown
        do {
            _ = try await standardHandler.handle(target: mockTarget)
            XCTFail("Expected error but got success")
        } catch let error as ApiError {
            XCTAssertEqual(error, ApiError.unknown)
        } catch {
            XCTFail("Expected ApiError but got \(error)")
        }
    }

    func testStandardTargetHandlerWithInvalidResponse() async throws {
        let testData = "test data".data(using: .utf8)!
        let invalidResponse = URLResponse(
            url: try mockTarget.createRequest().url!,
            mimeType: nil,
            expectedContentLength: 0,
            textEncodingName: nil
        )
        mockSessionProvider.mockSession.mockDataResult = (testData, invalidResponse)
        do {
            _ = try await standardHandler.handle(target: mockTarget)
            XCTFail("Expected error but got success")
        } catch let error as ApiError {
            XCTAssertEqual(error, .badServerResponse)
        } catch {
            XCTFail("Expected ApiError but got \(error)")
        }
    }

    func testStandardTargetHandlerWithDataDecoderError() async throws {
        let testData = "test data".data(using: .utf8)!
        let httpResponse = HTTPURLResponse(
            url: try mockTarget.createRequest().url!,
            statusCode: 200,
            httpVersion: nil,
            headerFields: nil
        )!
        mockSessionProvider.mockSession.mockDataResult = (testData, httpResponse)
        mockDataDecoder.mockError = ApiError.unknown
        do {
            _ = try await standardHandler.handle(target: mockTarget)
            XCTFail("Expected error but got success")
        } catch let error as ApiError {
            XCTAssertEqual(error, ApiError.unknown)
        } catch {
            XCTFail("Expected ApiError but got \(error)")
        }
    }

    func testStandardTargetHandlerWithDifferentStatusCodes() async throws {
        let statusCodes = [200, 201, 204, 404, 500]
        let testData = "test data".data(using: .utf8)!
        mockDataDecoder.mockDecodedData = CustomData(id: 1, name: "test")
        for statusCode in statusCodes {
            let httpResponse = HTTPURLResponse(
                url: try mockTarget.createRequest().url!,
                statusCode: statusCode,
                httpVersion: nil,
                headerFields: nil
            )!
            mockSessionProvider.mockSession.mockDataResult = (testData, httpResponse)
            let response = try await standardHandler.handle(target: mockTarget)
            XCTAssertEqual(response.statusCode, statusCode)
        }
    }

    func testStandardTargetHandlerWithStandardSession() async throws {
        let testData = "test data".data(using: .utf8)!
        let httpResponse = HTTPURLResponse(
            url: try mockTarget.createRequest().url!,
            statusCode: 200,
            httpVersion: nil,
            headerFields: nil
        )!
        mockSessionProvider.mockSession.mockDataResult = (testData, httpResponse)
        mockDataDecoder.mockDecodedData = CustomData(id: 1, name: "test")
        let response = try await standardHandler.handle(target: mockTarget)
        XCTAssertEqual(response.statusCode, 200)
        XCTAssertEqual(mockSessionProvider.sessionType, .standard)
    }
}
